"""Offline test only. OpenSSH talks to a loopback fixture with no shell or OS commands."""
from pathlib import Path
import logging
import os
import platform
import socket
import subprocess
import tempfile
import threading
import time
import paramiko

logging.getLogger("paramiko").setLevel(logging.CRITICAL)
class Fixture(paramiko.ServerInterface):
    def __init__(self, expected, approved):
        self.expected = expected
        self.approved = approved
        self.ready = threading.Event()

    def get_allowed_auths(self, username):
        return 'publickey'

    def check_auth_publickey(self, username, key):
        if self.approved and username == 'fixture' and key == self.expected:
            return paramiko.AUTH_SUCCESSFUL
        return paramiko.AUTH_FAILED

    def check_channel_request(self, kind, chanid):
        if kind == 'session':
            return paramiko.OPEN_SUCCEEDED
        return paramiko.OPEN_FAILED_ADMINISTRATIVELY_PROHIBITED

    def check_channel_exec_request(self, channel, command):
        if command != b'EVREN_FIXTURE':
            return False
        self.ready.set()
        return True

def check(directory, host_key, client_key, case):
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
        sock.bind(('127.0.0.1', 0))
        sock.listen(1)
        sock.settimeout(8)
        port = sock.getsockname()[1]
        known = directory/'known'
        known.write_text(f'[127.0.0.1]:{port} {host_key.get_name()} {host_key.get_base64()}\n',encoding='ascii')
        cmd = ['ssh','-T','-F','none','-o','BatchMode=yes','-o','IdentitiesOnly=yes',
               '-o','StrictHostKeyChecking=yes','-o','ClearAllForwardings=yes',
               '-o','IdentityAgent=none','-o','ConnectTimeout=4',
               '-o','UserKnownHostsFile=known','-i','fixture','-p',str(port),
               'fixture@127.0.0.1','EVREN_FIXTURE']
        with subprocess.Popen(cmd, cwd=directory, stdin=subprocess.DEVNULL,
                              stdout=subprocess.PIPE,stderr=subprocess.PIPE) as client:
            peer,_ = sock.accept()
            with peer:
                sock.close()
                transport = paramiko.Transport(peer)
                transport.add_server_key(host_key)
                state = Fixture(client_key, case != 'declined')
                try:
                    transport.start_server(server=state)
                    if case == 'declined':
                        out,err = client.communicate(timeout=6)
                        assert client.returncode and not out and not state.ready.is_set() and b'Permission denied' in err,err
                    else:
                        ch = transport.accept(6)
                        assert ch is not None and state.ready.wait(3), client.communicate(timeout=4)[1]
                        ch.sendall(b'EVREN_FIXTURE_OK\n')
                        assert client.stdout.readline().strip()==b'EVREN_FIXTURE_OK'
                        assert client.poll() is None
                        start=time.monotonic()
                        if case == 'expired':
                            time.sleep(2)
                        state.approved=False
                        transport.close()
                        out,err=client.communicate(timeout=5)
                        elapsed=time.monotonic()-start
                        assert client.returncode!=0 and elapsed<5
                        assert case!='expired' or elapsed>=2
                        retry=subprocess.run(cmd, cwd=directory, capture_output=True,timeout=6)
                        assert retry.returncode!=0 and not retry.stdout
                        print('closed after %.2fs, retry denied'%elapsed)
                finally:
                    transport.close()
            print(case,'PASS')

if __name__=='__main__':
    print(platform.system(),subprocess.run(['ssh','-V'],capture_output=True,text=True).stderr.strip())
    with tempfile.TemporaryDirectory() as tmp:
        directory=Path(tmp)
        host_key=paramiko.RSAKey.generate(2048)
        client_key=paramiko.RSAKey.generate(2048)
        client_key.write_private_key_file(str(directory/'fixture'))
        if os.name=='nt':
            owner=subprocess.check_output(['whoami'],text=True).strip()
            subprocess.run(['icacls',str(directory/'fixture'),'/inheritance:r','/grant:r',owner+':F'],
                           stdout=subprocess.DEVNULL,check=True)
        else:
            os.chmod(directory/'fixture',0o600)
        for case in ('declined','expired','cancelled'):
            check(directory,host_key,client_key,case)


