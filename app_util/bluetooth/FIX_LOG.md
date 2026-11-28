# FIX_LOG — every Bluetooth fix on any PC

02_fix_bluetooth.sh adds a row for every try. Rows by hand: a fix found with Claude, before it became a script.

| Date | Environment | Symptom | Cause | Fix | Result | Item |
|---|---|---|---|---|---|---|
| 2026-11-28 | Linux Lite 7.2 (Ubuntu base) · apt · systemd · pulseaudio · XFCE · Intel AX201 (8087:0026) | headphones won't connect | bluetooth service disabled + not running (adapter · btusb/btintel · rfkill · bluez 5.72 · blueman all fine) | service.enable bluetooth (= sudo systemctl enable --now bluetooth) → now 02_fix_bluetooth.sh | found by hand, script built | PCMAKER-21 |
