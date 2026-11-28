#!/usr/bin/env python3
"""check.py — Bluetooth health on this PC: look · fix · log · version (story PCMAKER-21, epic PCMAKER-20).

The doors beside it say which part:   status · fix · log · version
  status   every check → PASS / FAIL / SKIP + what to run           (looks only)
  fix      the checks → each FAIL → its line in known_fixes.conf → the action → check again → FIX_LOG.md
  log      the bluetooth service's + the kernel's last messages     (looks only)
  version  bluez · kernel · driver · packages                       (looks only)
Exit 0 = Bluetooth ready (status/fix) · 1 = something still FAILs.
"""
import datetime
import os
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / "lib"))
import bluetooth_common as bt                                     # noqa: E402

HERE = pathlib.Path(__file__).resolve().parent
FIXES = pathlib.Path(os.environ.get("BT_KNOWN_FIXES", HERE / "known_fixes.conf"))
FIX_LOG = pathlib.Path(os.environ.get("BT_FIX_LOG", bt.BT_DIR / "FIX_LOG.md"))
FIX_DOOR = "bash app_util/bluetooth/check/fix_bluetooth.sh"


# ── the checks: each → (name, ok True/False/None, text, symptom when FAIL) ─────────────────────────────────
def check_all(env):
    rows = []
    adapters = sorted(p.name for p in (bt.ROOT / "sys/class/bluetooth").glob("hci*"))
    rows.append(("adapter", bool(adapters), ", ".join(adapters) or "no Bluetooth adapter found", "no_adapter"))

    mods = [m for m in ("bluetooth", "btusb") if (bt.ROOT / "sys/module" / m).is_dir()]
    rows.append(("driver", len(mods) == 2, " · ".join(mods) + " loaded" if mods else "not loaded",
                 "driver_missing"))

    soft = hard = None
    for d in (bt.ROOT / "sys/class/rfkill").glob("rfkill*"):
        if (d / "type").is_file() and (d / "type").read_text().strip() == "bluetooth":
            soft = (d / "soft").read_text().strip() == "1"
            hard = (d / "hard").read_text().strip() == "1"
    if hard:
        rows.append(("radio", False, "blocked by a switch / Fn key / BIOS", "rfkill_hard"))
    elif soft:
        rows.append(("radio", False, "blocked (soft)", "rfkill_soft"))
    else:
        rows.append(("radio", None if soft is None else True, "not blocked" if soft is not None else
                     "no rfkill entry", "rfkill_soft"))

    pkg = bt.package(env, "bluez")
    ok = bt.package_installed(env, pkg)
    rows.append(("package", ok, f"{pkg} {'installed' if ok else 'not installed'}", "package_missing"))

    enabled = active = False
    if env["init"] == "systemd":
        enabled = bt.run(["systemctl", "is-enabled", "bluetooth"])[1] == "enabled"
        active = bt.run(["systemctl", "is-active", "bluetooth"])[1] == "active"
    else:
        rc, out = bt.run(["rc-update", "show", "default"])
        enabled = "bluetooth" in out
        active = bt.run(["rc-service", "bluetooth", "status"])[0] == 0
    rows.append(("start at boot", enabled, "enabled" if enabled else "disabled", "service_disabled"))
    rows.append(("service", active, "running" if active else "not running", "service_inactive"))

    if active:
        rc, out = bt.run(["bluetoothctl", "show"])
        powered = "Powered: yes" in out
        rows.append(("adapter power", powered, "on" if powered else ("off" if rc == 0 else out),
                     "adapter_off"))
    else:
        rows.append(("adapter power", None, "needs the service running first", "adapter_off"))

    audio_pkg = bt.package(env, "audio")
    if not bt.package_installed(env, audio_pkg):
        rows.append(("audio", False, f"{audio_pkg} not installed", "audio_package_missing"))
    elif env["audio"] == "pulseaudio":
        loaded = "module-bluetooth-discover" in bt.run(["pactl", "list", "modules", "short"])[1]
        rows.append(("audio", loaded, "PulseAudio bluetooth module " + ("loaded" if loaded else "not loaded"),
                     "audio_module_not_loaded"))
    else:
        rows.append(("audio", True, f"PipeWire bluetooth ({audio_pkg}) installed", "audio_package_missing"))
    return rows


def show(env, rows):
    bt.title("Bluetooth on this PC")
    print(f"  {bt.DIM}{bt.env_line(env)}{bt.OFF}")
    for name, ok, text, _ in rows:
        bt.row(name, ok, text)
    failed = [r for r in rows if r[1] is False]
    print()
    if failed:
        bt.say("fail", f"✗ FAIL — {len(failed)} problem(s) · run: {FIX_DOOR}")
    else:
        bt.say("ok", "✓ PASS — Bluetooth is ready · pair: bash app_util/bluetooth/open/open_bluetooth.sh")
    return not failed


# ── known_fixes.conf: symptom | when | action arg | item ──────────────────────────────────────────────────
def load_fixes():
    fixes = []
    if not FIXES.is_file():
        bt.say("warn", f"⚠ {FIXES} missing — no known fixes")
        return fixes
    for n, line in enumerate(FIXES.read_text().splitlines(), 1):
        line = line.split("#", 1)[0].strip() if not line.lstrip().startswith("#") else ""
        if not line:
            continue
        parts = [p.strip() for p in line.split("|")]
        if len(parts) < 3:
            bt.say("warn", f"⚠ known_fixes.conf:{n} needs  symptom | when | action  — skipped")
            continue
        action, _, arg = parts[2].partition(" ")
        fixes.append({"symptom": parts[0], "when": parts[1], "action": action, "arg": arg.strip(),
                      "item": parts[3] if len(parts) > 3 else "—"})
    return fixes


def matches(when, env):
    """'any' · 'init=systemd' · 'pkg=apt,audio=pulseaudio' (every part must match)."""
    if when in ("any", "*", ""):
        return True
    return all(env.get(k.strip()) == v.strip() for k, _, v in (p.partition("=") for p in when.split(",")))


def find_fix(fixes, symptom, env):
    return next((f for f in fixes if f["symptom"] == symptom and matches(f["when"], env)), None)


def log_fix(env, symptom, text, fix, result):
    new = not FIX_LOG.is_file()
    with open(FIX_LOG, "a", encoding="utf-8") as fh:
        if new:
            fh.write("# FIX_LOG — every Bluetooth fix on any PC\n\n"
                     "| Date | Environment | Symptom | Cause | Fix | Result | Item |\n|---|---|---|---|---|---|---|\n")
        when = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
        what = f"{fix['action']} {fix['arg']}".strip() if fix else "no known fix"
        item = fix["item"] if fix else "—"
        fh.write(f"| {when} | {bt.env_line(env)} | {symptom} | {text} | {what} | {result} | {item} |\n")


def fix(env):
    fixes = load_fixes()
    rows = check_all(env)
    if show(env, rows):
        bt.say("ok", "nothing to do")
        return True
    tried = set()
    while True:
        todo = [r for r in rows if r[1] is False and r[3] not in tried]
        if not todo:
            break
        name, _, text, symptom = todo[0]
        tried.add(symptom)
        f = find_fix(fixes, symptom, env)
        bt.title(f"Fix: {name} — {text}")
        if not f:
            bt.say("fail", f"no known fix for '{symptom}' on {bt.env_line(env)}")
            bt.say("info", "bring this screen + the log to Claude → the fix becomes a known_fixes.conf line")
            log_fix(env, symptom, text, None, "open")
            continue
        bt.say("info", f"known fix: {f['action']} {f['arg']}   ({f['item']})")
        done = bt.do_action(env, f["action"], f["arg"])
        rows = check_all(env)
        still = any(r[3] == symptom and r[1] is False for r in rows)
        result = "advice shown" if f["action"] == "advice" else ("fixed" if not still else
                                                                 "ran, still FAIL" if done else "failed")
        bt.say("ok" if result == "fixed" else "fail", result)
        log_fix(env, symptom, text, f, result)
    return show(env, rows)


def show_log(env):
    bt.title("bluetooth service — last 40 lines (this boot)")
    if env["init"] == "systemd":
        rc, out = bt.run(["journalctl", "-b", "-u", "bluetooth", "-n", "40", "--no-pager"])
    else:
        rc, out = 1, "openrc: see /var/log/messages"
    print(out)
    bt.title("kernel — Bluetooth lines (this boot)")
    rc2, out2 = bt.run(["journalctl", "-k", "-b", "--no-pager"])
    if rc2 != 0:
        rc2, out2 = bt.run(["dmesg"])
    lines = [ln for ln in out2.splitlines() if "bluetooth" in ln.lower() or "btusb" in ln.lower()
             or "btintel" in ln.lower()] if rc2 == 0 else [out2]
    print("\n".join(lines[-30:]) or "(no Bluetooth lines)")
    if rc != 0 or rc2 != 0:
        bt.say("warn", "⚠ some logs need more rights — you are not in the 'adm' / 'systemd-journal' group")


def show_version(env):
    bt.title("Bluetooth versions on this PC")
    adapters = sorted((bt.ROOT / "sys/class/bluetooth").glob("hci*"))
    driver = ""
    if adapters and (adapters[0] / "device/driver").exists():
        driver = os.path.basename(os.path.realpath(adapters[0] / "device/driver"))
    items = [("environment", bt.env_line(env)),
             ("bluetoothctl", bt.run(["bluetoothctl", "--version"])[1]),
             ("kernel", bt.run(["uname", "-r"])[1]),
             ("adapter", ", ".join(a.name for a in adapters) or "none"),
             ("driver", driver or "unknown")]
    for name in ("bluez", "blueman", "audio"):
        pkg = bt.package(env, name)
        if env["pkg"] == "apt":
            rc, out = bt.run(["dpkg-query", "-W", "-f=${Version}", pkg])
        elif env["pkg"] == "dnf":
            rc, out = bt.run(["rpm", "-q", pkg])
        else:
            rc, out = bt.run(["pacman", "-Q", pkg])
        items.append((pkg, out if rc == 0 and out else "not installed"))
    for name, value in items:
        print(f"  {bt.BOLD}{name:<28}{bt.OFF} {value}")


def main():
    bt.start()
    part = sys.argv[1] if len(sys.argv) > 1 else "status"
    env = bt.environment()
    if part == "status":
        return 0 if show(env, check_all(env)) else 1
    if part == "fix":
        return 0 if fix(env) else 1
    if part == "log":
        show_log(env)
        return 0
    if part == "version":
        show_version(env)
        return 0
    bt.say("fail", f"unknown part '{part}' — the doors use: status · fix · log · version")
    return 2


if __name__ == "__main__":
    sys.exit(main())
