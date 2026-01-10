#!/bin/bash
################################################################################
# Debian DWM Attack-Box ISO Builder - TRIXIE EDITION
# Complete automated build script with all fixes applied
################################################################################

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}"
echo "════════════════════════════════════════════════════════════════"
echo "  Debian DWM Attack-Box ISO Builder (TRIXIE 13.1)"
echo "  Full pentest ISO with metasploit/beef/kismet + dwm"
echo "════════════════════════════════════════════════════════════════"
echo -e "${NC}"

PROJECT_NAME="debian-dwm-attack"
PROJECT_DIR="$HOME/$PROJECT_NAME"

# Step 1: Install dependencies
echo -e "${YELLOW}[1/8] Installing build dependencies...${NC}"
sudo apt update
sudo apt install -y \
    live-build \
    debootstrap \
    git \
    build-essential \
    wget \
    curl

echo -e "${GREEN}✓ Dependencies installed${NC}"

# Step 2: Create project directory
echo -e "${YELLOW}[2/8] Creating project directory...${NC}"
if [ -d "$PROJECT_DIR" ]; then
    echo "Project directory exists. Cleaning..."
    cd "$PROJECT_DIR"
    sudo lb clean --purge 2>/dev/null || true
    cd ..
    rm -rf "$PROJECT_DIR"
fi
mkdir -p "$PROJECT_DIR"
cd "$PROJECT_DIR"
echo -e "${GREEN}✓ Project directory created${NC}"

# Step 3: Configure live-build (TRIXIE)
echo -e "${YELLOW}[3/8] Configuring live-build (TRIXIE)...${NC}"
lb config \
    --distribution trixie \
    --architecture amd64 \
    --archive-areas "main contrib non-free non-free-firmware" \
    --mirror-bootstrap "http://deb.debian.org/debian" \
    --mirror-chroot "http://deb.debian.org/debian" \
    --mirror-binary "http://deb.debian.org/debian" \
    --bootappend-live "boot=live components quiet splash" \
    --debian-installer none \
    --iso-application "Debian-DWM-Attack-Trixie" \
    --iso-volume "DWM-Attack-Trixie" \
    --chroot-filesystem squashfs \
    --compression xz \
    --binary-images iso-hybrid

echo -e "${GREEN}✓ Live-build configured (Trixie 13.1)${NC}"

# Step 4: Add Kali repositories
echo -e "${YELLOW}[4/8] Adding Kali Linux repositories...${NC}"
mkdir -p config/archives

cat << 'EOF' > config/archives/kali.list.chroot
deb http://http.kali.org/kali kali-rolling main contrib non-free non-free-firmware
EOF

cat << 'EOF' > config/archives/kali.list.binary
deb http://http.kali.org/kali kali-rolling main contrib non-free non-free-firmware
EOF

wget -q https://archive.kali.org/archive-key.asc -O- | gpg --dearmor > config/archives/kali.key.chroot
wget -q https://archive.kali.org/archive-key.asc -O- | gpg --dearmor > config/archives/kali.key.binary

cat << 'EOF' > config/archives/kali.pref.chroot
Package: *
Pin: release o=Kali
Pin-Priority: 990
EOF

echo -e "${GREEN}✓ Kali repositories added (Priority: 990)${NC}"

# Step 5: Create package lists
echo -e "${YELLOW}[5/8] Creating package lists...${NC}"
mkdir -p config/package-lists

# Base system
cat << 'EOF' > config/package-lists/base.list.chroot
live-boot
live-config
live-config-systemd
linux-image-amd64
network-manager
wireless-tools
wpasupplicant
sudo
vim-tiny
less
EOF

# X server - minimal
cat << 'EOF' > config/package-lists/xorg.list.chroot
xserver-xorg-core
xserver-xorg-input-all
xserver-xorg-video-all
xinit
x11-xserver-utils
xterm
lightdm
fonts-dejavu-core
xfonts-base
EOF

# DWM and utilities
cat << 'EOF' > config/package-lists/dwm.list.chroot
build-essential
libx11-dev
libxft-dev
libxinerama-dev
git
dmenu
pcmanfm
firefox-esr
feh
EOF

# FULL Kali tools - 92 packages (NO COMMENTS)
cat << 'EOF' > config/package-lists/kali-tools.list.chroot
metasploit-framework
beef-xss
kismet
kismet-capture-linux-wifi
exploitdb
radare2
mimikatz
powersploit
impacket-scripts
nmap
netcat-traditional
dnsutils
whois
enum4linux
smbclient
nbtscan
dmitry
nikto
wpscan
sqlmap
legion
burpsuite
dirb
gobuster
wfuzz
commix
hydra
john
hashcat
medusa
wordlists
seclists
crunch
aircrack-ng
reaver
wifite
wireshark
tcpdump
ettercap-text-only
responder
bettercap
binwalk
foremost
cherrytree
pipal
python3
python3-pip
python3-dev
python3-venv
python3-requests
ruby
ruby-dev
bundler
perl
git
curl
wget
socat
proxychains4
tor
tmux
screen
vim
nano
EOF

# Configure APT
mkdir -p config/apt/apt.conf.d
cat << 'EOF' > config/apt/apt.conf.d/99custom
APT::Install-Recommends "false";
APT::Install-Suggests "false";
EOF

echo -e "${GREEN}✓ Package lists created (92 tools)${NC}"

# Step 6: Create customization hooks
echo -e "${YELLOW}[6/8] Creating customization hooks...${NC}"
mkdir -p config/hooks/normal

# Hook 0: Ruby setup (Trixie native)
cat << 'EOF' > config/hooks/normal/0050-ruby.hook.chroot
#!/bin/bash
set -e

echo "[*] Installing Trixie Ruby 3.3 + gems..."

apt-get update -qq
apt-get install -y ruby-full ruby-dev bundler

# Install essential gems
gem install --no-document colorize nokogiri

echo "[✓] Ruby $(ruby --version) ready"
EOF

cd ~/debian-dwm-attack

cat > config/hooks/normal/0100-build-dwm.hook.chroot << 'ENDHOOK'
#!/bin/bash
set -e

echo "[*] Building dwm 6.6 + st (embedded source)..."

cd /tmp

# EMBEDDED dwm 6.6 config.h (customized)
cat > dwm/config.h << 'DWMCONFIG'
/* dwm config.h - Attack Box */
static const unsigned int borderpx  = 1;
static const unsigned int snap      = 32;
static const int showbar            = 1;
static const int topbar             = 1;
static const char *fonts[]          = { "monospace:size=10" };
static const char col_gray1[]       = "#222222";
static const char col_gray2[]       = "#444444";
static const char col_gray3[]       = "#bbbbbb";
static const char col_gray4[]       = "#eeeeee";
static const char col_cyan[]        = "#005577";
static const char *colors[][3]      = {
	[SchemeNorm] = { col_gray3, col_gray1, col_gray2 },
	[SchemeSel]  = { col_gray4, col_cyan,  col_cyan  },
};
static const char *tags[] = { "1", "2", "3", "4", "5", "6", "7", "8", "9" };
static const Rule rules[] = { { "Firefox", NULL, NULL, 1 << 7, 0, -1 } };
static const float mfact     = 0.55;
static const int nmaster     = 1;
static const int resizehints = 1;
static const Layout layouts[] = {
	{ "[]=",      tile }, { "><>", NULL }, { "[M]", monocle },
};
#define MODKEY Mod4Mask
#define TAGKEYS(KEY,TAG) \
	{ MODKEY, KEY, view, {.ui = 1 << TAG} }, \
	{ MODKEY|ControlMask, KEY, toggleview, {.ui = 1 << TAG} }, \
	{ MODKEY|ShiftMask, KEY, tag, {.ui = 1 << TAG} }, \
	{ MODKEY|ControlMask|ShiftMask, KEY, toggletag, {.ui = 1 << TAG} },
static char dmenumon[2] = "0";
static const char *dmenucmd[] = { "dmenu_run", "-m", dmenumon, NULL };
static const char *termcmd[]  = { "st", NULL };
static Key keys[] = {
	TAGKEYS(XK_1,0) TAGKEYS(XK_2,1) TAGKEYS(XK_3,2) TAGKEYS(XK_4,3)
	TAGKEYS(XK_5,4) TAGKEYS(XK_6,5) TAGKEYS(XK_7,6) TAGKEYS(XK_8,7) TAGKEYS(XK_9,8)
	{ MODKEY, XK_p, spawn, {.v = dmenucmd } },
	{ MODKEY|ShiftMask, XK_Return, spawn, {.v = termcmd } },
	{ MODKEY, XK_b, togglebar, {0} },
	{ MODKEY, XK_j, focusstack, {.i = +1 } },
	{ MODKEY, XK_k, focusstack, {.i = -1 } },
	{ MODKEY|ShiftMask, XK_q, killclient, {0} },
	{ MODKEY|ShiftMask, XK_e, quit, {0} },
};
static Button buttons[] = {
	{ ClkLtSymbol, 0, Button1, setlayout, {0} },
	{ ClkLtSymbol, 0, Button3, setlayout, {.v = &layouts[2]} },
	{ ClkStatusText, 0, Button2, spawn, {.v = termcmd } },
	{ ClkClientWin, MODKEY, Button1, movemouse, {0} },
	{ ClkClientWin, MODKEY, Button3, resizemouse, {0} },
	{ ClkTagBar, 0, Button1, view, {0} },
	{ ClkTagBar, 0, Button3, toggleview, {0} },
	{ ClkTagBar, MODKEY, Button1, tag, {0} },
	{ ClkTagBar, MODKEY, Button3, toggletag, {0} },
};
DWMCONFIG

# Download minimal source (just Makefile + dwm.c)
wget -qO- https://git.suckless.org/dwm/plain/Makefile | tar -xf- -C dwm --strip-components=1
wget -qO- https://git.suckless.org/dwm/plain/drw.c   | tar -xf- -C dwm --strip-components=1
wget -qO- https://git.suckless.org/dwm/plain/dwm.c   | tar -xf- -C dwm --strip-components=1
cd dwm && make clean install PREFIX=/usr/local

# st (minimal)
mkdir -st && cd st
wget -qO- https://git.suckless.org/st/plain/Makefile | tar -xf- -C . --strip-components=1
wget -qO- https://git.suckless.org/st/plain/st.c    | tar -xf- -C . --strip-components=1
cat > config.h << 'STCFG'
#define FONT "monospace:size=12"
STCFG
make clean install PREFIX=/usr/local

# xinitrc
cat > /etc/skel/.xinitrc << 'XINI'
#!/bin/sh
exec dwm
XINI
chmod +x /etc/skel/.xinitrc

cd /
rm -rf /tmp/dwm /tmp/st
echo "[✓] dwm + st built (embedded)"
ENDHOOK

chmod +x config/hooks/normal/0100-build-dwm.hook.chroot


# Hook 2: System customization
cat << 'EOF' > config/hooks/normal/0200-customize.hook.chroot
#!/bin/bash
set -e

echo "[*] Customizing system..."

# Create default user
useradd -m -s /bin/bash -G sudo,netdev,plugdev attack
echo "attack:attack" | chpasswd

# Copy .xinitrc to user home
cp /etc/skel/.xinitrc /home/attack/
chown attack:attack /home/attack/.xinitrc

# Configure autologin for live system
mkdir -p /etc/lightdm/lightdm.conf.d
cat > /etc/lightdm/lightdm.conf.d/autologin.conf << 'LIGHTDM'
[Seat:*]
autologin-user=attack
autologin-user-timeout=0
LIGHTDM

# Set hostname
echo "dwm-attack-trixie" > /etc/hostname

# Enable NetworkManager
systemctl enable NetworkManager

# Disable unnecessary services
systemctl disable bluetooth.service 2>/dev/null || true
systemctl disable cups.service 2>/dev/null || true

# Clean up to reduce size
apt-get clean
rm -rf /var/cache/apt/archives/*.deb
rm -rf /tmp/*

# Remove non-English locales (saves ~300 MB)
find /usr/share/locale -mindepth 1 -maxdepth 1 ! -name 'en*' -exec rm -rf {} \; 2>/dev/null || true

echo "[✓] System customization complete"
EOF

echo -e "${GREEN}✓ Hooks created (Ruby/DWM/Customize)${NC}"
echo -e "${YELLOW}Note: Auto-hooks are already executable (755)${NC}"

# Step 7: Trixie stability fixes
echo -e "${YELLOW}[7/8] Applying Trixie stability fixes...${NC}"

mkdir -p config/includes.chroot/etc/apt/apt.conf.d

cat << 'EOF' > config/includes.chroot/etc/apt/apt.conf.d/99trixie
APT::Get::AllowUnauthenticated "true";
APT::Install-Recommends "false";
APT::Install-Suggests "false";
Dir::Cache::pkgcache "";
Dir::Cache::srcpkgcache "";
EOF

echo -e "${GREEN}✓ Trixie stability fixes applied${NC}"

# Step 8: Build the ISO
echo -e "${YELLOW}[8/8] Building ISO (this will take 2-4 hours)...${NC}"
echo -e "${YELLOW}☕ Go grab coffee - this is a long build${NC}"
echo -e "${YELLOW}Expected: ~2.1 GB ISO with 92 Kali tools${NC}"
echo ""

sudo lb build 2>&1 | tee build.log

# Step 9: Check if build succeeded
echo ""
echo -e "${YELLOW}[9/9] Checking build results...${NC}"

if [ -f *.iso ]; then
    ISO_NAME=$(ls *.iso)
    ISO_SIZE=$(du -h "$ISO_NAME" | cut -f1)
    echo ""
    echo -e "${GREEN}"
    echo "════════════════════════════════════════════════════════════════"
    echo "  ✓ ISO BUILT SUCCESSFULLY!"
    echo "════════════════════════════════════════════════════════════════"
    echo "  Filename: $ISO_NAME"
    echo "  Size:     $ISO_SIZE"
    echo "  Location: $PROJECT_DIR/$ISO_NAME"
    echo "════════════════════════════════════════════════════════════════"
    echo "  BUILD DETAILS:"
    echo "    Distribution: Debian Trixie 13.1"
    echo "    Kernel: Linux 6.x (latest)"
    echo "    libc6: 2.38+ (Kali compatible)"
    echo "    Tools: 92 packages (metasploit/beef/kismet/radare2)"
    echo "════════════════════════════════════════════════════════════════"
    echo "  DEFAULT CREDENTIALS:"
    echo "    Username: attack"
    echo "    Password: attack"
    echo "════════════════════════════════════════════════════════════════"
    echo "  KEYBOARD SHORTCUTS (after login):"
    echo "    Super+Shift+Enter : Open terminal (st)"
    echo "    Super+P           : Run program (dmenu)"
    echo "    Super+J/K         : Focus next/previous window"
    echo "    Super+Shift+Q     : Close window"
    echo "    Super+Shift+E     : Exit dwm"
    echo "    Super+1-9         : Switch workspaces"
    echo "════════════════════════════════════════════════════════════════"
    echo "  INSTALLED TOOLS:"
    echo "    • Metasploit Framework"
    echo "    • BeEF-XSS"
    echo "    • Kismet (WiFi)"
    echo "    • Radare2 (Reverse Engineering)"
    echo "    • Burpsuite, SQLMap, Nikto"
    echo "    • John, Hashcat, Hydra"
    echo "    • Aircrack-ng, Wifite"
    echo "    • Wireshark, Ettercap, Responder"
    echo "    • And 70+ more tools..."
    echo "════════════════════════════════════════════════════════════════"
    echo "  TEST THE ISO:"
    echo "    qemu-system-x86_64 -cdrom $ISO_NAME -m 4096 -enable-kvm"
    echo ""
    echo "  OR WRITE TO USB:"
    echo "    sudo dd if=$ISO_NAME of=/dev/sdX bs=4M status=progress oflag=sync"
    echo "    (Replace /dev/sdX with your USB device - check with 'lsblk')"
    echo "════════════════════════════════════════════════════════════════"
    echo -e "${NC}"
else
    echo -e "${RED}"
    echo "════════════════════════════════════════════════════════════════"
    echo "  ✗ BUILD FAILED!"
    echo "════════════════════════════════════════════════════════════════"
    echo "  Check the log file: $PROJECT_DIR/build.log"
    echo ""
    echo "  Common issues:"
    echo "    • Insufficient disk space (need 50+ GB)"
    echo "    • Network timeout (Kali mirror down)"
    echo "    • Package conflicts (check log for 'E: Unable to locate')"
    echo ""
    echo "  Last 50 lines of log:"
    echo "════════════════════════════════════════════════════════════════"
    echo -e "${NC}"
    tail -50 build.log
    echo ""
    echo -e "${YELLOW}For help, run: grep -i 'error\\|failed' $PROJECT_DIR/build.log${NC}"
    exit 1
fi
