# FIX_LOG — every Bluetooth fix on any PC

02_fix_bluetooth.sh adds a row for every try. Rows by hand: a fix found with Claude, before it became a script.

| Date | Environment | Symptom | Cause | Fix | Result | Item |
|---|---|---|---|---|---|---|
| 2026-11-28 | Linux Lite 7.2 (Ubuntu base) · apt · systemd · pulseaudio · XFCE · Intel AX201 (8087:0026) | headphones won't connect | bluetooth service disabled + not running (adapter · btusb/btintel · rfkill · bluez 5.72 · blueman all fine) | service.enable bluetooth (= sudo systemctl enable --now bluetooth) → now 02_fix_bluetooth.sh | found by hand, script built | PCMAKER-21 |
| 2026-11-28 13:58 | Linux Lite 7.2 · apt · systemd · pulseaudio · XFCE | service_disabled | disabled | service.enable bluetooth | fixed | PCMAKER-21 |
| 2026-11-28 13:58 | Linux Lite 7.2 · apt · systemd · pulseaudio · XFCE | adapter_off | off | adapter.power_on  | failed | PCMAKER-21 |
| 2026-11-28 14:10 | Linux Lite 7.2 · apt · systemd · pulseaudio · XFCE | adapter_off right after the service fix | `bluetoothctl power on` → org.bluez.Error.Busy: the adapter was still starting (same second as the service) — a script timing bug, not the PC | adapter.power_on now waits + tries again (5 × 1 s); after service.enable the fix waits for the adapter | script fixed (tests T25–T27) | PCMAKER-21 |
