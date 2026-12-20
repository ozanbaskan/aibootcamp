#!/usr/bin/env python3
"""EVREN atölyesi. Linux / macOS masaüstü başlatıcısı."""
import ctypes as ct
import json, os, plistlib, re, shutil, signal, sqlite3, subprocess as sp
import sys, tempfile, threading, time, queue, urllib.request, urllib.error, webbrowser
import socket
from pathlib import Path
import tkinter as tk
from tkinter import messagebox as mb
from tkinter import filedialog

MAC = sys.platform == "darwin"
ROOT = Path.home() / ("Library/Application Support/EVREN-Atolye" if MAC else ".local/share/EVREN-Atolye")
PROFILE = ROOT / "Ders"
BASE = "https://evren-llmapi.ssyz.org.tr/v1"
APPID = "tr.org.ssyz.evren.atolye"
STORE = "https://rustdesk.com/docs/en/client/"
class Problem(Exception): pass
class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self,*a,**kw):return None

def api(route,key,version=None):
    if route not in ("terms/status","terms/text","terms/accept","models"): raise Problem("Adres hatası")
    data=json.dumps({"version":version}).encode() if version else None
    req=urllib.request.Request(BASE+"/"+route, data=data, headers={"Authorization":"Bearer "+key,"Content-Type":"application/json"})
    try:
        with urllib.request.build_opener(NoRedirect).open(req,timeout=18) as r:
            return json.loads(r.read(4000000))
    except urllib.error.HTTPError as ex:
        raise Problem({401:"E107 • Anahtar reddedildi. Anahtarı değiştir.",403:"E117 • Koşulları ve model izinlerini kontrol et.",429:"E109 • Kota veya hız sınırına ulaşıldı."}.get(ex.code,"E104 • EVREN sunucusu yanıt veremedi.")) from None
    except (OSError,ValueError):raise Problem("E103 • EVREN bağlantısını ve sistem saatini kontrol et.") from None

def keychain(action,key=""):
    # Security.framework keeps the secret out of process arguments.
    lib=ct.CDLL("/System/Library/Frameworks/Security.framework/Security")
    svc=APPID.encode()
    user=b"api"
    value=ct.c_void_p()
    item=ct.c_void_p()
    size=ct.c_uint32()
    ident=(None,len(svc),svc,len(user),user)
    status=lib.SecKeychainFindGenericPassword(*ident,ct.byref(size),ct.byref(value),ct.byref(item))
    try:
        if status not in (0,-25300):raise Problem("Anahtar Zinciri açılamadı.")
        if action=="get":return "" if status else ct.string_at(value,size.value).decode()
        if action=="delete":
            if status==0:status=lib.SecKeychainItemDelete(item)
            else:return
        elif action=="save":
            b=key.encode()
            status=lib.SecKeychainAddGenericPassword(*ident,len(b),b,None) if status else lib.SecKeychainItemModifyAttributesAndData(item,None,len(b),b)
        if status:raise Problem("Anahtar Zinciri güncellenemedi.")
    finally:
        if value:lib.SecKeychainItemFreeContent(None,value)
        if item:ct.CDLL("/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation").CFRelease(item)

def vault(action,key=""):
    if MAC:return keychain(action,key)
    tool=shutil.which("secret-tool")
    if not tool:
        if action=="get":return ""
        raise Problem("libsecret-tools ve açık bir anahtarlık gerekli. Kaydetme seçimini kaldırarak tekrar deneyebilirsin.")
    cmd={"get":["lookup"],"save":["store","--label=EVREN Atölye"],"delete":["clear"]}[action]
    r=sp.run([tool]+cmd+["application",APPID,"account","api"],input=key,text=True,capture_output=True,timeout=60)
    if r.returncode and action!="get":raise Problem("Anahtarlığa erişilemedi. Masaüstü anahtarlığını kontrol et.")
    return r.stdout.strip() if not r.returncode else ""

def desktop():
    if MAC:
        for root in [Path("/Applications"),Path.home()/"Applications"]:
            for name in ["ChatGPT.app","Codex.app"]:
                bundle=root/name/"Contents"
                if not (bundle/"Info.plist").is_file():continue
                exe=plistlib.loads((bundle/"Info.plist").read_bytes())["CFBundleExecutable"]
                if Path(exe).name!=exe:continue
                path=bundle/"MacOS"/exe
                if path.is_file() and (bundle/"Resources/codex").is_file():return path
    else:
        for path in map(Path,["/usr/lib/chatgpt/ChatGPT","/opt/ChatGPT/ChatGPT","/opt/Codex/Codex"]):
            if path.is_file() and (path.parent/"resources/codex").is_file():return path
    raise Problem("E101 • Codex içeren ChatGPT masaüstü uygulaması bulunamadı. Eğitmeninden kurulum desteği iste.")

def binary(app):return app.parent.parent/"Resources/codex" if MAC else app.parent/"resources/codex"

def linux_cli():
    if MAC:return None
    home=Path.home()
    paths=[Path(p) for p in os.get_exec_path() if os.path.isabs(p)]
    paths.extend(home/p for p in (".local/bin",".codex/bin",".npm-global/bin",".volta/bin",".cargo/bin",".local/share/pnpm",".bun/bin"))
    versions=(home/".nvm/versions/node").glob("v*/bin")
    paths.extend(sorted(versions,key=lambda p:tuple(map(int,re.findall(r"\d+",p.parent.name))),reverse=True))
    for folder in paths:
        exe=folder/"codex"
        if exe.is_file() and os.access(exe,os.X_OK):return exe
    return None

def terminal_command():
    for name,flag in (("xfce4-terminal","-x"),("gnome-terminal","--"),("konsole","-e"),("x-terminal-emulator","-e"),("xterm","-e")):
        path=shutil.which(name,path="/usr/bin:/bin")
        if path:return [path,flag]
    raise Problem("E128 • Terminal uygulaması bulunamadı. Okulun bilişim sorumlusundan destek iste.")

def cli_env(cli):
    env=environment()
    env["PATH"]=str(cli.parent)+os.pathsep+env.get("PATH",os.defpath)
    return env

def check_cli(cli):
    try:
        r=sp.run([str(cli),"--version"],env=cli_env(cli),capture_output=True,timeout=10,cwd=Path.home())
        if r.returncode==0 and b"codex-cli" in r.stdout:return
    except (OSError,sp.TimeoutExpired):pass
    raise Problem("E129 • Codex CLI çalışmadı. Terminalde codex --version komutunu kontrol et.")

def launch_cli(cli,project,key,model):
    # Desktop terminals can reuse a running server. Hand off the key only to
    # the one-shot helper, never to the emulator, command line or a disk file.
    helper=Path(__file__).resolve().with_name("terminal_session.py")
    try:
        with tempfile.TemporaryDirectory(prefix="evren-",dir="/tmp") as tmp, socket.socket(socket.AF_UNIX) as server:
            endpoint=tmp+"/start"
            server.bind(endpoint)
            server.listen(1)
            server.settimeout(14)
            cmd=terminal_command()+["/usr/bin/python3","-I",str(helper),endpoint,str(cli),str(project),str(PROFILE),model]
            p=sp.Popen(cmd,env=environment(),cwd=Path.home(),start_new_session=True,stdin=sp.DEVNULL,stdout=sp.DEVNULL,stderr=sp.DEVNULL)
            with server.accept()[0] as peer:
                peer.settimeout(12)
                peer.sendall(key.encode("ascii"))
                peer.shutdown(socket.SHUT_WR)
                if peer.recv(1)!=b"1":raise Problem("E130 • Codex açılamadı. Terminalde görünen hatayı kontrol et.")
            return p
    except OSError:
        raise Problem("E128 • Terminal açılamadı. Terminal uygulamanı ve Codex kurulumunu kontrol et.") from None

def processes(app):
    # Only match this installation, this user and the desktop's own helper tree.
    rows={}
    if MAC:
        lines=sp.check_output(["/bin/ps","-U",str(os.getuid()),"-o","pid=,ppid=,comm="],text=True)
        for line in lines.splitlines():
            cols=line.split(None,2)
            if len(cols)==3:rows[int(cols[0])]=(int(cols[1]),cols[2])
    else:
        for p in Path("/proc").glob("[0-9]*"):
            try:
                if p.stat().st_uid==os.getuid():
                    rows[int(p.name)]=(int((p/"stat").read_text().rsplit(")",1)[1].split()[1]),os.readlink(p/"exe"))
            except (OSError,ValueError,IndexError):pass
    selected={k for k,(_,name) in rows.items() if name==str(app)}
    while True:
        sub={k for k,(parent,name) in rows.items() if parent in selected and (name==str(binary(app)) or (MAC and name.startswith(str(app.parent.parent/"Frameworks")+"/")))}
        if sub<=selected:return selected
        selected.update(sub)

def stop(app,approved):
    if not approved:return False
    current=processes(app)
    if current-approved: raise Problem("Oturum değişti. Yeniden dene.")
    for p in sorted(current,reverse=True):
        try:os.kill(p,signal.SIGKILL)
        except ProcessLookupError:pass
    for _ in range(30):
        time.sleep(.075)
        if not processes(app):return True
    raise Problem("E120 • Uygulama kapanmadı. Çalışmalarını kaydet ve tekrar dene.")

def models(data):
    items={}
    for entry in data.get("data",[]):
        name=entry.get("id","")
        if entry.get("task") not in ("chat","vision_chat") or (entry.get("capabilities") or {}).get("tools") is not True:continue
        if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._/-]{0,127}",name):continue
        items[name]=dict(slug=name,display_name="EVREN / "+name,base_instructions="You are a coding agent. Use shell_command for project tasks. Verify work and respond in Turkish. Never ask for secrets.",supported_reasoning_levels=[],shell_type="shell_command",visibility="list",supported_in_api=True,support_verbosity=False,truncation_policy=dict(mode="tokens",limit=10000),experimental_supported_tools=[])
        n=entry.get("context_length")
        if isinstance(n,int) and 4096<=n<=10000000:items[name]["context_window"]=n
    if not items:raise Problem("E108 • Araç destekli model iznin yok.")
    order=["qwen3.8-flash-next","deepseek-v4.1-flash","glm-5.3"]
    return [items[n] for n in sorted(items,key=lambda n:order.index(n) if n in order else 3)]

def write(path,content):
    if path.is_symlink():raise Problem("Bağlantılı dosya. Eğitmenine danış.")
    if path.exists() and path.read_text()==content:return
    with tempfile.NamedTemporaryFile(mode="w",dir=PROFILE,delete=False,encoding="utf8") as f:
        f.write(content)
    os.replace(f.name,path)

def menu():
    file=PROFILE/".codex-global-state.sqlite"
    fresh=not file.exists()
    if file.is_symlink():raise Problem("İzin profili açılamadı.")
    db=sqlite3.connect(file,timeout=2)
    try:
        backup=PROFILE/"evren-ilk.sqlite"
        if not fresh and not backup.exists():
            if backup.is_symlink():raise Problem("Yedek oluşturulamadı.")
            out=sqlite3.connect(backup)
            try:db.backup(out)
            finally:out.close()
        with db:
            if fresh:
                db.execute("CREATE TABLE settings(scope TEXT NOT NULL,key TEXT NOT NULL,value TEXT NOT NULL, PRIMARY KEY(scope,key)) WITHOUT ROWID")
                db.execute("PRAGMA user_version=1")
            scope="electron-owner-atoms:signed-out"
            for k in ("composer-permission-mode-visibility","agent-mode-by-host-id","preferred-non-full-access-agent-mode-by-host-id"):
                row=db.execute("SELECT value FROM settings WHERE scope=? AND key=?",(scope,k)).fetchone()
                if k.startswith("composer"):val=True
                else:
                    val=json.loads(row[0]) if row else {}
                    val["local"]="custom"
                db.execute("INSERT OR REPLACE INTO settings(scope,key,value) VALUES(?,?,?)",(scope,k,json.dumps(val)))
    finally:db.close()

def installed():
    cfg=PROFILE/"config.toml"
    return cfg.is_file() and (PROFILE/"models.json").is_file() and 'model_provider = "evren"' in cfg.read_text()

def prepare(items,repair=False,terminal=False):
    if ROOT.is_symlink() or PROFILE.is_symlink():raise Problem("Profil yolu doğrulanamadı.")
    PROFILE.mkdir(parents=True,exist_ok=True,mode=0o700)
    PROFILE.chmod(0o700)
    cfg=PROFILE/"config.toml"
    old=cfg.read_text() if cfg.is_file() else ""
    if old and not (PROFILE/"config.toml.ilk").exists():write(PROFILE/"config.toml.ilk",old)
    prev=re.search(r'(?m)^model\s*=\s*"([^"]+)"',old)
    if prev and not repair:items.sort(key=lambda m:m["slug"]!=prev[1])
    for i,item in enumerate(items):item["priority"]=i
    catalog=PROFILE/"models.json"
    sections=re.split(r"(?m)(?=^\[)",old)
    header=re.sub(r"(?m)^(?:model|model_provider|model_catalog_json|approval_policy|sandbox_mode|web_search|default_permissions)\s*=.*\n?","",sections[0])
    other="".join(s for s in sections[1:] if not re.match(r"^\[(shell_environment_policy|model_providers\.evren)\]",s))
    text=header.rstrip()+f'''
model = "{items[0]['slug']}"
model_provider = "evren"
model_catalog_json = {json.dumps(str(catalog),ensure_ascii=False)}
approval_policy = "never"
sandbox_mode = "workspace-write"
web_search = "disabled"

[shell_environment_policy]
exclude = ["EVREN_API_KEY"]

[model_providers.evren]
name = "EVREN"
base_url = "{BASE}"
env_key = "EVREN_API_KEY"
wire_api = "responses"
requires_openai_auth = false

'''+other
    write(catalog,json.dumps({"models":items}))
    write(cfg,text)
    if not terminal:menu()

def environment(key=None):
    env=os.environ.copy()
    env.pop("EVREN_API_KEY",None)
    if key:env.update(CODEX_HOME=str(PROFILE),EVREN_API_KEY=key)
    elif env.get("CODEX_HOME")==str(PROFILE):env.pop("CODEX_HOME",None)
    for name in ("LD_LIBRARY_PATH","TK_LIBRARY","TCL_LIBRARY","PYTHONPATH"):env.pop(name,None)
    return env

def probe(app,cli=None):
    # Codex refuses to create its Linux sandbox helper links under /tmp.
    with tempfile.TemporaryDirectory(prefix=".evren-check-",dir=None if MAC else Path.home()) as d:
        p=Path(d)/"proje"
        p.mkdir()
        env=cli_env(cli) if cli else environment()
        env["CODEX_HOME"]=d
        exe=str(cli or binary(app))
        if cli:check_cli(cli)
        r=sp.run([exe,"sandbox","--permission-profile",":workspace","--","/usr/bin/touch","test.txt"],cwd=p,env=env,capture_output=True,timeout=25)
        if cli and r.returncode and b"--permission-profile" in r.stderr:
            r=sp.run([exe,"sandbox","-c",'sandbox_mode="workspace-write"',"--","/usr/bin/touch","test.txt"],cwd=p,env=env,capture_output=True,timeout=25)
        if cli and (r.returncode or not (p/"test.txt").exists()):raise Problem("E119 • Codex CLI proje modunda yazamadı. Codex CLI sürümünü ve bubblewrap kurulumunu okulun bilişim sorumlusuyla kontrol et.")
        if r.returncode or not (p/"test.txt").exists():raise Problem("E119 • Proje alanına yazılamadı. ChatGPT ve sistem güncellemelerini kontrol et.")

def launch(app,key=None):
    if processes(app):raise Problem("E120 • ChatGPT hâlâ açık.")
    p=sp.Popen([str(app)],cwd=app.parent,env=environment(key),stdin=sp.DEVNULL,stdout=sp.DEVNULL,stderr=sp.DEVNULL,start_new_session=True)
    time.sleep(1.1)
    if p.poll() is not None and not processes(app):raise Problem("E111 • Uygulama açılamadı.")
    return p



NAVY="#112742"
GREEN="#076e62"
BG="#f5f8fc"

class Assistant:
    def __init__(self,root):
        self.win=root
        root.title("EVREN 5.0  /  Oturum Asistanı")
        root.configure(bg=BG)
        root.geometry("820x550")
        root.minsize(735,510)
        root.option_add("*Font",("Helvetica",12))
        self.left=tk.Frame(root,bg=NAVY,width=255)
        self.left.pack(side="left",fill="y")
        self.left.pack_propagate(False)
        tk.Label(self.left,text="◉  EVREN",font=("Helvetica",22,"bold"),fg="white",bg=NAVY).pack(anchor="w",padx=24,pady=32)
        self.list=tk.Label(self.left,anchor="w",justify="left",fg="#77f1d0",bg=NAVY,font=("Helvetica",13,"bold"))
        self.list.pack(anchor="w",padx=24,pady=18)
        tk.Label(self.left,text="macOS     /     Sürüm 5.0" if MAC else "Linux     /     Sürüm 5.1-3",bg=NAVY,fg="#bcd5ef").pack(side="bottom",pady=28)
        self.body=tk.Frame(root,bg=BG)
        self.body.pack(fill="both",expand=True,padx=30,pady=21)
        self.events=queue.Queue()
        self.win.after(40,self.tick)
        self.home()

    def tick(self):
        try:
            while True:
                callback,result=self.events.get_nowait()
                callback(result)
        except queue.Empty:pass
        finally:self.win.after(40,self.tick)

    def task(self,fn,then):
        def work():
            try: self.events.put((then,fn()))
            except Problem as exc:self.events.put((self.fail,str(exc)))
            except Exception:self.events.put((self.fail,"E199 • İşlem tamamlanamadı. Uygulama, anahtarlık ve klasör izinlerini kontrol et."))
        threading.Thread(target=work,daemon=True).start()

    def page(self,title,body="",n=None):
        for w in self.body.winfo_children():w.destroy()
        labels=["ChatGPT / Codex","API erişimi","Modeller","Proje modu","Ders profili","EVREN oturumu"]
        self.list.config(text=("YAPAY ZEKÂ\nATÖLYESİ" if n is None else "\n\n".join(("✓  " if i<n else "›  " if i==n else "○  ")+t for i,t in enumerate(labels))))
        self.txt("OTURUM ASİSTANI",11,GREEN,True)
        self.txt(title,19,NAVY,True)
        if body:self.txt(body)
    def txt(self,text,size=12,fg="#455c75",bold=False):
        tk.Label(self.body,text=text,anchor="w",justify="left",wraplength=425,bg=BG,fg=fg,font=("Helvetica",size,"bold" if bold else "normal")).pack(fill="x",pady=5)
    def btn(self,text,fn,main=False):
        w=tk.Button(self.body,text=text,command=fn,anchor="w",highlightthickness=0,relief="flat",font=("Helvetica",12,"bold"),bg=GREEN if main else "#e2ebf6",fg="white" if main and not MAC else NAVY,activebackground="#bfebdf",pady=8,padx=12)
        w.pack(fill="x",pady=4)
        return w
    def home(self):
        self.token=""
        self.cli=None
        self.save=self.manage=self.repair=False
        cli=linux_cli()
        try:desktop()
        except Problem:has_app=False
        else:has_app=True
        only_cli=cli and not has_app
        ready=installed()
        label="EVREN’i çalıştır" if ready else "EVREN’i kur"
        if cli and has_app:
            self.page(label,"ChatGPT ve Codex CLI bulundu. Bu oturum için birini seç. İkisi de aynı EVREN ders profilini kullanır.")
            self.choices()
        else:
            self.page("Nasıl devam etmek istersin?","Codex CLI bulundu. Bir proje klasörü seç. EVREN yeni bir terminalde açılacak." if only_cli else "Oturum değiştirirken önce çalışmalarını kaydet. Ders sohbetleri bu kullanıcı hesabında kalır.")
            self.btn(label+("  ·  Terminal" if only_cli else "")+"    →",self.begin,True)
        if has_app or MAC:self.btn("Normal ChatGPT’yi aç",lambda:self.switch(True))
        self.btn("Anahtar yönetimi",self.keys)
        if ready:self.btn("EVREN’i tekrar kur",self.reinstall if cli and has_app else lambda:self.begin(True))
        self.btn("Uzaktan yardım",self.support)
    def choices(self,repair=False):
        row=tk.Frame(self.body,bg=BG)
        row.pack(fill="x",pady=6)
        for i,(title,desc) in enumerate([("ChatGPT masaüstü","Pencerede aç"),("Codex terminali","Proje klasörü seç")]):
            row.grid_columnconfigure(i,weight=1,uniform="launch")
            tk.Button(row,text=title+"\n"+desc,command=lambda terminal=bool(i):self.begin(repair,terminal),
                      font=("Helvetica",11,"bold"),relief="flat",highlightthickness=0,
                      fg="white",bg=GREEN,activebackground="#07564d",activeforeground="white",
                      cursor="hand2",pady=11).grid(row=0,column=i,sticky="ew",padx=(0,5) if i==0 else (5,0))
    def reinstall(self):
        self.page("EVREN’i tekrar kur","Ayarları yeniledikten sonra EVREN’i nerede açmak istersin?")
        self.choices(True)
        self.btn("Ana menü",self.home)
    def fail(self,why):
        self.token=""
        self.page("Yardım",why)
        self.txt("Eğitmenine yalnızca hata kodunu ilet. Anahtarını paylaşma.")
        self.btn("Anahtar yönetimi",self.keys)
        self.btn("Ana menü",self.home,True)
    def support(self):
        self.page("Uzaktan yardım  ·  RustDesk","Eğitmenini doğrula ve özel dosyalarını kapat. RustDesk’te sadece cihaz kimliğini özel olarak ilet. Şifre veya API anahtarı paylaşma.")
        self.txt("Bağlantıyı kendin kabul et. Klavye ve fare izni eğitmenine komut çalıştırma yetkisi verir. İş bitince bağlantıyı kes ve RustDesk’i kapat.")
        self.btn("RustDesk’i aç",self.open_support,True)
        self.btn("Resmî kurulum sayfası",lambda:webbrowser.open(STORE))
        self.btn("Ana menü",self.home)
    def open_support(self):
        paths=[Path("/Applications/RustDesk.app"),Path.home()/"Applications/RustDesk.app"] if MAC else [Path("/usr/bin/rustdesk"),Path("/usr/local/bin/rustdesk")]
        for path in paths:
            if not path.exists():continue
            try:
                sp.Popen(["/usr/bin/open",str(path)] if MAC else [str(path)],env=environment())
                return
            except OSError:break
        webbrowser.open(STORE)
    def keys(self):
        self.manage=True
        self.page("Anahtar yönetimi","Değişiklikler sonraki açılışta uygulanır. Yerel kaydı silmek EVREN panelindeki anahtarı iptal etmez.")
        self.btn("Anahtar ekle veya değiştir",self.entry,True)
        self.btn("Kayıtlı anahtarı dene",lambda:self.lookup(True))
        self.btn("Anahtarı unut",self.forget)
        self.btn("Ana menü",self.home)
    def forget(self):
        if mb.askyesno("EVREN","Bu hesaptaki anahtar kaydı silinsin mi?",default="no"):
            self.page("Kayıt siliniyor…")
            self.task(lambda:vault("delete"),lambda _:self.home())
    def begin(self,repair=False,terminal=False):
        if repair and not mb.askyesno("EVREN","Modeller ve proje ayarları yenilensin mi? Sohbetler ve anahtar korunur.",default="no"):return
        self.repair=repair
        self.cli=None
        try:self.app=desktop()
        except Problem as ex:
            if MAC:return self.fail(str(ex))
            self.app=None
        if terminal or not self.app:
            self.cli=linux_cli()
            if not self.cli:return self.fail("E101 • ChatGPT masaüstü veya Codex CLI bulunamadı. Terminalde codex --version komutunu dene.")
            try:terminal_command()
            except Problem as ex:return self.fail(str(ex))
            return self.pick_project()
        self.lookup()
    def pick_project(self):
        folder=filedialog.askdirectory(parent=self.win,title="Projenin klasörünü seç • Örneğin İlk Sitem",initialdir=str(Path.home()),mustexist=True)
        if not folder:return self.home()
        self.use_project(Path(folder))
    def project_options(self,reason,allow_new=True):
        self.page("Proje klasörünü seç",reason)
        if allow_new:
            self.txt("İstersen ev klasöründe EVREN-Projem adlı boş bir klasör açabilirim. Bu ad kullanılıyorsa sonuna numara eklerim.",11)
            self.btn("Yeni proje oluştur ve devam et",self.new_project,True)
        self.btn("Başka klasör seç",self.pick_project,not allow_new)
        self.btn("Ana menü",self.home)
    def new_project(self):
        for i in range(1,101):
            path=Path.home()/("EVREN-Projem" if i==1 else f"EVREN-Projem-{i}")
            try:path.mkdir(mode=0o700)
            except FileExistsError:continue
            except OSError:break
            return self.use_project(path)
        self.project_options("Ev klasöründe yeni proje oluşturulamadı. Yazma iznin olan bir klasör seç veya öğretmeninden yardım iste.",False)
    def use_project(self,path):
        try:
            project=path.resolve(strict=True)
            if project==Path.home().resolve():
                return self.project_options("Ev klasörünün tamamını seçtin. Yalnızca bu projeye ait dosyaların bulunduğu bir alt klasör seç.")
            if project==Path(project.anchor):
                return self.project_options("Bilgisayarın kök dizinini seçtin. Projen için ayrı bir klasör kullan.")
            if not project.is_dir():raise NotADirectoryError
            # A shared or read-only mount may pass a permissions check but reject writes.
            with tempfile.NamedTemporaryFile(dir=project,prefix=".evren-check-") as check:
                check.write(b"1")
                check.flush()
        except (FileNotFoundError,NotADirectoryError,RuntimeError):
            return self.project_options("Bu klasör bulunamadı. Başka bir klasör seç veya yeni bir proje oluştur.")
        except PermissionError:
            return self.project_options("Bu klasöre dosya kaydetme iznin yok. Kendi hesabında bir proje klasörü kullan.")
        except OSError:
            return self.project_options("Bu klasöre dosya kaydedilemedi. Boş disk alanını kontrol et veya başka bir klasör seç.")
        self.project=project
        self.lookup()
    def lookup(self,checking=False):
        self.page("Anahtarlık kontrol ediliyor…",n=1)
        self.task(lambda:vault("get"),lambda k:self.check(k,True) if k else self.fail("Kayıtlı anahtar bulunamadı.") if checking else self.entry())
    def entry(self):
        self.page("EVREN anahtarını gir","Paneldeki iki kareye tıklayıp API anahtarını buraya yapıştır. e-Devlet şifreni girme.",None if self.manage else 1)
        inp=tk.Entry(self.body,show="•",font=("Helvetica",17),highlightbackground=GREEN,highlightthickness=2,relief="flat")
        inp.pack(fill="x",pady=12,ipady=9)
        inp.focus_set()
        remember=tk.BooleanVar(value=MAC or bool(shutil.which("secret-tool")))
        tk.Checkbutton(self.body,variable=remember,text="Sistem anahtarlığında sakla",bg=BG,fg=NAVY).pack(anchor="w")
        self.txt("Ortak hesapta bu kutuyu boş bırak.",11)
        def submit():
            self.save=remember.get()
            self.check(inp.get().strip())
        inp.bind("<Return>",lambda _:submit())
        self.btn("Kontrol et",submit,True)
        self.btn("Ana menü",self.home)
    def check(self,token,stored=False):
        if not re.fullmatch(r"evren_llm_[A-Za-z0-9._~-]{8,2038}",token):return self.fail("E105 • Anahtar biçimini kontrol et.")
        self.token=token
        self.page("Erişim doğrulanıyor…",n=None if self.manage else 1)
        if stored and not self.manage and installed() and not self.repair:
            def fast():
                try:return models(api("models",token))
                except Problem as ex:
                    if str(ex).startswith("E117"):return None
                    raise
            self.task(fast,lambda result:self.checked(result) if result else self.check(token))
        else:self.task(lambda:api("terms/status",token),self.status)
    def status(self,data,after=None):
        if data.get("key_owner_mismatch"):return self.fail("E126 • Kendi anahtarını kullan.")
        v=data.get("current_version")
        if type(v)!=int or v<1 or type(data.get("accepted"))!=bool or (after and (after!=v or not data["accepted"])):return self.fail("E125 • Koşul sürümü doğrulanamadı.")
        if not data["accepted"]:
            self.task(lambda:api("terms/text",self.token),lambda doc:self.terms(v,doc))
            return
        self.page("Modeller kontrol ediliyor…",n=None if self.manage else 2)
        def load():
            items=models(api("models",self.token))
            if self.save:vault("save",self.token)
            return items
        self.task(load,self.checked)
    def terms(self,v,doc):
        text=doc.get("content","")
        if doc.get("version")!=v or not text.strip() or "\ufffd" in text:return self.fail("E125 • Koşul metni doğrulanamadı.")
        self.page("Kullanım koşulları  ·  Sürüm "+str(v))
        from tkinter.scrolledtext import ScrolledText
        box=ScrolledText(self.body,height=9,width=30,wrap="word")
        box.pack(fill="both",expand=True)
        box.insert("1.0",text)
        box.config(state="disabled")
        owner=tk.BooleanVar(value=False)
        tk.Checkbutton(self.body,text="Anahtar bana ait ve metni okudum.",bg=BG,fg=NAVY,variable=owner,command=lambda:b.config(state="normal" if owner.get() else "disabled")).pack(anchor="w")
        def accept():
            if not owner.get():return
            self.page("Onay doğrulanıyor…")
            def send():
                if api("terms/accept",self.token,v).get("accepted_version")!=v:raise Problem("E125 • Onay doğrulanamadı.")
                return api("terms/status",self.token)
            self.task(send,lambda data:self.status(data,v))
        self.btn("Vazgeç",self.home)
        b=self.btn("Koşulları kabul et",accept)
        b.config(state="disabled")
    def checked(self,items):
        if self.manage:
            self.token=""
            self.page("Erişim doğrulandı",str(len(items))+" uygun model bulundu." + (" Anahtar kaydedildi." if self.save else " Anahtar kaydı değişmedi."))
            self.btn("Ana menü",self.home,True)
            return
        self.items=items
        self.page("Proje modu hazırlanıyor…",n=3)
        if self.cli:
            self.task(lambda:probe(None,self.cli),lambda _:self.start_terminal())
            return
        if self.repair or not installed():self.task(lambda:probe(self.app),lambda _:self.switch())
        else:self.switch()
    def start_terminal(self):
        self.page("Terminal hazırlanıyor…","Proje klasörü • "+self.project.name,n=4)
        def run():
            prepare(self.items,self.repair,terminal=True)
            return launch_cli(self.cli,self.project,self.token,self.items[0]["slug"])
        self.task(run,lambda _:self.terminal_ready())
    def terminal_ready(self):
        self.token=""
        self.page("Codex terminali açıldı","Kendi proje klasörün açıldıysa güven sorusunu yanıtla. /status ile modeli ve klasörü kontrol et.",6)
        self.txt("EVREN / "+self.items[0]["slug"]+"   ·   "+self.project.name,12,GREEN,True)
        self.txt("İlk mesajını terminale yaz. Eski ders sohbetlerin için /resume kullan. Bu asistanı kapatabilirsin.")
        self.btn("Ana menü",self.home)
        self.btn("Asistanı kapat",self.win.destroy,True)
    def switch(self,normal=False):
        try:
            app=desktop()
            active=processes(app)
        except Problem as exc:return self.fail(str(exc))
        if active and not mb.askyesno("Açık oturum kapatılsın mı?","Bu kullanıcıya ait ChatGPT pencereleri ve bağlı Codex işlemleri zorla kapanacak. Kaydedilmemiş işler kaybolabilir. Çalışmanı kaydettin mi ve kapatmayı onaylıyor musun?",default="no"):return self.home()
        self.page("Oturum hazırlanıyor…",n=None if normal else 4)
        def run():
            if active:stop(app,active)
            if not normal:prepare(self.items,self.repair)
            return launch(app,None if normal else self.token)
        self.task(run,lambda _:self.ready(normal))
    def ready(self,normal):
        self.token=""
        self.page("Normal ChatGPT açıldı" if normal else "EVREN oturumu açıldı","Hesabını ve modellerini kontrol et." if normal else "Codex’te EVREN / "+self.items[0]["slug"]+" ve proje izinlerini kontrol et. EVREN görünmüyorsa mesaj gönderme.",None if normal else 6)
        if not normal:self.btn("Normal ChatGPT moduna dön",lambda:self.switch(True))
        self.btn("Ana menü",self.home,True)
        self.btn("Asistanı kapat",self.win.destroy)

if __name__=="__main__":
    window=tk.Tk()
    ui=Assistant(window)
    if "--self-test" in sys.argv:window.after(500,window.destroy)
    window.mainloop()

