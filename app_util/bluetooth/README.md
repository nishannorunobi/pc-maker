# app_util/bluetooth — everything Bluetooth, one script per action

Offline, no internet, no AI: **`bash <script>.sh`**. Sudo is asked inside the run when needed.
Plane: epic [2] PCMAKER-20 · story [2.1] PCMAKER-21 — http://localhost:8080/myportfolio/projects/7418beeb-187f-4337-92cd-79671c64d699/issues/

## I want to …

| I want to … | Run |
|---|---|
| see if Bluetooth is ready (looks only) | `bash app_util/bluetooth/check/status_bluetooth.sh` |
| **fix Bluetooth** (headphones won't connect, no icon …) | `bash app_util/bluetooth/check/fix_bluetooth.sh` |
| see what the service / driver said | `bash app_util/bluetooth/check/show_bluetooth_log.sh` |
| see versions (bluez · kernel · driver · packages) | `bash app_util/bluetooth/check/show_bluetooth_version.sh` |
| pair / connect a device | `bash app_util/bluetooth/open/open_bluetooth.sh` |
| connected but no sound | `bash app_util/bluetooth/open/open_sound_settings.sh` |

Coming (epic PCMAKER-20): menu + desktop launcher · install / uninstall · on / off / at boot · adapter ·
devices (pair · connect · forget · battery) · audio profiles · keyboard/mouse · files · phone internet · backup of pairings.

## Folders

```
app_util/bluetooth/
├── README.md · FIX_LOG.md           ← this file · every fix ever made, on any PC
├── lib/      bluetooth_common.sh    ← shared (sourced): detect environment · run · sudo · fix actions · mirror log
│             fake_pc.sh · fake_program.sh   ← the fake PC the tests run on
├── check/    status · fix · show_bluetooth_log · show_bluetooth_version (.sh)
│             checks.sh              ← the checks + known-fix lookup (sourced)
│             known_fixes.conf       ← symptom | when | action | item — the project's memory of fixes
└── open/     open_bluetooth · open_sound_settings (.sh) + windows.sh (sourced)
```

All bash — pc-maker is hardware / system work (owner rule): only bash + the system's own tools are
needed, so it runs on a fresh or broken PC where Python may be missing.

## How a fix is remembered

1. `fix_bluetooth.sh` runs the checks; each FAIL names a **symptom** (e.g. `service_disabled`).
2. The first line of `check/known_fixes.conf` for that symptom **and this PC** (`init=systemd`, `pkg=apt`,
   `audio=pulseaudio` …) is used: its **action** (`service.enable bluetooth`) becomes the right command
   here (systemctl / rc-service · apt-get / dnf / pacman).
3. Every try → a row in `FIX_LOG.md`. No known fix → it says so: bring the screen to Claude, and the new
   fix becomes one more line in `known_fixes.conf` — no code change.

## Works on

Detected at every run (unknown → ⚠ + default, never stops): package manager apt · dnf · pacman — init
systemd · openrc — audio PulseAudio · PipeWire. Window: Blueman · GNOME · KDE.

## Tests (fakes only — this PC is never changed)

`bash app_util/bluetooth/check/test_check.sh` · `bash app_util/bluetooth/open/test_open.sh` ·
`bash app_util/bluetooth/lib/test_bluetooth_common.sh`

Logs: inside the owner's workspace → `mountspace/logs/…` (the workspace mirror log); on any other PC →
`pc-maker/logs/…` (git-ignored).
