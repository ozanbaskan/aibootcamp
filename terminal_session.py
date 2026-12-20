"""Start one local, interactive EVREN Codex CLI session on Linux."""
import os
from pathlib import Path
import socket
import subprocess
import sys


def main(endpoint, cli, project, profile, model):
    with socket.socket(socket.AF_UNIX) as client:
        client.settimeout(10)
        client.connect(endpoint)
        with client.makefile("rb") as stream:
            key=stream.read(2050).decode("ascii")
        if not key.startswith("evren_llm_") or len(key)>=2050:
            return 1
        env=os.environ.copy()
        env.update(CODEX_HOME=profile, EVREN_API_KEY=key,
                   PATH=str(Path(cli).parent)+os.pathsep+env.get("PATH",os.defpath))
        command=[cli,"--cd",project,"--sandbox","workspace-write","--model",model,
                 "-c",'model_provider="evren"',
                 "-c",'model_providers.evren.base_url="https://evren-llmapi.ssyz.org.tr/v1"']
        try:
            proc=subprocess.Popen(command,cwd=project,env=env)
        except OSError:
            client.sendall(b"0")
            raise
        del key,env
        try:
            proc.wait(timeout=1.6)
        except subprocess.TimeoutExpired:
            client.sendall(b"1")
        else:
            client.sendall(b"0")
    while True:
        try:return proc.wait()
        except KeyboardInterrupt:continue


if __name__=="__main__":
    try:
        status=main(*sys.argv[1:])
    except (OSError,ValueError):
        status=1
    if status and sys.stdin.isatty():
        try:input("\nEVREN oturumu sona erdi. Hata varsa not al. Kapatmak için Enter’a bas.")
        except (EOFError,KeyboardInterrupt):pass
    sys.exit(status)
