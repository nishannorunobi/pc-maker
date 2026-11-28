#!/usr/bin/env python3
"""test_open.py — auto tests of app_util/bluetooth/open/ (story PCMAKER-21, test item PCMAKER-24).

open.py runs on a FAKE PC (lib/fake_pc.py): PATH = the fakes only, the window programs are fakes that end
at once, their messages go to a temp logs/ — nothing opens on this PC, nothing is written into pc-maker/logs/.
"""
import os
import pathlib
import subprocess
import sys
import time

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "lib"))
import bluetooth_common as bt                                     # noqa: E402
import fake_pc                                                    # noqa: E402

OPEN = HERE / "open.py"
DOORS = ["open_bluetooth.sh", "open_sound_settings.sh", "test_open.sh"]


def called(pc, start, wait=3.0):
    """The window is started detached: wait until its fake has written its call."""
    end = time.time() + wait
    while time.time() < end:
        if any(c.startswith(start) for c in pc.calls()):
            return True
        time.sleep(0.05)
    return False


def case(t, name, pc_args, which, test):
    pc = fake_pc.FakePC(**pc_args)
    try:
        rc, out = pc.run(OPEN, which)
        t.check(name, test(rc, out, pc), out + "\ncalls:\n" + "\n".join(pc.calls()))
    finally:
        pc.cleanup()


def main():
    bt.start()
    t = fake_pc.Results("test_open — app_util/bluetooth/open/ on a fake PC")
    good = dict(service="enabled", active=True)
    case(t, "O1 bluetooth: Blueman found → blueman-manager started · pairing steps shown · exit 0", good, "bluetooth",
         lambda rc, out, pc: rc == 0 and called(pc, "blueman-manager") and "Pair → Trust → Connect" in out
         and (pc.tmp / "logs/app_util/bluetooth/open/blueman-manager_window.log").is_file())
    case(t, "O2 bluetooth: no Blueman → gnome-control-center bluetooth", dict(good, windows=("gnome-control-center",)),
         "bluetooth", lambda rc, out, pc: rc == 0 and called(pc, "gnome-control-center bluetooth"))
    case(t, "O3 bluetooth: no window program → ✗ + which script installs one · exit 1", dict(good, windows=()),
         "bluetooth", lambda rc, out, pc: rc == 1 and "install_bluetooth.sh" in out)
    case(t, "O4 bluetooth: service not running → ⚠ run fix_bluetooth.sh first (still opens)", {}, "bluetooth",
         lambda rc, out, pc: rc == 0 and "fix_bluetooth.sh" in out and called(pc, "blueman-manager"))
    case(t, "O5 sound: pavucontrol started · A2DP hint", good, "sound",
         lambda rc, out, pc: rc == 0 and called(pc, "pavucontrol") and "A2DP" in out)
    case(t, "O6 nothing that changes the PC is called (no sudo / systemctl enable)", good, "bluetooth",
         lambda rc, out, pc: not any(c.startswith("sudo") or " enable" in c for c in pc.calls()))

    ok_help = ok_syntax = ok_simple = True
    out_all = ""
    for d in DOORS:
        door = HERE / d
        env = {"PATH": f"{os.path.dirname(sys.executable)}:/usr/bin:/bin", "BT_NO_MIRROR_LOG": "1"}
        p = subprocess.run(["bash", str(door), "--help"], env=env, text=True, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, timeout=30)
        ok_help &= p.returncode == 0 and d in p.stdout
        ok_syntax &= subprocess.run(["bash", "-n", str(door)]).returncode == 0
        code = [ln for ln in door.read_text().splitlines()[1:] if ln.strip() and not ln.startswith("#")]
        ok_simple &= len(code) == 1 and code[0].startswith('STARTER="$0" exec python3 -u "$(dirname "$0")/')
        out_all += f"{d}: rc={p.returncode}\n{p.stdout[:300]}\n"
    t.check("O7 every door: --help shows its header · bash -n OK · invoking line only", ok_help and ok_syntax
            and ok_simple, out_all)
    return t.done()


if __name__ == "__main__":
    sys.exit(main())
