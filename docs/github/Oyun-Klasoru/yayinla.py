# Yıldız Avı • Standart Python 3.8+ • Git veya GitHub CLI gerekmez
import base64, getpass, http.client, json, pathlib, re, sys, os, warnings
from urllib.parse import quote
WORKFLOW = """name: Yildiz Avi
on:
  push:
    branches: [main]
  workflow_dispatch:
permissions:
  contents: read
  pages: write
  id-token: write
concurrency:
  group: pages
  cancel-in-progress: true
jobs:
  publish:
    environment:
      name: github-pages
      url: ${{ steps.deployment.outputs.page_url }}
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          persist-credentials: false
      - uses: actions/configure-pages@v5
      - run: mkdir public && cp index.html public/
      - uses: actions/upload-pages-artifact@v3
        with:
          path: public
      - uses: actions/deploy-pages@v4
        id: deployment
""".encode()
class Problem(Exception): pass
def request(token, path, data=None, optional=False):
    conn=http.client.HTTPSConnection("api.github.com",timeout=25)
    try:
        hdr={"Accept":"application/vnd.github+json","User-Agent":"Yildiz-Avi-Atolye","Authorization":"Bearer "+token,"Content-Type":"application/json"}
        conn.request("GET" if data is None else "PUT",path,None if data is None else json.dumps(data).encode(),hdr)
        res=conn.getresponse()
        if optional and res.status==404:return None
        if res.status not in (200,201):
            why={401:"Anahtar geçersiz veya süresi dolmuş.",403:"Depo seçimini ve iki yazma iznini kontrol et.",404:"Depo adını ve anahtarın erişimini kontrol et.",409:"Depo değişti. Yeniden kontrol et.",422:"Dal adını ve dosyayı kontrol et."}
            raise Problem(str(res.status)+" • "+why.get(res.status,"GitHub işlemi tamamlamadı."))
        return json.loads(res.read())
    finally:conn.close()
def check_repo(s):
    s=s.strip().rstrip('/').removeprefix("https://github.com/") if hasattr(str,'removeprefix') else re.sub('^https://github.com/','',s.strip().rstrip('/'))
    if not re.fullmatch(r'[A-Za-z0-9-]{1,39}/[A-Za-z0-9_-]{1,100}',s):raise Problem("Kullanıcı adı ve depo adı gerekli.")
    return s
def game():
    p=pathlib.Path("index.html")
    if not p.is_file() or p.is_symlink() or not 1<=p.stat().st_size<=700000:raise Problem("Klasörde uygun index.html bulunamadı.")
    b=p.read_bytes()
    if b'<html' not in b.lower() or re.search(rb'(?:github[_]pat|gh[pousr]|evren[_]llm|sk-proj)[_-]|BEGIN .*PRIVATE KEY',b):raise Problem("HTML içeriğini ve kişisel bilgileri kontrol et.")
    return b
def publish(repo,t,log=print):
    html=game()
    if not t.isascii() or not re.fullmatch(r'[A-Za-z0-9_]{30,255}',t):raise Problem("Sadece GitHub anahtarını yapıştır.")
    root='/repos/'+check_repo(repo)
    meta=request(t,root)
    if meta['private'] or meta['default_branch']!='main':raise Problem("Herkese açık, ana dalı main olan bir oyun deposu seç.")
    user=meta['owner']['login']
    if request(t,'/user')['login'].lower()!=user.lower():raise Problem("Kendi oyun deponu seç.")
    author=dict(name=user,email=str(meta['owner']['id'])+'+'+user+'@users.noreply.github.com')
    def read(name):
        f=request(t,root+'/contents/'+name+'?ref=main',optional=True)
        if f is not None and (not isinstance(f,dict) or f.get('type')!='file' or f.get('encoding')!='base64'):raise Problem("Mevcut dosyayı doğrulayamadım.")
        return f
    def upload(name,body,f):
        if f and base64.b64decode(f['content'])==body:
            log(name+" zaten güncel.")
            return
        payload=dict(branch='main',message='Yıldız Avı • '+name,committer=author,author=author,content=base64.b64encode(body).decode())
        if f:payload['sha']=f['sha']
        response=request(t,root+'/contents/'+name,payload)
        log(name+" gönderildi • "+response['commit']['sha'][:7])
    wf='.github/workflows/pages.yml'
    existing=read(wf)
    if existing and base64.b64decode(existing['content'])!=WORKFLOW:raise Problem("Depoda farklı bir yayın ayarı var. Boş oyun deposunu seç.")
    old=read('index.html')
    if old and not existing and base64.b64decode(old['content'])!=html:raise Problem("Bu depoda başka bir site var. Boş depo seç.")
    upload('index.html',html,old)
    upload(wf,WORKFLOW,existing)
    log("GitHub → Actions bölümünde yeşil tiki bekle.")
    log("https://"+user.lower()+".github.io/"+repo.split('/')[1]+"/")
def run():
    repo=check_repo(sys.argv[1] if len(sys.argv)>1 else input("Oyun deponun bağlantısı  "))
    game()
    print("YILDIZ AVI  •  "+repo+"  •  main")
    print("Herkese açık oyunun index.html dosyası ve yayın ayarı gönderilecek.")
    if not sys.stdin.isatty():raise Problem("Bu komutu kendi terminalinde çalıştır.")
    warnings.simplefilter('error',getpass.GetPassWarning)
    token=getpass.getpass("GitHub anahtarını yapıştır ve Enter'a bas (görünmez)  ").strip()
    while True:
        publish(repo,token)
        if input("Güncellemek için G ve Enter • Çıkmak için Enter  ").lower()!='g':return
def window(repo):
    import tkinter as tk
    root=tk.Tk()
    root.title('Yıldız Avı • GitHub yayını')
    root.configure(bg='#101833')
    root.geometry('650x520')
    font=('Segoe UI',12)
    def label(s,fg='#e4ebff',size=12):
        w=tk.Label(root,text=s,fg=fg,bg='#101833',font=('Segoe UI',size),anchor='w',justify='left',wraplength=582)
        w.pack(fill='x',padx=34,pady=4)
        return w
    tk.Frame(root,height=15,bg='#101833').pack()
    label('★   Yıldız Avı', '#ffcf65',22)
    label(repo+'   /   main','#7dedd5',15)
    label('Herkese açık oyun dosyanı ve yayın ayarını GitHub’a gönder.')
    label('GitHub anahtarını buraya yapıştır. Sohbete yazma.','#aabadd')
    entry=tk.Entry(root,show='•',font=font,relief='flat',borderwidth=9)
    entry.pack(fill='x',padx=34,pady=7)
    entry.focus_set()
    def send():
        button.config(state='disabled')
        text.config(text='Gönderiliyor…',fg='#ffcf65')
        root.update_idletasks()
        lines=[]
        try:
            publish(repo,entry.get().strip(),lines.append)
            button.config(text='Oyunu güncelle')
            text.config(text='\n'.join(lines),fg='#7dedd5')
        except Problem as err:text.config(text=str(err),fg='#ffcf65')
        except Exception:text.config(text='İnternet bağlantısını ve dosyanı kontrol et.',fg='#ffcf65')
        finally:button.config(state='normal')
    button=tk.Button(root,command=send,text='Oyunu gönder',font=('Segoe UI',13,'bold'),relief='flat',bg='#ffcf65',fg='#111834',pady=7)
    button.pack(fill='x',padx=34,pady=8)
    text=label('Hazır • index.html')
    label('Anahtar yalnızca bu pencere açıkken kullanılır. İşin bitince kapat.','#aabadd',10)
    root.mainloop()
def start():
    if len(sys.argv)>1 and '--terminal' not in sys.argv:
        repo=check_repo(sys.argv[1])
        game()
        try:import tkinter
        except ImportError:pass
        else:
            try:return window(repo)
            except tkinter.TclError:pass
    run()

if __name__=='__main__':
    try:start()
    except Problem as err:sys.exit(str(err))
    except (EOFError,KeyboardInterrupt):sys.exit("Kapatıldı.")
    except Exception:sys.exit("İşlem durdu. Terminali ve ağ bağlantını kontrol et.")
