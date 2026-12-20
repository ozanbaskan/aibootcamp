"""Run on an isolated test desktop with the official RustDesk client available."""
import time,subprocess as sp,sys,os
from unittest.mock import patch
from pathlib import Path
import evren

def main():
    root=evren.tk.Tk()
    gui=evren.Assistant(root)
    root.update()
    try:
        def hit(label):
            for w in gui.body.winfo_children():
                if isinstance(w,evren.tk.Button) and label==w.cget("text"):
                    w.invoke()
                    root.update()
                    return
            raise AssertionError("button missing")
        hit("Uzaktan yardım")
        with patch.object(evren.webbrowser,"open") as fallback:
            hit("RustDesk’i aç")
            assert not fallback.called, "Desktop client was not detected"
        for _ in range(20):
            time.sleep(1)
            if evren.MAC:
                ok=sp.run(["pgrep","-if",r"/RustDesk[.]app/Contents/MacOS/[rR]ust[dD]esk$"],capture_output=True).returncode==0
            else:
                ok=sp.run(["xdotool","search","--onlyvisible","--name","^RustDesk$"],capture_output=True).returncode==0
            if ok:
                print("PASS: assistant opened the installed RustDesk client")
                return
        raise AssertionError("Desktop client did not start")
    finally:root.destroy()
if __name__=="__main__":main()

