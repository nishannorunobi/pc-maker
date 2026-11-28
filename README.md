# pc-maker

Scripts and templates to set up a fresh Linux (Debian/Ubuntu) machine from scratch — and to fix it later,
offline, by `bash <script>.sh` only (every fix Claude finds is saved here as a script).

Plane: project **PCMAKER** (workspace myportfolio) — http://localhost:8080/myportfolio/projects/7418beeb-187f-4337-92cd-79671c64d699/issues/

---

## Structure

```
pc-maker/
├── home/
│   └── user/
│       └── .bashrc                          ← shell aliases template
├── ossetup/
│   └── debian2debian/                       ← OS setup scripts for Debian/Ubuntu
│       ├── os_lookup.sh                     ← find or download an OS ISO
│       ├── boot_usbdrive.sh                 ← write ISO to USB (bootable)
│       ├── format_usbdrive.sh               ← format USB drive
│       ├── check_usbdrive.sh                ← verify USB drive detected
│       └── utility/                         ← individual app installers
│           ├── install_required_utility.sh  ← run all installers at once
│           ├── git_install.sh
│           ├── vim_install.sh
│           ├── xclip_for_copy.sh
│           ├── guake_for_terminal.sh
│           ├── chrome_install.sh
│           └── vscode_install.sh
├── dockerspace/                             ← EVERYTHING Docker (see dockerspace/README.md)
│   ├── docker_install.sh                    ← install Docker (Debian / Ubuntu-based, safe to repeat)
│   ├── docker_status.sh                     ← is Docker ready? (looks only)
│   ├── docker.conf                          ← default repo for an unknown OS
│   ├── lib/                                 ← docker_common.sh · run_tool.sh (shared functions)
│   ├── jdk/                                 ← jdk21/ · jdk25/ — java.sh · javac.sh (throwaway container)
│   ├── maven/                               ← maven3.8/ · maven3.9/ — mvn.sh
│   └── tests/                               ← auto tests (fakes only)
├── app_util/                                ← apps + fixes, one folder per thing
│   ├── bluetooth/                           ← EVERYTHING Bluetooth (see app_util/bluetooth/README.md)
│   │   ├── check/                           ← status · fix · log · version + known_fixes.conf
│   │   ├── devices/                         ← pair · connect (no window needed)
│   │   ├── open/                            ← Bluetooth window · sound settings (optional)
│   │   ├── lib/                             ← shared (bash): detect environment · fix actions · fake PC for tests
│   │   └── FIX_LOG.md                       ← every fix ever made
│   ├── browsers/                            ← chrome/ · firefox/ — download · start · stop · clean
│   └── brightness/brightness_up_20.sh
├── pchealth/                                ← system monitoring scripts
│   ├── disk_health.sh                       ← disk usage and storage report
│   └── system_info.sh                       ← full system overview
├── .gitignore
└── README.md
```

---

## Home Templates

Copy `.bashrc` to your home directory:

```bash
cp home/user/.bashrc ~/.bashrc
source ~/.bashrc
```

### Aliases

| Alias  | Command                        | Description              |
|--------|--------------------------------|--------------------------|
| `hs`   | `history`                      | Short history command    |
| `copy` | `xclip -selection clipboard`   | Pipe output to clipboard |

---

## OS Setup

### 1. ISO Lookup

Searches the current directory for the configured ISO. Downloads it automatically if not found.

```bash
bash ossetup/debian2debian/os_lookup.sh
```

Saves the ISO path to `/tmp/os_lookup_result.env` for use by other scripts.
Edit `ISO_NAME` and `ISO_URL` at the top of the script to target a different OS.

**Current config:** Linux Lite 7.8 64-bit

---

### 2. USB Boot Maker

Writes an OS ISO to a USB drive and makes it bootable. Uses `os_lookup.sh` automatically to find or download the ISO.

> **Warning** — all data on the USB will be erased.

```bash
sudo bash ossetup/debian2debian/boot_usbdrive.sh              # auto ISO lookup
sudo bash ossetup/debian2debian/boot_usbdrive.sh myfile.iso   # use specific ISO
```

Steps:
1. Finds or downloads the ISO via `os_lookup.sh`
2. Lists all drives — you pick the USB device
3. Requires typing `YES` to confirm
4. Unmounts any partitions on the USB
5. Writes with `dd bs=4M` and shows live progress
6. Syncs and confirms when done

---

### 3. USB Drive Formatter

Formats a USB drive with a chosen filesystem.

> **Warning** — all data on the USB will be erased.

```bash
sudo bash ossetup/debian2debian/format_usbdrive.sh
```

| # | Filesystem | Best for |
|---|------------|----------|
| 1 | **FAT32** ✅ preferred | General use — works on Windows, Mac, Linux. Files up to 4 GB. |
| 2 | exFAT | Files larger than 4 GB — works on Windows, Mac and Linux |
| 3 | ext4 | Linux-only data drives |
| 4 | NTFS | Windows-native, read/write on Linux too |

**Last used:** FAT32 (choice 1) — SanDisk 233.1G `/dev/sda`

---

## Docker

Everything Docker is in [dockerspace/](dockerspace/README.md):

```bash
bash dockerspace/docker_install.sh     # install (asks for sudo itself, safe to repeat)
bash dockerspace/docker_status.sh      # check: installed · running · docker group · tools
bash dockerspace/jdk/jdk25/java.sh Hello.java   # a tool, nothing installed (throwaway container)
```

`install_required_utility.sh` runs `dockerspace/docker_install.sh` as its last step.

---

## Utility Installers

### Install all at once

```bash
sudo bash ossetup/debian2debian/utility/install_required_utility.sh
```

Runs all installers in order, prints a pass/fail summary at the end.

### Individual installers

| Script | Installs |
|--------|----------|
| `git_install.sh` | Git version control |
| `vim_install.sh` | Vim text editor |
| `xclip_for_copy.sh` | xclip — pipe command output to clipboard |
| `guake_for_terminal.sh` | Guake drop-down terminal + autostart on login |
| `chrome_install.sh` | Google Chrome browser |
| `vscode_install.sh` | Visual Studio Code |

Each script is standalone — run any one individually:

```bash
sudo bash ossetup/debian2debian/utility/<script_name>.sh
```

---

## PC Health

### Disk Health

Storage usage report: space used/free per filesystem, top directories, largest files, inode usage, low-space warnings.

```bash
bash pchealth/disk_health.sh
```

| Section | What it shows |
|---------|--------------|
| Filesystem Overview | All mounts — size, used, free, % (color-coded) |
| Top Directories | Top 15 heaviest directories on the system |
| Home Breakdown | Space usage inside `~` |
| Largest Files | Top 10 biggest individual files |
| Inode Usage | Inode consumption per filesystem |
| Warnings | Red ≥ 90% full, yellow ≥ 75% full |

### System Info

Full system snapshot: OS, CPU, RAM, storage, network, GPU, processes, packages, temperatures.

```bash
bash pchealth/system_info.sh
```

| Section | What it shows |
|---------|--------------|
| OS & Kernel | Hostname, distro, kernel, uptime, last boot |
| CPU | Model, cores, threads, clock speed, load, usage % |
| Memory | RAM and swap — total, used, free, available |
| Storage | All filesystems — size, used, free, % |
| Network | Interfaces with IPs, gateway, DNS |
| GPU | Detected GPU via `lspci` |
| Processes | Total/running/sleeping, top 5 by CPU and memory |
| Packages | Count of dpkg / snap / flatpak installed |
| Temperatures | CPU/GPU temps via `sensors` |
| Logged-in Users | Currently active sessions |

---

## Apps — Browsers — Firefox (portable)

Location: `app_util/browsers/firefox/`. A self-contained, portable Firefox you run
**from this folder** — no system install. Downloads the official Mozilla Linux build
into `downloads/` (gitignored), runs it with its own profile so it never touches
your system Firefox.

```bash
cd app_util/browsers/firefox
bash download_firefox.sh     # fetch latest Firefox (linux64) → downloads/firefox/
bash start.sh                # run it (auto-downloads if missing); own profile, --no-remote
bash stop.sh                 # stop only this portable Firefox (matched by its unique path)
bash clean.sh                # stop + wipe downloads/ so you can download fresh
```

| Script | Does |
|--------|------|
| `download_firefox.sh` | Downloads + extracts latest Firefox into `downloads/firefox/` (`FORCE=1` re-downloads) |
| `start.sh` | Launches it with a local `downloads/profile`; auto-downloads if not present |
| `stop.sh` | `pkill` by the binary's absolute path — your system Firefox is untouched |
| `clean.sh` | Stops it and removes `downloads/` (regenerable) |

`app_util/browsers/firefox/downloads/` is gitignored (`firefox/.gitignore`).

---

## Notes

- `*.iso` files are excluded from git (see `.gitignore`)
- All scripts use `set -euo pipefail` — they stop immediately on any error
- Scripts that need root will tell you: `sudo bash <script>.sh`
