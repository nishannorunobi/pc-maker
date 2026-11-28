#!/usr/bin/env python3
"""bluetooth_common.py — what every app_util/bluetooth/<folder>/*.py shares (story PCMAKER-21, epic PCMAKER-20).

  start()        --help from the door's header · mirror log (workspace starter, or pc-maker/logs/ on a fresh PC)
  environment()  package manager · init · audio · desktop · OS — unknown → WARN + default, never stop
  run()          a program, its output captured and returned (the caller shows it — never swallowed)
  run_live()     a program shown line by line as it runs (sudo asks for the password inside the run)
  do_action()    one fix action from known_fixes.conf → the right command for THIS environment
  row() · title() · say()   the colours every door prints with

Standard library only, offline. Every path is read under BT_ROOT (default /) so tests use a temp tree,
and every program is found on PATH so tests put fakes first — the real systemctl / sudo are never called.
"""
import datetime
import os
import pathlib
import re
import shutil
import subprocess
import sys

BOLD, DIM, RED, GREEN, YELLOW, CYAN, OFF = ("\033[1m", "\033[2m", "\033[31m", "\033[32m", "\033[33m",
                                           "\033[36m", "\033[0m")
HERE = pathlib.Path(__file__).resolve().parent
BT_DIR = HERE.parent                                   # app_util/bluetooth/
PCMAKER = BT_DIR.parent.parent                         # pc-maker/
ROOT = pathlib.Path(os.environ.get("BT_ROOT", "/"))
LOGS = pathlib.Path(os.environ.get("BT_LOG_DIR", PCMAKER / "logs"))   # git-ignored; tests use a temp dir

# defaults when a fact cannot be found (rule: run on the default + WARN, never stop)
DEFAULTS = {"pkg": "apt", "init": "systemd", "audio": "pulseaudio"}

# package names per package manager — what "bluez", "audio module" … mean on each
PACKAGES = {
    "apt":    {"bluez": "bluez", "blueman": "blueman",
               "audio_pulseaudio": "pulseaudio-module-bluetooth", "audio_pipewire": "libspa-0.2-bluetooth"},
    "dnf":    {"bluez": "bluez", "blueman": "blueman",
               "audio_pulseaudio": "pulseaudio-module-bluetooth", "audio_pipewire": "pipewire-pulseaudio"},
    "pacman": {"bluez": "bluez", "blueman": "blueman",
               "audio_pulseaudio": "pulseaudio-bluetooth", "audio_pipewire": "pipewire-pulse"},
}
INSTALL = {"apt": ["apt-get", "install", "-y"], "dnf": ["dnf", "install", "-y"],
           "pacman": ["pacman", "-S", "--noconfirm", "--needed"]}


# ── start: --help + mirror log ──────────────────────────────────────────────────────────────────────────
def start():
    """--help (anywhere in the args: the doors put their part first) → the door's header, exit 0.
    Then the mirror log: inside the owner's workspace the shared starter's (fd-level, child output too),
    on a fresh PC our own into pc-maker/logs/. BT_NO_MIRROR_LOG=1 (the tests) → no log."""
    door = os.environ.pop("STARTER", "")
    sys.path[:0] = [str(p / "ccc/scripts/lib/python_starter") for p in HERE.parents
                    if (p / "mountspace").is_dir()][:1]
    try:
        import starter
    except ImportError:
        starter = None
    if any(a in ("-h", "--help") for a in sys.argv[1:]):
        if starter and door.endswith(".sh") and os.path.isfile(door):
            print(starter.header_help(door))
        else:
            print_header(door)
        sys.exit(0)
    if not door or os.environ.get("BT_NO_MIRROR_LOG") == "1":
        return
    if starter:
        starter.start_mirror_log(door, True)
    else:
        _start_own_log(door)


def print_header(door):
    if not door or not os.path.isfile(door):
        print("see the header of the .sh you ran")
        return
    for line in open(door, encoding="utf-8").read().splitlines()[1:]:
        if not line.startswith("#"):
            break
        if line.startswith("# ─"):
            continue
        text = line[2:]
        m = re.match(r"([A-Z][A-Za-z ]+?)(\s{2,}.*)$", text)     # "What for    …" → the label in bold
        print(f"{BOLD}{m.group(1)}{OFF}{m.group(2)}" if m else text)


class _Tee:
    def __init__(self, screen, log):
        self.screen, self.log = screen, log

    def write(self, s):
        self.screen.write(s)
        stamp = datetime.datetime.now().strftime("[%Y-%m-%d %H:%M:%S] ")
        self.log.write("".join(stamp + ln for ln in re.sub(r"\033\[[0-9;]*m", "", s).splitlines(True)))
        self.log.flush()
        return len(s)

    def flush(self):
        self.screen.flush()

    def __getattr__(self, name):
        return getattr(self.screen, name)


def _start_own_log(door):
    """No workspace (a fresh PC): mirror into pc-maker/logs/<same folders>/<name>_sh.log (git-ignored)."""
    try:
        rel = pathlib.Path(door).resolve().relative_to(PCMAKER)
    except ValueError:
        return
    log = LOGS / rel.parent / f"{rel.stem}_sh.log"
    log.parent.mkdir(parents=True, exist_ok=True)
    fh = open(log, "a", encoding="utf-8")
    sys.stdout, sys.stderr = _Tee(sys.stdout, fh), _Tee(sys.stderr, fh)


# ── print ───────────────────────────────────────────────────────────────────────────────────────────────
def title(text):
    print(f"\n{BOLD}{text}{OFF}\n{CYAN}{'─' * 60}{OFF}")


def row(name, ok, text):
    mark = {True: f"{GREEN}✓ PASS{OFF}", False: f"{RED}✗ FAIL{OFF}", None: f"{YELLOW}– SKIP{OFF}"}[ok]
    print(f"  {BOLD}{name:<16}{OFF} {mark}  {text}")


def say(kind, text):
    colour = {"ok": GREEN, "warn": YELLOW, "fail": RED, "info": CYAN}.get(kind, "")
    print(f"  {colour}{text}{OFF}")


# ── run programs (output never swallowed: returned or shown) ───────────────────────────────────────────
def have(program):
    return shutil.which(program) is not None


def run(cmd, timeout=20):
    """→ (exit code, stdout + stderr). Missing program → (127, 'not found: x')."""
    if not have(cmd[0]):
        return 127, f"not found: {cmd[0]}"
    try:
        p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=timeout,
                           stdin=subprocess.DEVNULL)
        return p.returncode, p.stdout.strip()
    except subprocess.TimeoutExpired:
        return 124, f"timed out after {timeout}s: {' '.join(cmd)}"


def run_live(cmd, sudo=False):
    """Show the program's output line by line; sudo=True asks for the password inside the run. → exit code."""
    if sudo and os.geteuid() != 0:
        cmd = ["sudo"] + cmd
    if not have(cmd[0]):
        say("fail", f"not found: {cmd[0]}")
        return 127
    print(f"  {DIM}$ {' '.join(cmd)}{OFF}")
    p = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    for line in p.stdout:
        print(f"    {line.rstrip()}")
    return p.wait()


# ── environment ─────────────────────────────────────────────────────────────────────────────────────────
def os_name():
    f = ROOT / "etc/os-release"
    if f.is_file():
        m = re.search(r'^PRETTY_NAME="?([^"\n]*)', f.read_text(), re.M)
        if m:
            return m.group(1)
    return "unknown Linux"


def environment(warn=True):
    env = {"os": os_name(), "desktop": os.environ.get("XDG_CURRENT_DESKTOP", "") or "unknown"}
    env["pkg"] = next((k for k, p in (("apt", "apt-get"), ("dnf", "dnf"), ("pacman", "pacman")) if have(p)), "")
    if (ROOT / "run/systemd/system").is_dir() and have("systemctl"):
        env["init"] = "systemd"
    elif have("rc-service"):
        env["init"] = "openrc"
    else:
        env["init"] = ""
    rc, out = run(["pactl", "info"])
    env["audio"] = ("pipewire" if "pipewire" in out.lower() else "pulseaudio") if rc == 0 else ""
    for key, default in DEFAULTS.items():
        if not env[key]:
            env[key] = default
            if warn:
                say("warn", f"⚠ {key} not found on this PC — using the default: {default}")
    return env


def env_line(env):
    return f"{env['os']} · {env['pkg']} · {env['init']} · {env['audio']} · {env['desktop']}"


def package(env, name):
    """'bluez' / 'audio' → the package name for this PC's package manager + audio stack."""
    key = f"audio_{env['audio']}" if name == "audio" else name
    return PACKAGES.get(env["pkg"], PACKAGES["apt"]).get(key, name)


def package_installed(env, pkg):
    if env["pkg"] == "apt":
        rc, out = run(["dpkg-query", "-W", "-f=${Status}", pkg])
        return rc == 0 and "install ok installed" in out
    if env["pkg"] == "dnf":
        return run(["rpm", "-q", pkg])[0] == 0
    return run(["pacman", "-Q", pkg])[0] == 0


# ── fix actions (known_fixes.conf names these — one action → the command for THIS environment) ─────────
def action_commands(env, action, arg):
    """→ list of (command, needs sudo) — empty for advice. Unknown action → ValueError."""
    if action == "service.enable":
        if env["init"] == "openrc":
            return [(["rc-update", "add", arg, "default"], True), (["rc-service", arg, "start"], True)]
        return [(["systemctl", "enable", "--now", arg], True)]
    if action == "rfkill.unblock":
        return [(["rfkill", "unblock", arg], True)]
    if action == "module.load":
        return [(["modprobe", arg], True)]
    if action == "package.install":
        return [(INSTALL.get(env["pkg"], INSTALL["apt"]) + [package(env, arg)], True)]
    if action == "adapter.power_on":
        return [(["bluetoothctl", "power", "on"], False)]
    if action == "audio.load_module":
        return [(["pactl", "load-module", arg], False)]
    if action == "advice":
        return []
    raise ValueError(f"unknown fix action: {action}")


def do_action(env, action, arg):
    """Run one fix action live. → True when every command exited 0 (advice → False: nothing was done)."""
    cmds = action_commands(env, action, arg)
    if not cmds:
        say("warn", f"→ {arg}")
        return False
    if any(s for _, s in cmds) and os.geteuid() != 0:
        say("info", "needs your password (sudo) — asked now:")
    return all(run_live(c, sudo=s) == 0 for c, s in cmds)
