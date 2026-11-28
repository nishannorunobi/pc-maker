#!/usr/bin/env python3
"""test_bluetooth_common.py — auto tests of app_util/bluetooth/lib/ (story PCMAKER-21, test item PCMAKER-24).

Environment detection and the fix actions per environment, on FAKE PCs (lib/fake_pc.py): PATH = the fakes
only, files under a temp BT_ROOT — this PC is never looked at or changed.
"""
import json
import os
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import bluetooth_common as bt                                     # noqa: E402
import fake_pc                                                    # noqa: E402

DETECT = "import bluetooth_common as bt, json; print(json.dumps(bt.environment()))"
ENVS = [dict(pkg=p, init=i, audio=a, os="x", desktop="x") for p in ("apt", "dnf", "pacman")
        for i in ("systemd", "openrc") for a in ("pulseaudio", "pipewire")]


def detect(**pc_args):
    pc = fake_pc.FakePC(**pc_args)
    try:
        rc, out = pc.run_code(DETECT)
        lines = out.strip().splitlines()
        return json.loads(lines[-1]) if rc == 0 else {}, out
    finally:
        pc.cleanup()


def main():
    bt.start()
    t = fake_pc.Results("test_bluetooth_common — app_util/bluetooth/lib/ on fake PCs")
    for n, (args, want) in enumerate([
            ({}, dict(pkg="apt", init="systemd", audio="pulseaudio", os="Fake Linux 1.0")),
            (dict(pkg="dnf"), dict(pkg="dnf")), (dict(pkg="pacman"), dict(pkg="pacman")),
            (dict(init="openrc"), dict(init="openrc")), (dict(audio="pipewire"), dict(audio="pipewire"))], 1):
        env, out = detect(**args)
        t.check(f"L{n} detect {args or 'apt · systemd · pulseaudio'} → {want}",
                all(env.get(k) == v for k, v in want.items()), out)

    pc = fake_pc.FakePC(audio="none")
    try:
        (pc.bin / "apt-get").unlink()
        (pc.root / "run/systemd/system").rmdir()
        rc, out = pc.run_code(DETECT)
        env = json.loads(out.strip().splitlines()[-1]) if rc == 0 else {}
        t.check("L6 nothing found → defaults apt · systemd · pulseaudio + one ⚠ per fact, never stops",
                env.get("pkg") == "apt" and env.get("init") == "systemd" and env.get("audio") == "pulseaudio"
                and out.count("⚠") == 3, out)
    finally:
        pc.cleanup()

    e = dict(ENVS[0])
    t.check("L7 service.enable: systemd → systemctl enable --now · openrc → rc-update add + rc-service start",
            bt.action_commands(e, "service.enable", "bluetooth") == [(["systemctl", "enable", "--now", "bluetooth"], True)]
            and [c for c, _ in bt.action_commands(dict(e, init="openrc"), "service.enable", "bluetooth")] ==
            [["rc-update", "add", "bluetooth", "default"], ["rc-service", "bluetooth", "start"]])
    t.check("L8 package.install per package manager: apt-get · dnf · pacman -S",
            bt.action_commands(e, "package.install", "bluez")[0][0] == ["apt-get", "install", "-y", "bluez"]
            and bt.action_commands(dict(e, pkg="dnf"), "package.install", "bluez")[0][0] == ["dnf", "install", "-y", "bluez"]
            and bt.action_commands(dict(e, pkg="pacman"), "package.install", "bluez")[0][0][:2] == ["pacman", "-S"])
    t.check("L9 'audio' package name follows the audio stack (pulse → pulseaudio-module-bluetooth · pipewire → libspa-0.2-bluetooth)",
            bt.package(e, "audio") == "pulseaudio-module-bluetooth"
            and bt.package(dict(e, audio="pipewire"), "audio") == "libspa-0.2-bluetooth")
    try:
        bt.action_commands(e, "reboot.now", "")
        bad = False
    except ValueError:
        bad = True
    t.check("L10 an unknown action → ValueError (a typo in known_fixes.conf never runs something else)", bad)

    conf = (HERE.parent / "check/known_fixes.conf").read_text().splitlines()
    actions = [ln.split("|")[2].strip().partition(" ") for ln in conf if ln.strip() and not ln.startswith("#")]
    errors = []
    for a, _, arg in actions:
        for env in ENVS:
            try:
                bt.action_commands(env, a, arg)
            except ValueError as ex:
                errors.append(f"{a} on {env}: {ex}")
    t.check(f"L11 every known_fixes.conf action ({len(actions)}) works on all {len(ENVS)} environments",
            not errors and actions, "\n".join(errors))

    ok_help = ok_simple = True
    door = HERE / "test_bluetooth_common.sh"
    p = subprocess.run(["bash", str(door), "--help"], text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                       env={"PATH": f"{os.path.dirname(sys.executable)}:/usr/bin:/bin", "BT_NO_MIRROR_LOG": "1"},
                       timeout=30)
    code = [ln for ln in door.read_text().splitlines()[1:] if ln.strip() and not ln.startswith("#")]
    t.check("L12 door: --help shows its header · invoking line only", p.returncode == 0
            and "test_bluetooth_common.sh" in p.stdout and len(code) == 1, p.stdout)
    return t.done()


if __name__ == "__main__":
    sys.exit(main())
