#!/usr/bin/env python3
"""test_check.py — auto tests of app_util/bluetooth/check/ (story PCMAKER-21, test item PCMAKER-24).

Every case runs check.py on a FAKE PC (lib/fake_pc.py): a temp tree + fake programs, PATH = the fakes only,
so the real systemctl / sudo / apt-get / bluetoothctl are never called and this PC is never changed.
"""
import os
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "lib"))
import bluetooth_common as bt                                     # noqa: E402
import fake_pc                                                    # noqa: E402

CHECK = HERE / "check.py"
DOORS = ["status_bluetooth.sh", "fix_bluetooth.sh", "show_bluetooth_log.sh", "show_bluetooth_version.sh"]
GOOD = dict(service="enabled", active=True)                       # a PC where Bluetooth works


def case(t, name, pc_args, part, test, **extra):
    pc = fake_pc.FakePC(**pc_args)
    try:
        rc, out = pc.run(CHECK, part, **extra)
        ok = test(rc, out, pc)
        t.check(name, ok, out + "\ncalls:\n" + "\n".join(pc.calls()))
    finally:
        pc.cleanup()


def fix_log(pc):
    f = pc.tmp / "FIX_LOG.md"
    return f.read_text() if f.is_file() else ""


def changed(pc):
    """Any call that would change the PC."""
    return [c for c in pc.calls() if c.split()[0] in ("sudo", "apt-get", "modprobe", "rfkill")
            or " enable " in f" {c} " or "power on" in c or "load-module" in c]


def main():
    bt.start()
    t = fake_pc.Results("test_check — app_util/bluetooth/check/ on a fake PC")

    # status — looks only
    case(t, "T1 status: this PC's case (service disabled + off) → FAIL rows · exit 1 · nothing changed", {}, "status",
         lambda rc, out, pc: rc == 1 and "start at boot" in out and "not running" in out and "fix_bluetooth.sh" in out
         and "SKIP" in out and not changed(pc))
    case(t, "T2 status: all good → PASS · exit 0", GOOD, "status",
         lambda rc, out, pc: rc == 0 and "✓ PASS — Bluetooth is ready" in out and "FAIL" not in out)

    # fix — the owner's case first
    case(t, "T3 fix: service disabled → sudo systemctl enable --now bluetooth (once) → PASS · FIX_LOG row", {}, "fix",
         lambda rc, out, pc: rc == 0 and pc.calls().count("sudo systemctl enable --now bluetooth") == 1
         and "service_disabled" in fix_log(pc) and "fixed" in fix_log(pc) and "PCMAKER-21" in fix_log(pc)
         and "needs your password (sudo)" in out)

    pc = fake_pc.FakePC()
    try:
        pc.run(CHECK, "fix")
        n = len(pc.calls())
        rc, out = pc.run(CHECK, "fix")
        new = pc.calls()[n:]
        t.check("T4 fix twice: 2nd run → nothing to do, no sudo, FIX_LOG unchanged",
                rc == 0 and "nothing to do" in out and not any(c.startswith("sudo") for c in new)
                and fix_log(pc).count("service_disabled") == 1, out)
    finally:
        pc.cleanup()

    case(t, "T5 fix: radio soft-blocked → rfkill unblock bluetooth → PASS", dict(GOOD, soft=True), "fix",
         lambda rc, out, pc: rc == 0 and "sudo rfkill unblock bluetooth" in pc.calls())
    case(t, "T6 fix: radio hard-blocked → advice (switch / Fn / BIOS) · no sudo · exit 1", dict(GOOD, hard=True), "fix",
         lambda rc, out, pc: rc == 1 and "Fn key" in out and not changed(pc) and "advice shown" in fix_log(pc))
    case(t, "T7 fix: no adapter → advice · exit 1", dict(GOOD, adapter=False), "fix",
         lambda rc, out, pc: rc == 1 and "no Bluetooth adapter" in out and "USB dongle" in out)
    case(t, "T8 fix: driver not loaded → sudo modprobe btusb", dict(GOOD, drivers=("bluetooth",)), "fix",
         lambda rc, out, pc: rc == 0 and "sudo modprobe btusb" in pc.calls())
    case(t, "T9 fix: bluez missing → sudo apt-get install -y bluez", dict(GOOD, packages=("pulseaudio-module-bluetooth",)),
         "fix", lambda rc, out, pc: rc == 0 and "sudo apt-get install -y bluez" in pc.calls())
    case(t, "T10 fix: adapter off → bluetoothctl power on (no sudo)", dict(GOOD, powered=False), "fix",
         lambda rc, out, pc: rc == 0 and "bluetoothctl power on" in pc.calls()
         and not any(c.startswith("sudo") for c in pc.calls()))
    case(t, "T11 fix: PulseAudio module not loaded → pactl load-module module-bluetooth-discover",
         dict(GOOD, modules=()), "fix",
         lambda rc, out, pc: rc == 0 and "pactl load-module module-bluetooth-discover" in pc.calls())
    case(t, "T12 fix: PipeWire + package missing → sudo apt-get install -y libspa-0.2-bluetooth",
         dict(GOOD, audio="pipewire", packages=("bluez",)), "fix",
         lambda rc, out, pc: rc == 0 and "sudo apt-get install -y libspa-0.2-bluetooth" in pc.calls())

    empty = pathlib.Path(fake_pc.tempfile.mkdtemp()) / "known_fixes.conf"
    empty.write_text("# nothing known\n")
    case(t, "T13 fix: no known fix → says so + 'bring … to Claude' · FIX_LOG 'open' · exit 1", {}, "fix",
         lambda rc, out, pc: rc == 1 and "no known fix for 'service_disabled'" in out and "Claude" in out
         and "| open |" in fix_log(pc) and not changed(pc), BT_KNOWN_FIXES=str(empty))
    case(t, "T14 fix: the fix command fails → its error shown · 'failed' · exit 1", dict(fail=["sudo"]), "fix",
         lambda rc, out, pc: rc == 1 and "sudo: fake failure" in out and "failed" in fix_log(pc))
    case(t, "T15 fix: openrc → sudo rc-update add bluetooth default + rc-service bluetooth start",
         dict(init="openrc"), "fix",
         lambda rc, out, pc: rc == 0 and "sudo rc-update add bluetooth default" in pc.calls()
         and "sudo rc-service bluetooth start" in pc.calls())
    case(t, "T16 fix: dnf PC → bluez checked with rpm, installed with sudo dnf install -y bluez",
         dict(GOOD, pkg="dnf", packages=("pulseaudio-module-bluetooth",)), "fix",
         lambda rc, out, pc: rc == 0 and "sudo dnf install -y bluez" in pc.calls())

    pc = fake_pc.FakePC(**GOOD)
    try:
        (pc.bin / "apt-get").unlink()
        rc, out = pc.run(CHECK, "status")
        t.check("T17 unknown package manager → ⚠ WARN + default apt, still runs", "pkg not found" in out
                and "default: apt" in out and "Bluetooth on this PC" in out, out)
    finally:
        pc.cleanup()

    case(t, "T18 log: service + kernel Bluetooth lines shown (no sudo)", GOOD, "log",
         lambda rc, out, pc: rc == 0 and "hci0: firmware loaded" in out and "something else" not in out.split(
             "kernel")[-1] and not changed(pc))
    case(t, "T19 version: bluetoothctl 5.72 · kernel · bluez 1.0-fake", GOOD, "version",
         lambda rc, out, pc: rc == 0 and "5.72" in out and "6.8.0-fake" in out and "1.0-fake" in out)

    # the doors
    ok_help, ok_syntax, ok_simple, out_all = True, True, True, ""
    for d in DOORS + ["test_check.sh"]:
        door = HERE / d
        env = {"PATH": f"{os.path.dirname(sys.executable)}:/usr/bin:/bin", "BT_NO_MIRROR_LOG": "1"}
        p = subprocess.run(["bash", str(door), "--help"], env=env, text=True, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, timeout=30)
        ok_help &= p.returncode == 0 and d in p.stdout
        ok_syntax &= subprocess.run(["bash", "-n", str(door)]).returncode == 0
        code = [ln for ln in door.read_text().splitlines()[1:] if ln.strip() and not ln.startswith("#")]
        ok_simple &= len(code) == 1 and code[0].startswith('STARTER="$0" exec python3 -u "$(dirname "$0")/')
        out_all += f"{d}: rc={p.returncode}\n{p.stdout[:300]}\n"
    t.check("T20 every door: --help shows its header · exit 0", ok_help, out_all)
    t.check("T21 every door: bash -n OK", ok_syntax)
    t.check("T22 every door: invoking line only (no bash logic) → exec python3 beside it", ok_simple)

    conf = (HERE / "known_fixes.conf").read_text()
    t.check("T23 known_fixes.conf: today's fix is line 1 (service_disabled | init=systemd | service.enable bluetooth)",
            [ln for ln in conf.splitlines() if ln.strip() and not ln.startswith("#")][0].split("|")[:3] ==
            ["service_disabled        ", " init=systemd ", " service.enable bluetooth   "])
    return t.done()


if __name__ == "__main__":
    sys.exit(main())
