#!/usr/bin/env python3
"""open.py — open the Bluetooth window or the sound settings (story PCMAKER-21, epic PCMAKER-20).

The doors beside it say which:   bluetooth · sound
The window is started detached (it lives on after the door ends); its own output goes to a FILE
(logs/…/<window>_window.log), never a pipe — a window left open must never hang the door.
Exit 0 = opened · 1 = no window program found (the screen says which script installs one).
"""
import os
import pathlib
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / "lib"))
import bluetooth_common as bt                                     # noqa: E402

# first program found on PATH wins — a new desktop = a new line here
WINDOWS = {
    "bluetooth": [["blueman-manager"], ["gnome-control-center", "bluetooth"], ["systemsettings", "kcm_bluetooth"]],
    "sound":     [["pavucontrol"], ["gnome-control-center", "sound"], ["systemsettings", "kcm_pulseaudio"]],
}
INSTALL_HINT = "install it: bash app_util/bluetooth/setup/install_bluetooth.sh   (story 2.3 — not built yet)"


def window_log(name):
    logs = bt.LOGS / "app_util" / "bluetooth" / "open"
    logs.mkdir(parents=True, exist_ok=True)
    return logs / f"{name}_window.log"


def open_window(which, env):
    if which == "bluetooth" and env["init"] == "systemd":
        if bt.run(["systemctl", "is-active", "bluetooth"])[1] != "active":
            bt.say("warn", "⚠ the bluetooth service is not running — run first: "
                           "bash app_util/bluetooth/check/fix_bluetooth.sh")
    for cmd in WINDOWS[which]:
        if bt.have(cmd[0]):
            log = window_log(cmd[0])
            with open(log, "a", encoding="utf-8") as fh:
                subprocess.Popen(cmd, stdout=fh, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                                 start_new_session=True)
            bt.say("ok", f"✓ opened {' '.join(cmd)}   (its messages → {log})")
            if which == "bluetooth":
                bt.say("info", "pair: Search → pick the device → Pair → Trust → Connect · silent? "
                               "bash app_util/bluetooth/open/open_sound_settings.sh")
            else:
                bt.say("info", "Output Devices → the headphones · Configuration → High Fidelity (A2DP)")
            return True
    names = " · ".join(c[0] for c in WINDOWS[which])
    bt.say("fail", f"✗ none of these found: {names} — {INSTALL_HINT}")
    return False


def main():
    bt.start()
    which = sys.argv[1] if len(sys.argv) > 1 else "bluetooth"
    if which not in WINDOWS:
        bt.say("fail", f"unknown window '{which}' — the doors use: bluetooth · sound")
        return 2
    return 0 if open_window(which, bt.environment()) else 1


if __name__ == "__main__":
    sys.exit(main())
