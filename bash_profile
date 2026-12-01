# ~/.bash_profile, managed by arch-sway. Login shells read this instead of ~/.bashrc, so load it,
# then start sway when you log in on the first console (tty1). tty2-6 (Ctrl+Alt+F2...) stay plain
# text consoles, handy if sway ever fails to start.
# shellcheck source=/dev/null
[ -f ~/.bashrc ] && . ~/.bashrc
if [ -z "${WAYLAND_DISPLAY:-}" ] && [ "${XDG_VTNR:-}" = 1 ]; then
  # sway's messages, and those of everything it starts (waybar, the keys' commands), go to
  # ~/.local/state/sway/sway.log; the previous session's log stays as sway.log.old
  log=${XDG_STATE_HOME:-$HOME/.local/state}/sway
  mkdir -p "$log" && [ -f "$log/sway.log" ] && mv -f "$log/sway.log" "$log/sway.log.old"
  flags=()
  # In a virtual machine: the mouse pointer is often invisible without this, and with no 3D
  # acceleration (no render node) the desktop is drawn by the CPU instead of failing to start.
  if systemd-detect-virt --vm --quiet; then
    export WLR_NO_HARDWARE_CURSORS=1
    [ -e /dev/dri/renderD128 ] || export WLR_RENDERER=pixman
  fi
  # NVIDIA's own driver (nvidia or nvidia-open): sway works, but will not start without this flag
  [ -d /sys/module/nvidia ] && flags+=(--unsupported-gpu)
  exec sway "${flags[@]}" >"$log/sway.log" 2>&1
fi
