#!/usr/bin/env bash
# arch-sway: pacman packages, services and config links for the sway desktop. Run it after cloning,
# and again after a `git pull`. Idempotent: with nothing to do it asks for nothing.
#
#   ./install.sh             install packages, enable services, link configs
#   ./install.sh --check     only report what is missing (exit 1 if anything is)
#   ./install.sh --links     only link the configs (no sudo)
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

# <file in this repo>  <where it is linked>
LINKS=(
  "sway/config            $HOME/.config/sway/config"
  "sway/find              $HOME/.config/sway/find"
  "sway/clipboard         $HOME/.config/sway/clipboard"
  "sway/lock              $HOME/.config/sway/lock"
  "sway/keys              $HOME/.config/sway/keys"
  "sway/screenshot        $HOME/.config/sway/screenshot"
  "sway/network           $HOME/.config/sway/network"
  "wallpaper/night.png    $HOME/.config/sway/wallpaper.png"
  "foot/foot.ini          $HOME/.config/foot/foot.ini"
  "hyprlock/hyprlock.conf $HOME/.config/hypr/hyprlock.conf"
  "waybar/config.jsonc    $HOME/.config/waybar/config.jsonc"
  "waybar/style.css       $HOME/.config/waybar/style.css"
  "waybar/updates         $HOME/.config/waybar/updates"
  "waybar/nightlight      $HOME/.config/waybar/nightlight"
  "waybar/dnd             $HOME/.config/waybar/dnd"
  "waybar/awake           $HOME/.config/waybar/awake"
  "mako/config            $HOME/.config/mako/config"
  "fuzzel/fuzzel.ini      $HOME/.config/fuzzel/fuzzel.ini"
  "bash_profile           $HOME/.bash_profile"
)
# Your own sway settings: written once (keyboard layout), then yours. Never linked, never overwritten.
LOCAL_CONF="$HOME/.config/sway/config.d/local.conf"
# systemd units enabled at boot (NetworkManager is enabled by archinstall); tlp only on a laptop.
SERVICES=(bluetooth.service paccache.timer fstrim.timer)
# The app that opens each kind of file (xdg-open: Super+o, thunar, links): "<desktop file> <types...>",
# set with xdg-mime in ~/.config/mimeapps.list (no sudo).
DEFAULT_APPS=(
  "imv.desktop image/png image/jpeg image/gif image/webp image/bmp image/tiff"
  "org.pwmt.zathura.desktop application/pdf"
  "org.xfce.mousepad.desktop text/plain text/markdown"
  "thunar.desktop inode/directory"
)

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m==>\033[0m %s\n' "$*" >&2; }
ok()   { printf '  \033[32mok\033[0m       %s\n' "$*"; }
miss() { printf '  \033[31mmissing\033[0m  %s\n' "$*"; }

has_battery() { compgen -G '/sys/class/power_supply/BAT*' >/dev/null; }
if has_battery; then SERVICES+=(tlp.service); fi

# PCI vendor ids of the graphics cards (class 0x03...): 0x8086 Intel, 0x1002 AMD, 0x10de NVIDIA
gpu_vendors() {
  local dev
  for dev in /sys/bus/pci/devices/*; do
    [[ $(cat "$dev/class" 2>/dev/null) == 0x03* ]] && cat "$dev/vendor"
  done | sort -u
}

# Video drivers on top of mesa: hardware video decoding and Vulkan. NVIDIA gets nothing here: mesa's
# nouveau is enough to try the desktop (README, "NVIDIA").
gpu_packages() {
  local vendor
  for vendor in $(gpu_vendors); do
    case "$vendor" in
      0x8086) printf '%s\n' intel-media-driver vulkan-intel ;;
      0x1002) printf '%s\n' vulkan-radeon ;;
    esac
  done
}

packages() { { sed 's/#.*//' "$ROOT/packages.txt" | xargs -n1; gpu_packages; } | sort -u; }

missing_packages() {
  # pacman -T prints the packages that are not installed (exit 127 when there are some)
  local pkgs
  mapfile -t pkgs < <(packages)
  pacman -T "${pkgs[@]}" || true
}

link_one() {
  local src="$ROOT/$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$src" ]; then
    return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    local backup
    backup="$dst.bak.$(date +%Y%m%d-%H%M%S)"
    mv "$dst" "$backup"
    info "kept the old $(basename "$dst") as $backup"
  fi
  ln -s "$src" "$dst"
  info "linked $dst -> $src"
}

link_all() {
  local entry
  for entry in "${LINKS[@]}"; do
    # shellcheck disable=SC2086  # split "<src> <dst>"
    link_one $entry
  done
}

# The keyboard layout picked in archinstall, as sway names it: the X11 layout if one is set, else
# the console keymap (es, de-latin1, uk...) turned into its X11 name.
keyboard_layout() {
  local layout keymap
  layout=$(localectl status 2>/dev/null | awk -F': *' '/X11 Layout/ { print $2; exit }')
  if [ -z "$layout" ]; then
    keymap=$(localectl status 2>/dev/null | awk -F': *' '/VC Keymap/ { print $2; exit }')
    case "$keymap" in
      "" | n/a) layout=us ;;
      uk*) layout=gb ;;
      *) layout=${keymap%%-*} ;;
    esac
  fi
  echo "${layout:-us}"
}

write_local_conf() {
  [ -e "$LOCAL_CONF" ] && return
  local layout
  layout=$(keyboard_layout)
  mkdir -p "$(dirname "$LOCAL_CONF")"
  cat >"$LOCAL_CONF" <<CONF
# Your own sway settings for this computer. arch-sway's install.sh wrote this file once and never
# touches it again, and sway reads it after its own config, so what you put here wins.
# Super+Shift+c reloads sway after a change. \`man 5 sway\` has everything.

# Keyboard layout: es, us, de, fr, gb, latam... (\`localectl list-x11-keymap-layouts\` lists them all)
input type:keyboard {
    xkb_layout $layout
}

# Your own wallpaper:
# output * bg ~/Pictures/my-wallpaper.jpg fill

# A second monitor to the right of the laptop's (\`swaymsg -t get_outputs\` gives the names):
# output HDMI-A-1 position 1920 0
CONF
  info "your settings: $LOCAL_CONF (keyboard: $layout)"
}

install_packages() {
  local todo
  todo=$(missing_packages)
  if [ -z "$todo" ]; then
    info "packages: all installed"
    return
  fi
  info "installing: $(echo "$todo" | xargs)"
  # shellcheck disable=SC2086
  sudo pacman -S --needed --noconfirm $todo
}

enable_services() {
  local unit
  for unit in "${SERVICES[@]}"; do
    systemctl is-enabled --quiet "$unit" 2>/dev/null && continue
    info "enabling $unit"
    sudo systemctl enable --now "$unit"
  done
}

# the types in DEFAULT_APPS that open with another app (or none), as "<desktop file> <type>" lines
default_apps_missing() {
  local entry app types type
  for entry in "${DEFAULT_APPS[@]}"; do
    read -r app types <<<"$entry"
    for type in $types; do
      [ "$(xdg-mime query default "$type" 2>/dev/null)" = "$app" ] || echo "$app $type"
    done
  done
}

set_default_apps() {
  local app type
  while read -r app type; do
    [ -n "$app" ] || continue
    info "$type opens with $app"
    xdg-mime default "$app" "$type"
  done < <(default_apps_missing)
}

check() {
  local bad=0 todo unit entry src dst
  todo=$(missing_packages)
  if [ -z "$todo" ]; then ok "packages ($(packages | wc -l))"; else miss "packages: $(echo "$todo" | xargs)"; bad=1; fi
  for unit in "${SERVICES[@]}"; do
    if systemctl is-enabled --quiet "$unit" 2>/dev/null; then ok "$unit"; else miss "$unit (not enabled)"; bad=1; fi
  done
  if [ -e "$LOCAL_CONF" ]; then ok "$LOCAL_CONF (your settings)"; else miss "$LOCAL_CONF (your settings)"; bad=1; fi
  todo=$(default_apps_missing)
  if [ -z "$todo" ]; then ok "default apps"; else miss "default apps: $(echo "$todo" | awk '{print $2}' | xargs)"; bad=1; fi
  for entry in "${LINKS[@]}"; do
    read -r src dst <<<"$entry"
    if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$ROOT/$src" ]; then ok "$dst"; else miss "$dst (not linked)"; bad=1; fi
  done
  return "$bad"
}

main() {
  if ! grep -qx 'ID=arch' /etc/os-release 2>/dev/null; then
    info "arch-sway: not Arch Linux, nothing to do"
    exit 0
  fi
  case "${1:-}" in
    --check) check; exit ;;
    --links) link_all; exit ;;
    "") ;;
    *) echo "usage: $0 [--check | --links]" >&2; exit 2 ;;
  esac
  install_packages
  enable_services
  xdg-user-dirs-update
  link_all
  write_local_conf
  set_default_apps
  if gpu_vendors | grep -qx 0x10de; then
    warn "NVIDIA card found: the README's \"NVIDIA\" section says what to expect"
  fi
  info "done. Log out (or reboot) and log in on the first console: sway starts by itself."
}

# sourcing it (tests) only loads the functions
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main "$@"; fi
