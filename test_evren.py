import json, os, sqlite3, tempfile, tomllib, unittest, uuid
from pathlib import Path
from unittest.mock import patch
import evren as e

class Tests(unittest.TestCase):
    def setUp(self):
        d=tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        root=Path(d.name)/"Öğrenci test"
        patches=patch.multiple(e,ROOT=root,PROFILE=root/"Ders",APPID="org.evren.test."+uuid.uuid4().hex)
        patches.start()
        self.addCleanup(patches.stop)
        self.data={"data":[dict(id=n,task="chat",capabilities={"tools":True}) for n in ("glm-5.3","qwen3.8-flash-next",'bad"model')]}
    def test_profile(self):
        self.assertFalse(e.installed())
        e.prepare(e.models(self.data))
        self.assertTrue(e.installed())
        f=e.PROFILE/"config.toml"
        cfg=tomllib.loads(f.read_text())
        self.assertEqual(cfg["model"],"qwen3.8-flash-next")
        self.assertEqual(cfg["sandbox_mode"],"workspace-write")
        self.assertEqual(len(json.loads(Path(cfg["model_catalog_json"]).read_text())["models"]),2)
        chat=e.PROFILE/"sessions"/"unchanged.txt"
        chat.parent.mkdir()
        chat.write_text("test")
        f.write_text(f.read_text().replace("workspace-write","danger-full-access")+'\n[desktop]\nkeep = true\n')
        with sqlite3.connect(e.PROFILE/".codex-global-state.sqlite") as db:
            db.execute("insert into settings values('test','state','true')")
        e.prepare(e.models(self.data),True)
        cfg=tomllib.loads(f.read_text())
        self.assertEqual(cfg["sandbox_mode"],"workspace-write")
        self.assertTrue(cfg["desktop"]["keep"])
        self.assertEqual(chat.read_text(),"test")
        self.assertEqual(db.execute("select value from settings where scope='test'").fetchone()[0],"true")
        db.close()
    def test_isolation(self):
        with patch.dict(os.environ,{"EVREN_API_KEY":"mock","CODEX_HOME":str(e.PROFILE)}):
            self.assertNotIn("EVREN_API_KEY",e.environment())
            self.assertNotIn("CODEX_HOME",e.environment())
            self.assertEqual(e.environment("mock")["CODEX_HOME"],str(e.PROFILE))
        with patch.object(e.os,"kill") as kill:
            self.assertFalse(e.stop(Path("/test"),set()))
            kill.assert_not_called()

    @unittest.skipIf(e.MAC,"Linux only")
    def test_cli_discovery(self):
        with patch.object(Path,"home",return_value=e.ROOT),patch.dict(os.environ,{"PATH":"."}):
            self.assertIsNone(e.linux_cli())
            for version in ("v9.1.1","v22.2.0"):
                cli=e.ROOT/".nvm/versions/node"/version/"bin/codex"
                cli.parent.mkdir(parents=True)
                cli.touch(mode=0o700)
            self.assertEqual(e.linux_cli(),cli)
            self.assertEqual(e.cli_env(cli)["PATH"].split(os.pathsep)[0],str(cli.parent))
            standalone=e.ROOT/".local/bin/codex"
            standalone.parent.mkdir(parents=True)
            standalone.touch(mode=0o700)
            self.assertEqual(e.linux_cli(),standalone)

    @unittest.skipIf(e.MAC,"Linux only")
    def test_terminal_profile_and_ui(self):
        e.prepare(e.models(self.data),terminal=True)
        self.assertFalse((e.PROFILE/".codex-global-state.sqlite").exists())
        self.assertTrue(e.installed())
        root=e.tk.Tk()
        self.addCleanup(root.destroy)
        with patch.object(e,"linux_cli",return_value=Path("/usr/bin/codex")),patch.object(e,"desktop",return_value=Path("/opt/Codex/Codex")) as desktop,patch.object(e,"terminal_command"),patch.object(e.filedialog,"askdirectory") as folder,patch.object(e,"stop") as stop:
            app=e.Assistant(root)
            def buttons():
                return [w["text"] for w in app.body.winfo_children() if isinstance(w,e.tk.Button)]
            def choices():
                return [w for row in app.body.winfo_children() if isinstance(row,e.tk.Frame) for w in row.winfo_children()]
            self.assertEqual([w["text"].splitlines()[0] for w in choices()],["ChatGPT masaüstü","Codex terminali"])
            with patch.object(app,"begin") as begin:
                for repair in (False,True):
                    if repair:app.reinstall()
                    for i,choice in enumerate(choices()):
                        choice.invoke()
                        begin.assert_called_with(repair,bool(i))
            app.home()
            self.assertIn("Normal ChatGPT’yi aç",buttons())
            desktop.side_effect=e.Problem("E101")
            app.home()
            self.assertIn("Terminal",buttons()[0])
            self.assertNotIn("Normal ChatGPT’yi aç",buttons())
            with patch.object(app,"lookup") as lookup:
                for directory in ("",str(Path.home()),"/"):
                    folder.return_value=directory
                    app.begin()
                    lookup.assert_not_called()
                folder.return_value=str(e.ROOT)
                app.begin()
                lookup.assert_called_once()
                self.assertEqual(app.project,e.ROOT.resolve())
            stop.assert_not_called()
    @unittest.skipIf(e.MAC,"Linux only")
    def test_project_recovery(self):
        home=e.ROOT
        home.mkdir()
        root=e.tk.Tk()
        self.addCleanup(root.destroy)
        app=e.Assistant(root)
        def button(text):
            return next(w for w in app.body.winfo_children() if isinstance(w,e.tk.Button) and w["text"]==text)
        with patch.object(Path,"home",return_value=home),patch.object(app,"lookup") as lookup:
            existing=home/"EVREN-Projem"
            existing.mkdir()
            (existing/"site.txt").write_text("kalsın")
            alias=home/"ev"
            alias.symlink_to(home)
            for folder in (home,alias,Path("/"),home/"yok"):
                app.use_project(folder)
                button("Başka klasör seç")
                lookup.assert_not_called()
            self.assertFalse((home/"EVREN-Projem-2").exists())
            button("Yeni proje oluştur ve devam et").invoke()
            lookup.assert_called_once()
            self.assertEqual(app.project,home/"EVREN-Projem-2")
            self.assertEqual(list(app.project.iterdir()),[])
            self.assertEqual((existing/"site.txt").read_text(),"kalsın")
            lookup.reset_mock()
            with patch.object(e.tempfile,"NamedTemporaryFile",side_effect=PermissionError):
                app.use_project(existing)
                lookup.assert_not_called()
            with patch.object(e.filedialog,"askdirectory",return_value=str(existing)):
                button("Başka klasör seç").invoke()
                lookup.assert_called_once()
                self.assertEqual(app.project,existing)
            lookup.reset_mock()
            with patch.object(Path,"mkdir",side_effect=PermissionError):
                app.new_project()
                button("Başka klasör seç")
                lookup.assert_not_called()
    def test_interface(self):
        root=e.tk.Tk()
        self.addCleanup(root.destroy)
        ui=e.Assistant(root)
        for step in [ui.home,ui.entry,ui.keys,ui.support,lambda:ui.terms(1,dict(version=1,content="demo"))]:
            step()
            root.update_idletasks()
        self.assertEqual(str(ui.body.winfo_children()[-1]["state"]),"disabled")
    @unittest.skipUnless(e.MAC or os.getenv("EVREN_TEST_VAULT"),"isolated keyring only")
    def test_keyring(self):
        self.assertEqual(e.vault("get"),"")
        try:
            e.vault("save","test-item")
            self.assertEqual(e.vault("get"),"test-item")
            e.vault("save","updated-test")
            self.assertEqual(e.vault("get"),"updated-test")
        finally:e.vault("delete")
        self.assertEqual(e.vault("get"),"")
    def test_validation(self):
        with self.assertRaises(e.Problem):e.models({"data":[]})
        with self.assertRaises(e.Problem):e.api("bad","mock")
        with patch.object(e,"api") as request:
            root=e.tk.Tk()
            self.addCleanup(root.destroy)
            ui=e.Assistant(root)
            ui.status(dict(accepted=False,current_version=0))
            ui.status(dict(accepted=True,current_version=1,key_owner_mismatch=True))
            request.assert_not_called()

if __name__=="__main__":unittest.main()

