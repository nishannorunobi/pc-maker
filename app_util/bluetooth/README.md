# app_util/bluetooth — everything Bluetooth, one script per action

Offline, no internet, no AI: **`bash <script>.sh`**. Sudo is asked inside the run when needed.
Plane: epic [2] PCMAKER-20 · story [2.1] PCMAKER-21 — http://localhost:8080/myportfolio/projects/7418beeb-187f-4337-92cd-79671c64d699/issues/

## ▶️ Easiest: the menu

```
bash app_util/bluetooth/menu/01_bluetooth_menu.sh       every script below, numbered — type a number
bash app_util/bluetooth/menu/02_desktop_launcher_on.sh  a "Bluetooth" icon that opens the menu (double-click)
```

## ▶️ Start here — the usual order

```
1  bash app_util/bluetooth/check/01_status_bluetooth.sh     what is wrong?          (looks only)
2  bash app_util/bluetooth/check/02_fix_bluetooth.sh        fix it                  (asks sudo)
3  bash app_util/bluetooth/devices/01_pair_device.sh        pair new headphones     (once)
4  bash app_util/bluetooth/devices/02_connect_device.sh     connect them            (every day)
```

Everything works from the terminal — the windows in `open/` are only an extra.

Numbers = the order inside a folder (`01_`, `02_` … — a step added later between two gets `02_b_`).
Files without a number are never run by hand (shared code, tests).

## I want to …

| I want to … | Run |
|---|---|
| see if Bluetooth is ready (looks only) | `bash app_util/bluetooth/check/01_status_bluetooth.sh` |
| **fix Bluetooth** (headphones won't connect, no icon …) | `bash app_util/bluetooth/check/02_fix_bluetooth.sh` |
| see what the service / driver said | `bash app_util/bluetooth/check/03_show_bluetooth_log.sh` |
| see versions (bluez · kernel · driver · packages) | `bash app_util/bluetooth/check/04_show_bluetooth_version.sh` |
| pair a new device (headphones …) | `bash app_util/bluetooth/devices/01_pair_device.sh` |
| connect my saved device | `bash app_util/bluetooth/devices/02_connect_device.sh` |
| the Bluetooth window (optional) | `bash app_util/bluetooth/open/01_open_bluetooth.sh` |
| connected but no sound | `bash app_util/bluetooth/open/02_open_sound_settings.sh` |
| install Bluetooth (fresh PC) | `bash app_util/bluetooth/setup/01_install_bluetooth.sh` |
| reinstall (broken after an update) | `bash app_util/bluetooth/setup/02_reinstall_bluetooth.sh` |
| remove Bluetooth, keep pairings | `bash app_util/bluetooth/setup/03_uninstall_bluetooth.sh` |
| remove everything incl. pairings | `bash app_util/bluetooth/setup/04_uninstall_bluetooth_purge.sh` |
| switch Bluetooth on | `bash app_util/bluetooth/power/01_turn_on_bluetooth.sh` |
| switch it off (battery) | `bash app_util/bluetooth/power/02_turn_off_bluetooth.sh` |
| restart it (first thing to try) | `bash app_util/bluetooth/power/03_restart_bluetooth.sh` |
| start / not start at boot | `bash app_util/bluetooth/power/04_start_at_boot_on.sh · 05_start_at_boot_off.sh` |
| block / unblock the radio | `bash app_util/bluetooth/power/06_block_radio.sh · 07_unblock_radio.sh` |
| adapter powers on by itself | `bash app_util/bluetooth/power/08_auto_power_on_at_start.sh` |
| see the adapter (name · address · driver) | `bash app_util/bluetooth/adapter/01_adapter_info.sh` |
| change the name others see | `bash app_util/bluetooth/adapter/02_rename_adapter.sh` |
| let others find / not find this PC | `bash app_util/bluetooth/adapter/03_discoverable_on.sh · 04_discoverable_off.sh` |
| allow / stop new pairings | `bash app_util/bluetooth/adapter/05_pairable_on.sh · 06_pairable_off.sh` |
| adapter stuck → reload the driver | `bash app_util/bluetooth/adapter/07_reload_driver.sh` |
| adapter stuck → reset it | `bash app_util/bluetooth/adapter/08_reset_adapter.sh` |
| several adapters → use one | `bash app_util/bluetooth/adapter/09_use_adapter.sh` |
| look for devices nearby | `bash app_util/bluetooth/devices/03_scan_devices.sh` |
| my devices (connected · battery …) | `bash app_util/bluetooth/devices/04_list_devices.sh` |
| disconnect a device | `bash app_util/bluetooth/devices/05_disconnect_device.sh` |
| forget (unpair) a device | `bash app_util/bluetooth/devices/06_forget_device.sh` |
| trust / untrust | `bash app_util/bluetooth/devices/07_trust_device.sh · 08_untrust_device.sh` |
| block / unblock a device | `bash app_util/bluetooth/devices/09_block_device.sh · 10_unblock_device.sh` |
| battery level | `bash app_util/bluetooth/devices/11_show_battery.sh` |
| connect by itself at login (on / off) | `bash app_util/bluetooth/devices/12_auto_connect_at_login_on.sh · 13_auto_connect_at_login_off.sh` |
| sound to the headphones | `bash app_util/bluetooth/audio/01_headphone_as_output.sh` |
| best music quality (A2DP) | `bash app_util/bluetooth/audio/02_headphone_hifi.sh` |
| use the headset microphone (calls) | `bash app_util/bluetooth/audio/03_headphone_with_mic.sh` |
| which codec / profile now | `bash app_util/bluetooth/audio/04_show_codec.sh` |
| play a test sound | `bash app_util/bluetooth/audio/05_test_sound.sh` |
| headphone buttons = PC volume (on / off) | `bash app_util/bluetooth/audio/06_volume_sync_on.sh · 07_volume_sync_off.sh` |
| pair a keyboard / mouse | `bash app_util/bluetooth/input/01_pair_keyboard_mouse.sh` |
| connect my keyboard / mouse | `bash app_util/bluetooth/input/02_connect_keyboard_mouse.sh` |
| forget a keyboard / mouse | `bash app_util/bluetooth/input/03_forget_keyboard_mouse.sh` |
| send a file to my phone | `bash app_util/bluetooth/files/01_send_file_to_phone.sh` |
| receive files from my phone (on / off) | `bash app_util/bluetooth/files/02_receive_files_on.sh · 03_receive_files_off.sh` |
| open the received files | `bash app_util/bluetooth/files/04_open_received_folder.sh` |
| use my phone's internet (on / off) | `bash app_util/bluetooth/network/01_phone_internet_on.sh · 02_phone_internet_off.sh` |
| keep a copy of every pairing | `bash app_util/bluetooth/backup/01_backup_pairings.sh` |
| bring the pairings back | `bash app_util/bluetooth/backup/02_restore_pairings.sh` |

Every Bluetooth feature has its script (epic PCMAKER-20). Something missing? It becomes one more numbered script —
the menu shows it by itself.

## Folders

```
app_util/bluetooth/
├── README.md · FIX_LOG.md           ← this file · every fix ever made, on any PC
├── test_all.sh · test_environments.sh  ← every test in one run · the 12-environment test
├── lib/      bluetooth_common.sh    ← shared (sourced): detect environment · run · sudo · fix actions · mirror log
│             devices_common.sh      ← shared (sourced): ready · info · pick · confirm · save · connect · pair flow
│             fake_pc.sh · fake_program.sh   ← the fake PC the tests run on
├── check/    status · fix · 03_show_bluetooth_log · 04_show_bluetooth_version (.sh)
│             checks.sh              ← the checks + known-fix lookup (sourced)
│             known_fixes.conf       ← symptom | when | action | item — the project's memory of fixes
├── devices/  01_pair · 02_connect · 03_scan · 04_list · 05_disconnect · 06_forget · 07/08 trust · 09/10 block ·
│             11_show_battery · 12/13 auto_connect_at_login on/off
│             devices.conf           ← your devices (name | MAC | kind) — written by 01, git-ignored
├── menu/     01_bluetooth_menu · 02/03 desktop launcher on/off
├── setup/    01_install · 02_reinstall · 03_uninstall (keeps pairings) · 04_uninstall_purge (asks yes)
├── power/    01_turn_on · 02_turn_off · 03_restart · 04/05 start_at_boot on/off · 06/07 radio block/unblock · 08_auto_power_on_at_start
├── adapter/  01_adapter_info · 02_rename · 03/04 discoverable · 05/06 pairable · 07_reload_driver · 08_reset_adapter · 09_use_adapter
├── audio/    01_headphone_as_output · 02_hifi · 03_with_mic · 04_show_codec · 05_test_sound · 06/07 volume_sync on/off
├── input/    01_pair_keyboard_mouse · 02_connect · 03_forget
├── files/    01_send_file_to_phone · 02/03 receive_files on/off · 04_open_received_folder
├── network/  01/02 phone_internet on/off (Bluetooth tethering, NetworkManager)
├── backup/   01_backup_pairings · 02_restore_pairings (→ pc-maker/backups/bluetooth/, git-ignored)
└── open/     01_open_bluetooth · 02_open_sound_settings (.sh) + windows.sh (sourced) — optional windows
```

All bash — pc-maker is hardware / system work (owner rule): only bash + the system's own tools are
needed, so it runs on a fresh or broken PC where Python may be missing.

## How a fix is remembered

1. `02_fix_bluetooth.sh` runs the checks; each FAIL names a **symptom** (e.g. `service_disabled`).
2. The first line of `check/known_fixes.conf` for that symptom **and this PC** (`init=systemd`, `pkg=apt`,
   `audio=pulseaudio` …) is used: its **action** (`service.enable bluetooth`) becomes the right command
   here (systemctl / rc-service · apt-get / dnf / pacman).
3. Every try → a row in `FIX_LOG.md`. No known fix → it says so: bring the screen to Claude, and the new
   fix becomes one more line in `known_fixes.conf` — no code change.

## Works on

Detected at every run (unknown → ⚠ + default, never stops): package manager apt · dnf · pacman — init
systemd · openrc — audio PulseAudio · PipeWire. Window: Blueman · GNOME · KDE.

## Tests (fakes only — this PC is never changed)

```
bash app_util/bluetooth/test_all.sh            every folder's test + the 12-environment test → one PASS / FAIL
bash app_util/bluetooth/<folder>/test_*.sh     one folder
bash app_util/bluetooth/test_environments.sh   02_fix_bluetooth on apt · dnf · pacman × systemd · openrc × PulseAudio · PipeWire
```

Logs: inside the owner's workspace → `mountspace/logs/…` (the workspace mirror log); on any other PC →
`pc-maker/logs/…` (git-ignored).
