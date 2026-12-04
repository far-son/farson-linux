#!/usr/bin/env bash
# Farson Linux bootstrapper for Debian 13 (Trixie).
# Run as your normal user from the existing Farson project directory:
#   cd ~/farson
#   bash ./farson-setup-v2.sh
#
# The project root defaults to the current working directory. It will NOT create
# another ~/farson directory. Set FARSON_PROJECT_DIR to override this behavior.

set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
# By default, use the directory from which the user runs the script.
# This is important when the user is already inside ~/farson.
PROJECT_DIR="${FARSON_PROJECT_DIR:-$PWD}"
PROJECT_DIR="$(mkdir -p "$PROJECT_DIR" && cd "$PROJECT_DIR" && pwd -P)"
GITHUB_REPO="${FARSON_GITHUB_REPO:-https://github.com/far-son/farson-linux.git}"
LOG_FILE="${HOME}/farson-setup-$(date +%Y%m%d-%H%M%S).log"
LOGO_SOURCE=""
ERRORS=0

mkdir -p "$(dirname "$LOG_FILE")"
exec > >(tee -a "$LOG_FILE") 2>&1

info() { printf '\n[INFO] %s\n' "$*"; }
warn() { printf '\n[WARN] %s\n' "$*" >&2; }
error() { printf '\n[ERROR] %s\n' "$*" >&2; }
die() { error "$*"; error "Setup stopped. Log: $LOG_FILE"; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

on_error() {
    local rc=$?
    error "Command failed with exit code $rc at line ${BASH_LINENO[0]:-unknown}."
    error "Review the command output and full log: $LOG_FILE"
    exit "$rc"
}
trap on_error ERR

[[ "$EUID" -ne 0 ]] || die "Do not run this script as root. Run it as your normal Debian user."
[[ -r /etc/os-release ]] || die "Cannot identify this operating system."
# shellcheck disable=SC1091
. /etc/os-release
[[ "${ID:-}" == "debian" ]] || die "Debian is required. Detected: ${PRETTY_NAME:-unknown}"
[[ "${VERSION_CODENAME:-}" == "trixie" ]] || die "Debian 13 (Trixie) is required. Detected: ${VERSION_CODENAME:-unknown}."

if ! have sudo; then
    die "sudo is missing. Become root and run: apt-get update && apt-get install -y sudo; then rerun as your normal user."
fi

info "Farson Linux setup"
info "Detected OS: ${PRETTY_NAME}"
info "Linux user: ${USER:-$(id -un)}"
info "Project root (existing directory): $PROJECT_DIR"
info "Log file: $LOG_FILE"
info "This script will not create a nested ~/farson directory."

# Find the supplied logo. It can be in the project root, branding/, or next
# to the script. The user can also set FARSON_LOGO=/path/to/logo.png.
for candidate in \
    "${FARSON_LOGO:-}" \
    "$PROJECT_DIR/farson_logo.png" \
    "$PROJECT_DIR/farson-logo.png" \
    "$PROJECT_DIR/branding/farson-logo.png" \
    "$PROJECT_DIR/branding/farson_logo.png" \
    "$SCRIPT_DIR/farson_logo.png"; do
    if [[ -n "$candidate" && -f "$candidate" ]]; then
        LOGO_SOURCE="$candidate"
        break
    fi
done

# Install the build and development tools, with explicit error reporting.
info "Updating APT package indexes..."
sudo apt-get update

PACKAGES=(
    git git-lfs live-build debootstrap squashfs-tools xorriso
    xz-utils isolinux syslinux-common dosfstools mtools
    curl wget ca-certificates file tree
    python3 python3-venv
)
info "Installing required build tools and development packages..."
sudo apt-get install -y "${PACKAGES[@]}" || die "APT could not install one or more required packages. Check the package-manager errors above."

info "Verifying required commands..."
REQUIRED_COMMANDS=(git lb debootstrap mksquashfs xorriso wget sha256sum python3)
missing=0
for cmd in "${REQUIRED_COMMANDS[@]}"; do
    if have "$cmd"; then
        printf '[OK] %-14s %s\n' "$cmd" "$(command -v "$cmd")"
    else
        error "Required command is still missing: $cmd"
        missing=1
    fi
done
[[ "$missing" -eq 0 ]] || die "One or more required tools are unavailable after installation."

# Create the repository structure inside the current project root.
info "Creating Farson project directories in $PROJECT_DIR"
mkdir -p \
    branding docs scripts \
    configs/firewall configs/apparmor configs/desktop \
    applications/security-center applications/resource-manager \
    applications/module-manager applications/farsonic \
    tests/performance tests/security \
    .github/workflows \
    build/terminal/config/package-lists \
    build/terminal/config/includes.chroot/etc/skel/.config \
    build/desktop/config/package-lists \
    build/desktop/config/includes.chroot/etc/skel/.config \
    build/desktop/config/includes.chroot/usr/share/applications \
    build/desktop/config/includes.chroot/usr/share/pixmaps \
    build/desktop/config/includes.chroot/etc/xdg/tint2 \
    build/desktop/config/includes.chroot/etc/xdg/openbox

# Copy the user-provided logo into the repository if it was supplied.
if [[ -n "$LOGO_SOURCE" ]]; then
    if [[ "$(realpath "$LOGO_SOURCE")" != "$(realpath -m "$PROJECT_DIR/branding/farson-logo.png")" ]]; then
        cp "$LOGO_SOURCE" "$PROJECT_DIR/branding/farson-logo.png"
    fi
    info "Logo installed at branding/farson-logo.png"
else
    warn "Farson logo not found. Copy it to $PROJECT_DIR/branding/farson-logo.png and rerun the script to include it in the desktop ISO."
fi

# Project documentation.
cat > README.md <<'EOF'
# Farson Linux

**Lightweight. Secure. Powerful.**

Farson Linux is an independent Debian-based distribution focused on practical
security, privacy, and efficient computing on older computers.

## Editions
- **Farson Core:** minimal terminal-focused live system.
- **Farson Desktop:** lightweight Openbox graphical live system.

Both editions share the same Debian base and project security goals.

## Goals
- Make Linux useful on low-resource computers (500 MB–1 GB RAM is an
  experimental target, not a guaranteed requirement).
- Keep the default installation minimal.
- Offer defensive security and authorized testing tools as optional modules.
- Develop Farson Security Center, Resource Manager, Module Manager, and Farsonic.
- Publish transparent build instructions, test results, and release checksums.

## Build
See [docs/BUILDING.md](docs/BUILDING.md).

## About
See [docs/ABOUT.md](docs/ABOUT.md).

## Status
Early development. Not production-ready. Always test generated images in a VM
before installing them on physical hardware.
EOF

cat > docs/ABOUT.md <<'EOF'
# About Farson Linux

Farson Linux is an independent Debian-based distribution project focused on
lightweight computing, practical cybersecurity, privacy, and accessibility
for older hardware.

## Owner
**Farsen Yusuf**  
20-year-old software engineer based in Ethiopia.

## Project links
- GitHub: https://github.com/far-son
- Email: farsonyusuf@gmail.com
- LinkedIn: @farson

## Contact
For collaboration, contributions, and project inquiries:
- Email: farsonyusuf@gmail.com
- GitHub: https://github.com/far-son
- LinkedIn: @farson

Farson Linux is an independent project and is not affiliated with Debian.
EOF

cat > docs/BUILDING.md <<'EOF'
# Building Farson Linux

Build host: Debian GNU/Linux 13 (Trixie), amd64.

Install dependencies by running `bash ./farson-setup.sh` from the project root.

## Build Farson Core
```bash
cd build/terminal
sudo lb clean --purge
sudo lb build
```

## Build Farson Desktop
```bash
cd build/desktop
sudo lb clean --purge
sudo lb build
```

The ISO is normally named `live-image-amd64.hybrid.iso`. Check with
`find . -maxdepth 1 -name '*.iso' -ls` and create a checksum using
`sha256sum ./*.iso`.

The initial images are live images, not installed-system installers.
Always test them in a virtual machine first.
EOF

cat > docs/SECURITY.md <<'EOF'
# Security policy

Farson Linux is in early development and is not yet a hardened production OS.

Planned controls:
- Debian security updates
- AppArmor profiles and enforcement verification
- nftables firewall policy
- least-privilege user accounts
- minimized enabled services
- package inventory and release checksums

Use cybersecurity tools only on systems and networks you own or are explicitly
authorized to test. Farsonic must not execute arbitrary commands from speech
or AI output without policy checks and explicit confirmation.
EOF

cat > ROADMAP.md <<'EOF'
# Farson Linux Roadmap

## Alpha 0.1 — Initial Build
- [ ] Debian 13 base
- [ ] Terminal edition
- [ ] Bootable ISO
- [ ] Minimal package selection

## Alpha 0.2 — Lightweight Desktop
- [ ] Openbox
- [ ] Tint2 and jgmenu
- [ ] Custom desktop configuration
- [ ] Minimal essential applications
- [ ] Farson logo launcher

## Alpha 0.3 — Security
- [ ] AppArmor profiles and enforcement tests
- [ ] nftables firewall policy
- [ ] Security configuration
- [ ] Security audit scripts

## Alpha 0.4 — Custom Applications
- [ ] Farson Security Center
- [ ] Farson Resource Manager
- [ ] Farson Module Manager
- [ ] Farsonic voice assistant prototype

## Beta 0.1 — Optimization
- [ ] 512 MB RAM experiments
- [ ] 1 GB RAM testing
- [ ] Performance benchmarks
- [ ] Hardware compatibility tests

## Beta 0.2 — Installation
- [ ] Installer integration
- [ ] Installation documentation
- [ ] Recovery environment

## Release 1.0
- [ ] Security review
- [ ] Reproducible build workflow
- [ ] Signed release
- [ ] Public documentation
EOF

cat > .gitignore <<'EOF'
# Generated build outputs
*.iso
*.img
*.deb
*.log
*.tmp
*.swp
build/*/chroot/
build/*/binary/
build/*/.build/
build/*/cache/
build/*/config/binary
build/*/config/bootstrap
build/*/config/chroot
build/*/config/common
build/*/config/source
__pycache__/
*.pyc
.venv/
EOF

# Minimal common package list. Keep heavier security tools optional.
cat > build/terminal/config/package-lists/farson-core.list.chroot <<'EOF'
linux-image-amd64
live-boot
live-config
systemd-sysv
sudo
bash
zsh
nano
less
vim-tiny
bash-completion
zsh-autosuggestions
zsh-syntax-highlighting
coreutils
findutils
grep
sed
gawk
procps
psmisc
iproute2
iputils-ping
isc-dhcp-client
curl
wget
ca-certificates
openssh-client
pciutils
usbutils
htop
e2fsprogs
dosfstools
tar
gzip
xz-utils
unzip
python3
python3-venv
git
apparmor
apparmor-utils
nftables
starship
EOF

cat > build/desktop/config/package-lists/farson-desktop.list.chroot <<'EOF'
linux-image-amd64
live-boot
live-config
systemd-sysv
sudo
bash
zsh
nano
less
bash-completion
zsh-autosuggestions
zsh-syntax-highlighting
coreutils
findutils
grep
sed
gawk
procps
iproute2
iputils-ping
curl
wget
ca-certificates
openssh-client
pciutils
usbutils
htop
e2fsprogs
dosfstools
python3
python3-venv
git
apparmor
apparmor-utils
nftables
starship
xserver-xorg
xinit
openbox
tint2
jgmenu
lightdm
lightdm-gtk-greeter
dbus-x11
pcmanfm
feh
lxterminal
mousepad
xterm
fonts-dejavu-core
adwaita-icon-theme
network-manager
network-manager-gnome
alsa-utils
pavucontrol
EOF

# Farson OS identity and live user settings for both editions.
for edition in terminal desktop; do
    inc="build/$edition/config/includes.chroot"
    cat > "$inc/etc/os-release" <<'EOF'
NAME="Farson Linux"
PRETTY_NAME="Farson Linux Alpha 0.1"
ID=farson
ID_LIKE=debian
VERSION="0.1 (Alpha)"
VERSION_ID="0.1"
VERSION_CODENAME=alpha
HOME_URL="https://github.com/far-son/farson-linux"
SUPPORT_URL="https://github.com/far-son/farson-linux/issues"
BUG_REPORT_URL="https://github.com/far-son/farson-linux/issues"
EOF
    printf 'Farson Linux Alpha 0.1\n \\l\n' > "$inc/etc/issue"
    printf 'farson\n' > "$inc/etc/hostname"
    cat > "$inc/etc/skel/.bashrc" <<'EOF'
# Farson Linux Bash configuration
case "$EUID" in
  0) PS1='\[\e[1;31m\]\u@\h\[\e[0m\]~~# ' ;;
  *) PS1='\[\e[1;36m\]\u@\h\[\e[0m\]~~$ ' ;;
esac
if [ -f "$HOME/.bashrc.local" ]; then . "$HOME/.bashrc.local"; fi
EOF
    cat > "$inc/etc/skel/.zshrc" <<'EOF'
# Farson Linux Zsh configuration
if command -v starship >/dev/null 2>&1; then
    export STARSHIP_CONFIG="$HOME/.config/starship.toml"
    eval "$(starship init zsh)"
else
    PROMPT='%n@%m~~%# '
fi
EOF
    # Set the same explicit Bash prompt for the live root account.
    mkdir -p "$inc/root/.config"
    cat > "$inc/root/.bashrc" <<'EOF'
# Farson Linux root Bash prompt
PS1='\[\e[1;31m\]\u@\h\[\e[0m\]~~# '
EOF
    cat > "$inc/root/.zshrc" <<'EOF'
# Farson Linux root Zsh configuration
if command -v starship >/dev/null 2>&1; then
    export STARSHIP_CONFIG=/etc/farson/starship.toml
    eval "$(starship init zsh)"
else
    PROMPT='%n@%m~~# '
fi
EOF
done

# Starship theme adapted from the user's uploaded zsh_terminal.toml.
cat > configs/starship.toml <<'EOF'
"$schema" = "https://starship.rs/config-schema.json"
format = """
[◆](fg:#ade0ff bg:#010d1c)\
$username\
[](bg:#77a1cb fg:#010d1c)\
$directory\
[](bg:#000f22 fg:#77a1cb)\
$time\
[](fg:#000f22)\
$line_break$character"""

add_newline = true

[username]
show_always = true
style_user = "fg:#010d1c bg:#ade0ff"
style_root = "fg:#010d1c bg:#ade0ff"
format = "[ $user ]($style)"

[directory]
style = "fg:#010d1c bg:#77a1cb"
format = "[ $path ]($style)"
truncation_length = 3
truncation_symbol = "…/"

[time]
disabled = false
time_format = "%R"
style = "fg:#adf7fb bg:#000f22"
format = "[ $time ]($style)"

[character]
success_symbol = "[➤](bold fg:#80aad3)"
error_symbol = "[➤](bold fg:#ff4d4d)"
vimcmd_symbol = "[➤](bold fg:#80aad3)"
EOF

for edition in terminal desktop; do
    install -D -m 0644 configs/starship.toml \
        "build/$edition/config/includes.chroot/etc/skel/.config/starship.toml"
done

# Include the logo and a clickable Farson application-menu launcher.
if [[ -f branding/farson-logo.png ]]; then
    install -D -m 0644 branding/farson-logo.png \
        build/desktop/config/includes.chroot/usr/share/pixmaps/farson-logo.png
    cat > build/desktop/config/includes.chroot/usr/share/applications/farson-menu.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Farson Applications
Comment=Open the Farson application menu
Exec=jgmenu_run
Icon=/usr/share/pixmaps/farson-logo.png
Terminal=false
Categories=System;
EOF
    mkdir -p build/desktop/config/includes.chroot/etc/xdg/tint2
    cat > build/desktop/config/includes.chroot/etc/xdg/tint2/tint2rc <<'EOF'
# Minimal Farson Tint2 panel with Farson menu launcher.
panel_monitor = all
panel_position = bottom center horizontal
panel_size = 100% 34
panel_margin = 0 0
panel_padding = 4 2 4
panel_background_id = 1
wm_menu = 1
panel_dock = 0
panel_layer = top
panel_items = LTS
launcher_padding = 4 4 8
launcher_icon_size = 24
launcher_item_app = /usr/share/applications/farson-menu.desktop
taskbar_mode = single_desktop
taskbar_padding = 2 2 2
taskbar_background_id = 0
systray_padding = 4 2 4
clock_format = %H:%M
clock_padding = 4 2
EOF
else
    warn "Logo is not included in the desktop ISO yet. Put branding/farson-logo.png in this project and rerun the script."
fi

# Generate live-build configs. Existing configs are updated in-place.
for edition in terminal desktop; do
    info "Configuring live-build for Farson ${edition}..."
    (
        cd "$PROJECT_DIR/build/$edition"
        lb config \
            --distribution trixie \
            --architectures amd64 \
            --binary-images iso-hybrid \
            --debian-installer none \
            --archive-areas "main contrib non-free-firmware" \
            --apt-recommends false \
            --bootappend-live "boot=live components username=farson hostname=farson"
    ) || die "live-build configuration failed for the $edition edition."
done

# Build helper with explicit tool/error checks.
cat > scripts/build-iso.sh <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
if [[ $# -ne 1 || ( "$1" != "terminal" && "$1" != "desktop" ) ]]; then
    echo "Usage: $0 terminal|desktop" >&2
    exit 2
fi
for cmd in lb sha256sum; do
    command -v "$cmd" >/dev/null 2>&1 || {
        echo "[ERROR] Required command '$cmd' is missing. Install live-build and coreutils." >&2
        exit 1
    }
done
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$ROOT/build/$1"
echo "[INFO] Building Farson $1 from: $PWD"
sudo lb build
shopt -s nullglob
isos=( *.iso )
if (( ${#isos[@]} == 0 )); then
    echo "[ERROR] Build returned but no ISO was found in $PWD." >&2
    exit 1
fi
for iso in "${isos[@]}"; do
    ls -lh "$iso"
    sha256sum "$iso"
done
EOF
chmod +x scripts/build-iso.sh

cat > scripts/check-build-tools.sh <<'EOF'
#!/usr/bin/env bash
set -u
missing=0
for cmd in git lb debootstrap mksquashfs xorriso wget sha256sum python3; do
    if command -v "$cmd" >/dev/null 2>&1; then
        printf '[OK] %-14s %s\n' "$cmd" "$(command -v "$cmd")"
    else
        printf '[MISSING] %s\n' "$cmd" >&2
        missing=1
    fi
done
exit "$missing"
EOF
chmod +x scripts/check-build-tools.sh

# Build a convenient local status report.
info "Checking Git repository..."
if ! git -C "$PROJECT_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git -C "$PROJECT_DIR" init
fi
git -C "$PROJECT_DIR" branch -M main
if ! git -C "$PROJECT_DIR" remote get-url origin >/dev/null 2>&1; then
    git -C "$PROJECT_DIR" remote add origin "$GITHUB_REPO"
else
    info "Existing Git remote preserved: $(git -C "$PROJECT_DIR" remote get-url origin)"
fi

git -C "$PROJECT_DIR" add -A
if ! git -C "$PROJECT_DIR" diff --cached --quiet; then
    git -C "$PROJECT_DIR" -c user.name="${GIT_AUTHOR_NAME:-Farson Linux}" \
        -c user.email="${GIT_AUTHOR_EMAIL:-farsonyusuf@gmail.com}" \
        commit -m "Set up Farson Linux Debian live-build project"
else
    info "No new Git changes to commit."
fi

printf '\n'
info "Setup completed. Project files are in: $PROJECT_DIR"
info "Log file: $LOG_FILE"
info "Next commands:"
printf '  cd "%s/build/terminal"\n' "$PROJECT_DIR"
printf '  sudo lb build\n'
printf '  cd "%s/build/desktop"\n' "$PROJECT_DIR"
printf '  sudo lb build\n'

if [[ -f "$PROJECT_DIR/branding/farson-logo.png" ]]; then
    info "Farson logo is present and included in the desktop image configuration."
else
    warn "No logo found. Add branding/farson-logo.png and rerun this script."
fi

if [[ -t 0 ]]; then
    printf '\n'
    read -r -p "Push the committed project to GitHub now? [y/N] " answer
    case "$answer" in
        y|Y|yes|YES)
            info "Pushing main to origin..."
            if git -C "$PROJECT_DIR" push -u origin main; then
                info "GitHub push completed."
            else
                error "Git push failed. Check repository existence, remote URL, and GitHub authentication."
                error "Your local commit is safe. Retry with: git -C \"$PROJECT_DIR\" push -u origin main"
                exit 1
            fi
            ;;
        *)
            info "Skipped GitHub push. Later run: git -C \"$PROJECT_DIR\" push -u origin main"
            ;;
    esac
else
    info "Non-interactive run: skipped GitHub push. Push manually when ready."
fi

info "Farson Linux setup finished successfully."
