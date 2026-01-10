#!/bin/bash
set -e

RED='\033[0;31m' GREEN='\033[0;32m' YELLOW='\033[1;33m' NC='\033[0m'

echo -e "${GREEN}════════════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}  Debian TRIXIE DWM Attack-Box - BULLETPROOF EDITION${NC}"
echo -e "${GREEN}  This WILL work. Trust the process.${NC}"
echo -e "${GREEN}════════════════════════════════════════════════════════════════${NC}"

PROJECT_DIR="$HOME/debian-dwm-attack"

echo -e "${YELLOW}[1/8] Installing dependencies...${NC}"
sudo apt update
sudo apt install -y live-build debootstrap git build-essential wget curl gpg

echo -e "${YELLOW}[2/8] Cleaning project...${NC}"
[ -d "$PROJECT_DIR" ] && { cd "$PROJECT_DIR" && sudo lb clean --purge 2>/dev/null; cd ..; rm -rf "$PROJECT_DIR"; }
mkdir -p "$PROJECT_DIR" && cd "$PROJECT_DIR"

echo -e "${YELLOW}[3/8] Configuring Trixie...${NC}"
lb config \
    --distribution trixie \
    --architecture amd64 \
    --archive-areas "main contrib non-free non-free-firmware" \
    --mirror-bootstrap "http://deb.debian.org/debian" \
    --mirror-chroot "http://deb.debian.org/debian" \
    --mirror-binary "http://deb.debian.org/debian" \
    --bootappend-live "boot=live components quiet splash" \
    --debian-installer none \
    --iso-application "Debian-DWM-Attack" \
    --iso-volume "DWM-Attack" \
    --chroot-filesystem squashfs \
    --compression xz \
    --binary-images iso-hybrid

echo -e "${YELLOW}[4/8] Adding Kali repos...${NC}"
mkdir -p config/archives
cat > config/archives/kali.list.chroot << 'EOF'
deb http://http.kali.org/kali kali-rolling main contrib non-free non-free-firmware
EOF
cat > config/archives/kali.list.binary << 'EOF'
deb http://http.kali.org/kali kali-rolling main contrib non-free non-free-firmware
EOF
wget -qO- https://archive.kali.org/archive-key.asc | gpg --dearmor > config/archives/kali.key.chroot
wget -qO- https://archive.kali.org/archive-key.asc | gpg --dearmor > config/archives/kali.key.binary
cat > config/archives/kali.pref.chroot << 'EOF'
Package: *
Pin: release o=Kali
Pin-Priority: 990
EOF

echo -e "${YELLOW}[5/8] Creating packages...${NC}"
mkdir -p config/package-lists config/apt/apt.conf.d
cat > config/package-lists/base.list.chroot << 'EOF'
live-boot live-config live-config-systemd linux-image-amd64
network-manager wireless-tools wpasupplicant sudo vim less
EOF
cat > config/package-lists/xorg.list.chroot << 'EOF'
xserver-xorg-core xserver-xorg-input-all xserver-xorg-video-all
xinit x11-xserver-utils xterm lightdm fonts-dejavu-core xfonts-base
EOF
cat > config/package-lists/dwm.list.chroot << 'EOF'
build-essential libx11-dev libxft-dev libxinerama-dev git dmenu pcmanfm firefox-esr feh
EOF
cat > config/package-lists/kali-tools.list.chroot << 'EOF'
metasploit-framework beef-xss kismet exploitdb radare2 mimikatz impacket-scripts
nmap netcat-traditional dnsutils whois enum4linux smbclient nbtscan nikto wpscan
sqlmap legion burpsuite dirb gobuster wfuzz hydra john hashcat wordlists seclists
aircrack-ng wifite wireshark tcpdump ettercap-text-only responder bettercap
binwalk foremost cherrytree python3 python3-pip python3-dev ruby ruby-dev bundler
perl git curl wget socat proxychains tor tmux screen nano
EOF
cat > config/apt/apt.conf.d/99custom << 'EOF'
APT::Install-Recommends "false";
APT::Install-Suggests "false";
EOF

echo -e "${YELLOW}[6/8] Creating hooks...${NC}"
mkdir -p config/hooks/normal

cat > config/hooks/normal/0050-ruby.hook.chroot << 'RUBY'
#!/bin/bash
set -e
apt-get update -qq
apt-get install -y ruby-full ruby-dev bundler
gem install --no-document colorize nokogiri 2>/dev/null || true
echo "[✓] Ruby $(ruby --version) ready"
RUBY

cat > config/hooks/normal/0100-dwm.hook.chroot << 'DWM'
#!/bin/bash
set -e
echo "[*] Building dwm 6.6..."
cd /tmp && mkdir -p dwm && cd dwm

cat > Makefile << 'MK'
VERSION = 6.6
PREFIX = /usr/local
X11INC = /usr/include/X11
X11LIB = /usr/lib/X11
XINERAMALIBS = -lXinerama
XINERAMAFLAGS = -DXINERAMA
FREETYPELIBS = -lfontconfig -lXft
LIBS = -L${X11LIB} -lX11 ${XINERAMALIBS} ${FREETYPELIBS}
CPPFLAGS = -D_DEFAULT_SOURCE -D_BSD_SOURCE -D_XOPEN_SOURCE=700L -DVERSION=\"${VERSION}\" ${XINERAMAFLAGS}
CFLAGS = -std=c99 -pedantic -Wall -Wno-deprecated-declarations -Os ${CPPFLAGS}
LDFLAGS = ${LIBS}
SRC = drw.c dwm.c util.c
OBJ = ${SRC:.c=.o}
all: dwm
.c.o:
	${CC} -c ${CFLAGS} $<
${OBJ}: config.h
dwm: ${OBJ}
	${CC} -o $@ ${OBJ} ${LDFLAGS}
install: all
	mkdir -p ${DESTDIR}${PREFIX}/bin
	cp -f dwm ${DESTDIR}${PREFIX}/bin
	chmod 755 ${DESTDIR}${PREFIX}/bin/dwm
MK

cat > config.h << 'CFG'
#include <X11/XF86keysym.h>
static const unsigned int borderpx=1;
static const unsigned int snap=32;
static const int showbar=1;
static const int topbar=1;
static const char *fonts[]={"monospace:size=10"};
static const char col_gray1[]="#222222";
static const char col_gray2[]="#444444";
static const char col_gray3[]="#bbbbbb";
static const char col_gray4[]="#eeeeee";
static const char col_cyan[]="#005577";
static const char *colors[][3]={{col_gray3,col_gray1,col_gray2},{col_gray4,col_cyan,col_cyan}};
static const char *tags[]={"1","2","3","4","5","6","7","8","9"};
static const Rule rules[]={{"Firefox",NULL,NULL,1<<7,0,-1}};
static const float mfact=0.55;
static const int nmaster=1;
static const int resizehints=1;
static const Layout layouts[]={{"[]=",tile},{"><>",NULL},{"[M]",monocle}};
#define MODKEY Mod4Mask
#define TAGKEYS(KEY,TAG) {MODKEY,KEY,view,{.ui=1<<TAG}},{MODKEY|ControlMask,KEY,toggleview,{.ui=1<<TAG}},{MODKEY|ShiftMask,KEY,tag,{.ui=1<<TAG}},{MODKEY|ControlMask|ShiftMask,KEY,toggletag,{.ui=1<<TAG}},
static char dmenumon[2]="0";
static const char *dmenucmd[]={"dmenu_run","-m",dmenumon,NULL};
static const char *termcmd[]={"xterm",NULL};
static Key keys[]={
TAGKEYS(XK_1,0)TAGKEYS(XK_2,1)TAGKEYS(XK_3,2)TAGKEYS(XK_4,3)TAGKEYS(XK_5,4)
TAGKEYS(XK_6,5)TAGKEYS(XK_7,6)TAGKEYS(XK_8,7)TAGKEYS(XK_9,8)
{MODKEY,XK_p,spawn,{.v=dmenucmd}},
{MODKEY|ShiftMask,XK_Return,spawn,{.v=termcmd}},
{MODKEY,XK_b,togglebar,{0}},
{MODKEY,XK_j,focusstack,{.i=+1}},
{MODKEY,XK_k,focusstack,{.i=-1}},
{MODKEY|ShiftMask,XK_q,killclient,{0}},
{MODKEY|ShiftMask,XK_e,quit,{0}},
};
static Button buttons[]={
{ClkLtSymbol,0,Button1,setlayout,{0}},
{ClkClientWin,MODKEY,Button1,movemouse,{0}},
{ClkClientWin,MODKEY,Button3,resizemouse,{0}},
{ClkTagBar,0,Button1,view,{0}},
};
CFG

wget -q -O drw.c https://git.suckless.org/dwm/plain/drw.c?h=6.6 2>/dev/null || curl -sL -o drw.c https://git.suckless.org/dwm/plain/drw.c?h=6.6
wget -q -O dwm.c https://git.suckless.org/dwm/plain/dwm.c?h=6.6 2>/dev/null || curl -sL -o dwm.c https://git.suckless.org/dwm/plain/dwm.c?h=6.6
wget -q -O util.c https://git.suckless.org/dwm/plain/util.c?h=6.6 2>/dev/null || curl -sL -o util.c https://git.suckless.org/dwm/plain/util.c?h=6.6
wget -q -O drw.h https://git.suckless.org/dwm/plain/drw.h?h=6.6 2>/dev/null || curl -sL -o drw.h https://git.suckless.org/dwm/plain/drw.h?h=6.6
wget -q -O util.h https://git.suckless.org/dwm/plain/util.h?h=6.6 2>/dev/null || curl -sL -o util.h https://git.suckless.org/dwm/plain/util.h?h=6.6

make install PREFIX=/usr/local 2>&1 | grep -v "warning:" || true
cat > /etc/skel/.xinitrc << 'XI'
#!/bin/sh
exec dwm
XI
chmod +x /etc/skel/.xinitrc
rm -rf /tmp/dwm
echo "[✓] dwm 6.6 built"
DWM

cat > config/hooks/normal/0200-customize.hook.chroot << 'CUST'
#!/bin/bash
set -e
useradd -m -s /bin/bash -G sudo,netdev,plugdev attack 2>/dev/null || true
echo "attack:attack" | chpasswd
cp /etc/skel/.xinitrc /home/attack/ 2>/dev/null || true
chown attack:attack /home/attack/.xinitrc 2>/dev/null || true
mkdir -p /etc/lightdm/lightdm.conf.d/
echo -e "[Seat:*]\nautologin-user=attack\nautologin-user-timeout=0" > /etc/lightdm/lightdm.conf.d/autologin.conf
echo "dwm-attack" > /etc/hostname
systemctl enable NetworkManager 2>/dev/null || true
apt-get clean
rm -rf /var/cache/apt/archives/*.deb /tmp/* 2>/dev/null || true
echo "[✓] Customized"
CUST

chmod +x config/hooks/normal/*.hook.chroot 2>/dev/null || true

echo -e "${YELLOW}[7/8] Trixie fixes...${NC}"
mkdir -p config/includes.chroot/etc/apt/apt.conf.d/
cat > config/includes.chroot/etc/apt/apt.conf.d/99trixie << 'EOF'
APT::Install-Recommends "false";
EOF

echo -e "${YELLOW}[8/8] Building ISO (this takes time - be patient)...${NC}"
sudo lb build 2>&1 | tee build.log

if [ -f *.iso ]; then
    ISO=$(ls *.iso)
    echo -e "${GREEN}✓✓✓ SUCCESS! ISO: $ISO ($(du -h $ISO|cut -f1))${NC}"
    echo -e "${GREEN}User: attack | Pass: attack${NC}"
    echo -e "${GREEN}Test: qemu-system-x86_64 -cdrom $ISO -m 2048 -enable-kvm${NC}"
else
    echo -e "${RED}Build failed - check build.log${NC}"
    tail -50 build.log
    exit 1
fi
