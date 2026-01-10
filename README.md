# Custom-Debian-dwm-Builder

Automated build script for creating a Debian Trixie-based penetration testing live ISO with DWM window manager and Kali Linux tools.

## Overview

This script generates a bootable ISO containing a minimal Debian Trixie system with:
- DWM 6.6 window manager (built from source)
- Kali Linux repositories (priority 990)
- 60+ penetration testing tools from Kali
- Minimal X11 environment with LightDM autologin
- Optimized for security testing and CTF challenges

## System Requirements

- Debian-based host system (Debian 12+, Ubuntu 22.04+, Kali Linux)
- 50 GB free disk space
- 4 GB RAM minimum
- Stable internet connection
- sudo privileges

## Dependencies

The script automatically installs required packages:
- live-build
- debootstrap
- git
- build-essential
- wget, curl, gpg

## Usage
```bash
chmod +x final-builder.sh
./final-builder.sh
```

The build process takes 2-4 hours depending on hardware and network speed.

## Build Output

Successful builds produce:
- ISO file: `~/debian-dwm-attack/*.iso` (approximately 2.1 GB)
- Build log: `~/debian-dwm-attack/build.log`
- ISO volume label: `DWM-Attack`

## Default Credentials

- Username: `attack`
- Password: `attack`
- Root access: via sudo (no password required)

## Included Tools

### Exploitation
metasploit-framework, beef-xss, exploitdb, mimikatz, impacket-scripts

### Reconnaissance
nmap, netcat, dnsutils, whois, enum4linux, nikto, wpscan

### Web Testing
burpsuite, sqlmap, dirb, gobuster, wfuzz, legion

### Password Attacks
john, hashcat, hydra, medusa, wordlists, seclists

### Wireless
aircrack-ng, wifite, kismet, reaver

### Network Analysis
wireshark, tcpdump, ettercap, responder, bettercap

### Reverse Engineering
radare2, binwalk, foremost

### Utilities
python3, ruby, perl, proxychains4, tor, tmux, cherrytree

## DWM Keyboard Shortcuts

- `Super+Shift+Enter`: Open terminal
- `Super+P`: Application launcher (dmenu)
- `Super+J/K`: Focus next/previous window
- `Super+Shift+Q`: Close window
- `Super+Shift+E`: Exit DWM
- `Super+1-9`: Switch workspaces

## Testing the ISO

### QEMU/KVM
```bash
qemu-system-x86_64 -cdrom ~/debian-dwm-attack/*.iso -m 2048 -enable-kvm
```

### VirtualBox

1. Create new VM (Type: Linux, Version: Debian 64-bit)
2. Allocate 2048 MB RAM minimum
3. Attach ISO to optical drive
4. Boot

### Physical USB
```bash
sudo dd if=~/debian-dwm-attack/*.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

Replace `/dev/sdX` with your USB device (verify with `lsblk`).

## Architecture Details

- Base: Debian Trixie (testing)
- Kernel: Linux 6.x (amd64)
- Init: systemd
- Display Manager: LightDM
- Window Manager: DWM 6.6 (custom built)
- Filesystem: SquashFS (XZ compression)
- Boot: ISO-hybrid (BIOS/UEFI compatible)

## Build Configuration

The script configures:

1. Debian Trixie base with non-free firmware
2. Kali Linux rolling repository integration
3. Minimal X11 server (no desktop environment)
4. Custom DWM build with embedded configuration
5. LightDM autologin for live system
6. NetworkManager for network connectivity
7. Disabled recommends/suggests (reduced size)

## Troubleshooting

### Build Fails

Check `~/debian-dwm-attack/build.log` for errors:
```bash
grep -i 'error\|failed' ~/debian-dwm-attack/build.log
```

### Common Issues

- Insufficient disk space: Requires 50+ GB free
- Network timeout: Retry or change mirror
- Package conflicts: Update host system first

### Clean Rebuild
```bash
cd ~/debian-dwm-attack
sudo lb clean --purge
cd ..
rm -rf ~/debian-dwm-attack
./final-builder.sh
```

## License

GPL v3.0

## Notes

- This ISO is intended for authorized security testing and educational purposes only
- Tools are pulled directly from Kali repositories
- The system runs entirely in RAM when booted as live media
- Persistence is not configured by default
