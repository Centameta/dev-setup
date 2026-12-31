"""Times shells inside a real Windows pseudo-console, the layer that Windows
Terminal, VS Code, WezTerm and Zellij all use. Prints one line per measurement."""
import os, re, statistics, sys, time
from winpty import PtyProcess, Backend

HOME = os.environ["USERPROFILE"]
REPO = os.getcwd()
ZSH = r"C:\msys64\usr\bin\zsh.exe"
ZENV = {"HOME": HOME, "MSYSTEM": "UCRT64", "MSYS2_PATH_TYPE": "inherit", "CHERE_INVOKING": "1", "SHELL": "/usr/bin/zsh"}
ANSI = re.compile(r"\x1b\[[0-9;?]*[ -/]*[@-~]|\x1b\][^\x07]*(\x07|\x1b\\)|\x1b.")

class Term:
    def __init__(self, cmd, env=None):
        e = dict(os.environ); e.update(env or {}); e["TERM"] = "xterm-256color"
        self.p = PtyProcess.spawn(cmd, cwd=REPO, env=e, dimensions=(40, 140), backend=Backend.ConPTY)
        self.buf = ""
    def wait(self, text, limit=60):
        end = time.time() + limit
        while time.time() < end:
            try: got = self.p.read(65536)
            except EOFError: break
            if got:
                self.buf += got
                if "\x1b[6n" in got: self.p.write("\x1b[1;1R")
                if "\x1b[c" in got: self.p.write("\x1b[?62;22c")
                if text in ANSI.sub("", self.buf): return True
            else: time.sleep(0.002)
        return False
    def screen(self, n=1500): return ANSI.sub("", self.buf)[-n:]
    def close(self):
        try: self.p.terminate(force=True)
        except Exception: pass

def shell(name, cmd, env, add):
    starts = []
    for _ in range(6):
        t = time.time(); s = Term(cmd, env); s.p.write(add("GO", 1) + "\r")
        ok = s.wait("GO_2"); starts.append((time.time() - t) * 1000)
        if not ok: print(name, "NO PROMPT", repr(s.screen())); s.close(); return
        s.close()
    s = Term(cmd, env); s.p.write(add("GO", 1) + "\r"); s.wait("GO_2"); time.sleep(1.5)
    trips = []
    for i in range(20):
        s.buf = ""; t = time.time(); s.p.write(add("T%d" % i, i) + "\r"); s.wait("T%d_%d" % (i, i + 1), 20)
        trips.append((time.time() - t) * 1000)
    # Three commands typed ahead: the time includes drawing the prompt twice.
    chain = []
    for i in range(8):
        s.buf = ""; t = time.time()
        for k in range(5): s.p.write(add("C%d%d" % (i, k), k) + "\r")
        s.wait("C%d4_5" % i, 30); chain.append((time.time() - t) * 1000 / 5)
    print(f"{name}: first start {starts[0]:.0f} ms, later starts median {statistics.median(starts[1:]):.0f} ms, "
          f"command median {statistics.median(trips):.0f} ms, command plus new prompt {statistics.median(chain):.0f} ms")
    if "-v" in sys.argv: print(s.screen(600))
    s.close()

zadd = lambda tag, i: f"echo {tag}_$(({i}+1))"
padd = lambda tag, i: f"echo {tag}_$({i}+1)"
shell("zsh with the shared settings", [ZSH, "-li"], ZENV, zadd)
shell("zsh without settings", [ZSH, "-f"], ZENV, zadd)
shell("PowerShell 7 with the shared settings", ["pwsh", "-NoLogo"], {}, padd)
shell("PowerShell 7 without settings", ["pwsh", "-NoLogo", "-NoProfile"], {}, padd)

def inside(name, first, env, start, marker, more):
    s = Term(first, env); s.wait(">" if "pwsh" in first[0] else "$", 5); time.sleep(4); s.buf = ""
    s.p.write(start + "\r"); time.sleep(6); s.p.write(more + "\r"); ok = s.wait(marker, 30)
    print(f"{name}: {'works' if ok else 'FAILS'}"); print("  | " + "\n  | ".join(s.screen(900).splitlines()[-14:])); s.close()

inside("tmux started from zsh", [ZSH, "-li"], ZENV, "tmux new -s t", "IN_7_tmux", "echo IN_$((3+4))_${TMUX:+tmux}")
inside("zellij with zsh", [ZSH, "-li"], ZENV, "zellij --session z options --default-shell C:/msys64/usr/bin/zsh.exe", "IN_7_5", "echo IN_$((3+4))_${ZSH_VERSION%%.*}")
