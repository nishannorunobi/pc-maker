#!/usr/bin/env python3
"""fake_pc.py — a fake PC for the app_util/bluetooth tests (story PCMAKER-21): a temp tree + fake programs.

  pc = FakePC(service="disabled", packages=[...], ...)   → temp root (sys/, etc/, run/) + bin/ of fakes
  pc.run(program.py, part)                               → (exit code, output) with PATH = the fakes ONLY
  pc.run_code(python)                                    → the same, for a few lines of Python
  pc.calls()                                             → every fake program call, in order
  pc.cleanup()

PATH holds nothing but the fakes, so the real systemctl / sudo / apt-get / bluetoothctl can never be
reached. The same file is the fake program: run as  <bin>/systemctl …  it acts as that program,
reading and changing the state in <tmp>/state.json.
"""
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

PROGRAMS = ["systemctl", "sudo", "dpkg-query", "rpm", "pacman", "apt-get", "dnf", "pactl", "bluetoothctl",
            "rfkill", "modprobe", "journalctl", "dmesg", "uname", "rc-service", "rc-update",
            "blueman-manager", "pavucontrol", "gnome-control-center"]


class FakePC:
    def __init__(self, service="disabled", active=False, packages=("bluez", "blueman", "pulseaudio-module-bluetooth"),
                 modules=("module-bluetooth-discover",), powered=True, adapter=True, drivers=("bluetooth", "btusb"),
                 soft=False, hard=False, init="systemd", pkg="apt", audio="pulseaudio", windows=("blueman-manager", "pavucontrol"),
                 fail=()):
        self.tmp = pathlib.Path(tempfile.mkdtemp(prefix="bt_fake_pc_"))
        self.root, self.bin = self.tmp / "root", self.tmp / "bin"
        self.bin.mkdir(parents=True)
        r = self.root
        (r / "etc").mkdir(parents=True)
        (r / "etc/os-release").write_text('PRETTY_NAME="Fake Linux 1.0"\n')
        if init == "systemd":
            (r / "run/systemd/system").mkdir(parents=True)
        if adapter:
            (r / "sys/class/bluetooth/hci0").mkdir(parents=True)
        for d in drivers:
            (r / "sys/module" / d).mkdir(parents=True)
        rf = r / "sys/class/rfkill/rfkill0"
        rf.mkdir(parents=True)
        (rf / "type").write_text("bluetooth\n")
        (rf / "soft").write_text("1\n" if soft else "0\n")
        (rf / "hard").write_text("1\n" if hard else "0\n")
        self.state = {"enabled": service == "enabled", "active": active, "packages": list(packages),
                      "modules": list(modules), "powered": powered, "audio": audio, "fail": list(fail)}
        self.save()
        skip = {"apt": {"dnf", "pacman", "rpm"}, "dnf": {"apt-get", "dpkg-query", "pacman"},
                "pacman": {"apt-get", "dpkg-query", "dnf", "rpm"}}[pkg]
        if init != "systemd":
            skip |= {"systemctl"}
        else:
            skip |= {"rc-service", "rc-update"}
        if audio == "none":
            skip |= {"pactl"}
        skip |= {w for w in ("blueman-manager", "pavucontrol", "gnome-control-center") if w not in windows}
        for p in PROGRAMS:
            if p in skip:
                continue
            f = self.bin / p
            f.write_text(f"#!{sys.executable}\nimport sys; sys.path.insert(0, {str(pathlib.Path(__file__).parent)!r})\n"
                         "import fake_pc; fake_pc.act()\n")
            f.chmod(0o755)

    def save(self):
        (self.tmp / "state.json").write_text(json.dumps(self.state))

    def load(self):
        self.state = json.loads((self.tmp / "state.json").read_text())
        return self.state

    def env(self, **extra):
        e = {"PATH": str(self.bin), "HOME": str(self.tmp), "BT_ROOT": str(self.root), "FAKE_PC": str(self.tmp),
             "BT_FIX_LOG": str(self.tmp / "FIX_LOG.md"), "BT_NO_MIRROR_LOG": "1", "BT_LOG_DIR": str(self.tmp / "logs"), "LANG": "C.UTF-8"}
        e.update(extra)
        return e

    def run(self, program, *args, **extra):
        p = subprocess.run([sys.executable, str(program), *args], env=self.env(**extra), text=True,
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, timeout=60)
        return p.returncode, p.stdout

    def run_code(self, code, **extra):
        """Python code with lib/ importable, on this fake PC → (exit code, output)."""
        lib = str(pathlib.Path(__file__).resolve().parent)
        p = subprocess.run([sys.executable, "-c", f"import sys; sys.path.insert(0, {lib!r})\n" + code],
                           env=self.env(**extra), text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                           stdin=subprocess.DEVNULL, timeout=60)
        return p.returncode, p.stdout

    def calls(self):
        f = self.tmp / "calls.log"
        return f.read_text().splitlines() if f.is_file() else []

    def cleanup(self):
        shutil.rmtree(self.tmp, ignore_errors=True)


# ── the fake programs ──────────────────────────────────────────────────────────────────────────────────────
def act():
    tmp = pathlib.Path(os.environ["FAKE_PC"])
    root = pathlib.Path(os.environ["BT_ROOT"])
    name, args = os.path.basename(sys.argv[0]), sys.argv[1:]
    with open(tmp / "calls.log", "a") as fh:
        fh.write(" ".join([name] + args) + "\n")
    sf = tmp / "state.json"
    st = json.loads(sf.read_text())
    if name in st["fail"]:
        print(f"{name}: fake failure")
        sys.exit(1)
    out, rc = "", 0
    if name == "sudo":
        sys.exit(subprocess.run(args).returncode)
    elif name == "systemctl":
        if args[:1] == ["is-enabled"]:
            out, rc = ("enabled", 0) if st["enabled"] else ("disabled", 1)
        elif args[:1] == ["is-active"]:
            out, rc = ("active", 0) if st["active"] else ("inactive", 3)
        elif args[:2] == ["enable", "--now"]:
            st["enabled"] = st["active"] = True
            out = "Created symlink … bluetooth.service"
    elif name in ("rc-service", "rc-update"):
        if args[-1:] == ["status"]:
            rc = 0 if st["active"] else 3
        elif args[:1] == ["show"]:
            out = "bluetooth | default" if st["enabled"] else ""
        elif args[:1] == ["add"]:
            st["enabled"] = True
        elif args[-1:] == ["start"]:
            st["active"] = True
    elif name == "dpkg-query":
        pkg = args[-1]
        if pkg in st["packages"]:
            out = "install ok installed" if "Status" in args[1] else "1.0-fake"
        else:
            out, rc = f"dpkg-query: no packages found matching {pkg}", 1
    elif name in ("apt-get", "dnf") or (name == "pacman" and args[:1] == ["-S"]):
        st["packages"].append(args[-1])
        out = f"Setting up {args[-1]} (fake) …"
    elif name in ("rpm", "pacman"):
        pkg = args[-1]
        out, rc = (f"{pkg} 1.0-fake", 0) if pkg in st["packages"] else (f"package {pkg} is not installed", 1)
    elif name == "pactl":
        if args[:1] == ["info"]:
            out = "Server Name: PulseAudio (on PipeWire 1.0.5)" if st["audio"] == "pipewire" else "Server Name: pulseaudio"
        elif args[:3] == ["list", "modules", "short"]:
            out = "\n".join(f"{i}\t{m}\t" for i, m in enumerate(st["modules"]))
        elif args[:1] == ["load-module"]:
            st["modules"].append(args[1])
            out = "42"
    elif name == "bluetoothctl":
        if args == ["--version"]:
            out = "bluetoothctl: 5.72"
        elif args[:1] == ["show"]:
            out = "Controller AA:BB:CC:DD:EE:FF\n\tPowered: " + ("yes" if st["powered"] else "no")
        elif args[:2] == ["power", "on"]:
            st["powered"] = True
            out = "Changing power on succeeded"
    elif name == "rfkill":
        (root / "sys/class/rfkill/rfkill0/soft").write_text("0\n")
    elif name == "modprobe":
        (root / "sys/module" / args[-1]).mkdir(parents=True, exist_ok=True)
    elif name in ("journalctl", "dmesg"):
        out = "fake: Bluetooth: hci0: firmware loaded\nfake: something else"
    elif name == "uname":
        out = "6.8.0-fake"
    sf.write_text(json.dumps(st))
    if out:
        print(out)
    sys.exit(rc)


# ── the PASS / FAIL list every test file prints ────────────────────────────────────────────────────────────
class Results:
    def __init__(self, title):
        self.title, self.failed, self.count = title, [], 0
        print(f"\n\033[1m{title}\033[0m\n\033[36m{'─' * 60}\033[0m")

    def check(self, name, ok, output=""):
        self.count += 1
        mark = "\033[32m✓ PASS" if ok else "\033[31m✗ FAIL"
        print(f"  {mark}\033[0m  {name}")
        if not ok:
            self.failed.append(name)
            for line in str(output).splitlines()[-15:]:      # the error bubbles up: the program's last lines
                print(f"        {line}")

    def done(self):
        ok = self.count - len(self.failed)
        print()
        if self.failed:
            print(f"  \033[31m✗ FAIL — {ok}/{self.count} · failed: {' · '.join(self.failed)}\033[0m")
            return 1
        print(f"  \033[32m✓ PASS — {ok}/{self.count}\033[0m")
        return 0
