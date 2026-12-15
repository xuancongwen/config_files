#!/usr/bin/env bash
# Replicate my Omarchy desktop on a fresh install.
#
#   ./install.sh            interactive: asks before each optional step
#   ./install.sh --yes      accept every optional step
#   ./install.sh --dry-run  print what would happen, change nothing
#
# Safe to re-run. Any existing file that differs from the repo copy is backed up
# as <file>.bak.<timestamp> before being replaced.

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
YES=0
DRY=0
for arg in "$@"; do
  case "$arg" in
  -y | --yes) YES=1 ;;
  -n | --dry-run) DRY=1 ;;
  -h | --help)
    sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  *) echo "Unknown option: $arg" >&2; exit 1 ;;
  esac
done

STAMP=$(date +%s)

say() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
run() {
  printf '  + %s\n' "$*"
  ((DRY)) || "$@"
}
ask() {
  ((YES)) && return 0
  ((DRY)) && return 0
  local reply
  read -rp "  $1 [y/N] " reply
  [[ $reply == [yY]* ]]
}
pkgs_in() { grep -v -E '^\s*(#|$)' "$1" | tr '\n' ' '; }

if ! command -v omarchy >/dev/null 2>&1; then
  echo "This script targets Omarchy (https://omarchy.org). 'omarchy' was not found." >&2
  exit 1
fi

# ---------------------------------------------------------------------------
say "Software choices: Ghostty terminal, Brave browser, Neovim editor"

if omarchy pkg missing ghostty; then
  run omarchy install terminal ghostty
fi
run omarchy default terminal ghostty

if omarchy pkg missing brave-bin; then
  run omarchy install browser brave
fi
run omarchy default browser brave

run omarchy default editor nvim
# Default coding agent (claude) is set by home/.config/omarchy/defaults/agent below.

# ---------------------------------------------------------------------------
say "Packages"

for list in "$REPO"/packages/*.txt; do
  group=$(basename "$list" .txt)
  pkgs=$(pkgs_in "$list")
  [[ -z $pkgs ]] && continue
  if ask "Install '$group': $pkgs?"; then
    if [[ $group == aur ]]; then
      # shellcheck disable=SC2086
      run omarchy pkg aur add $pkgs || echo "  ! some AUR packages failed; continuing"
    else
      # shellcheck disable=SC2086
      run omarchy pkg add $pkgs || echo "  ! some packages failed; continuing"
    fi
  fi
done

# ---------------------------------------------------------------------------
say "Services and apps installed through Omarchy"

if omarchy pkg missing steam && ask "Install Steam (with GPU-appropriate lib32 drivers)?"; then
  run omarchy install gaming steam
fi
if omarchy pkg missing dropbox && ask "Install Dropbox (adds bar widget)?"; then
  run omarchy install service dropbox
fi
if omarchy pkg missing tailscale && ask "Install Tailscale (needs sudo, opens login)?"; then
  run omarchy install service tailscale
fi
# Omamail is a standalone app since 0.13 (Super+M opens it); the plugin is only
# its bar envelope. The app installs into ~/.local and updates itself.
if [[ ! -x ~/.local/share/omamail/Omamail/Omamail ]] && ask "Install the Omamail mail app (Super+M)?"; then
  run omarchy pkg add webkitgtk-6.0
  run sh -c 'curl -fsSL https://huacnlee.github.io/omamail/install.sh | sh'
  echo "  Then in Omamail: Settings > Default mail client > Set as default (mailto links, Super+Shift+E)."
fi
if [[ ! -d ~/.config/omarchy/plugins/omamail ]] && ask "Install the Omamail bar plugin?"; then
  run omarchy plugin add https://github.com/huacnlee/omamail.git --enable --yes
fi

# ---------------------------------------------------------------------------
# Device-specific fixes. Each matches only its device, so it is harmless on a
# machine without it, but it writes outside $HOME and needs sudo.
say "Device-specific fixes"

# Mvsilicon PUPGSIS T12 (XLR mic + audio out interface, behind the KVM): its
# USB volume control misreports its range, so Linux leaves the hardware level
# at 0 and playback is silent. The udev rule raises it to full on every
# connect; the WirePlumber rule (home/.config/wireplumber/...) keeps PipeWire
# on software volume so it never lowers it again.
pupgsis_rule=etc/udev/rules.d/90-pupgsis-t12-volume.rules
if ! cmp -s "$REPO/system/$pupgsis_rule" "/$pupgsis_rule" &&
  ask "Install the PUPGSIS T12 audio interface volume fix (udev rule, needs sudo)?"; then
  run sudo install -m 0644 "$REPO/system/$pupgsis_rule" "/$pupgsis_rule"
  run sudo udevadm control --reload
  run sudo udevadm trigger --action=add --subsystem-match=sound
fi

# HKC G2741L monitor: its EDID 1.3 hides the FreeSync range from the Linux AMD
# driver over DisplayPort, so VRR never turns on. Load a corrected EDID
# (EDID 1.4, range limits only, continuous frequency, 10-bit DisplayPort) at
# boot on whichever port the monitor is plugged into. Undo:
#   sudo omarchy-boot-cmdline unset edid && sudo omarchy-boot-rebuild
hkc_edid=usr/lib/firmware/edid/hkc-g2741l-freesync.bin
hkc_port=""
for edid in /sys/class/drm/card*-*/edid; do
  if grep -a -q G2741L "$edid" 2>/dev/null; then
    hkc_port=$(basename "$(dirname "$edid")")
    hkc_port=${hkc_port#card*-}
    break
  fi
done
if [[ -n $hkc_port ]] && ! cmp -s "$REPO/system/$hkc_edid" "/$hkc_edid" &&
  ask "Install the HKC G2741L FreeSync EDID fix on $hkc_port (boot setting, needs sudo)?"; then
  run sudo install -D -m 0644 "$REPO/system/$hkc_edid" "/$hkc_edid"
  run sudo install -D -m 0644 "$REPO/system/etc/mkinitcpio.conf.d/edid-hkc-g2741l.conf" \
    /etc/mkinitcpio.conf.d/edid-hkc-g2741l.conf
  run sudo omarchy-boot-cmdline set edid "drm.edid_firmware=$hkc_port:edid/hkc-g2741l-freesync.bin"
  run sudo omarchy-boot-rebuild
fi

# ---------------------------------------------------------------------------
# Dotfiles go in after the installers above, which may write their own
# default configs (ghostty, shell.json).
say "Config files"

while IFS= read -r -d '' src; do
  rel=${src#"$REPO/home/"}
  dest="$HOME/$rel"
  if [[ -f $dest ]] && cmp -s "$src" "$dest"; then
    continue
  fi
  if [[ -e $dest || -L $dest ]]; then
    run mv "$dest" "$dest.bak.$STAMP"
  fi
  run mkdir -p "$(dirname "$dest")"
  run cp -p "$src" "$dest"
done < <(find "$REPO/home" -type f -print0)

hook='[[ -f ~/.config/bash/personal.bash ]] && source ~/.config/bash/personal.bash'
if ! grep -qF "$hook" ~/.bashrc 2>/dev/null; then
  printf '  + append personal.bash hook to ~/.bashrc\n'
  ((DRY)) || printf '\n# Personal customizations from config_files\n%s\n' "$hook" >>~/.bashrc
fi

# ---------------------------------------------------------------------------
say "Look and feel: Ethereal theme, meadow background"

run omarchy theme set ethereal
bg="$(omarchy theme dir ethereal 2>/dev/null)/backgrounds/2-meadow.jpg"
if [[ -f $bg ]]; then
  run omarchy theme bg set "$bg"
fi

# ---------------------------------------------------------------------------
if command -v mise >/dev/null 2>&1 && ask "Install mise tools (node, rust, bun, gh, claude, codex, gemini, pi)?"; then
  run mise install
fi

# ---------------------------------------------------------------------------
say "Reloading"
if [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
  run hyprctl reload
  ((DRY)) || hyprctl configerrors
  run omarchy restart terminal || true
fi

say "Done. Log out and back in to pick up every change."
