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

