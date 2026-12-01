# arch-sway

A ready-made Arch Linux desktop with [sway](https://swaywm.org): windows tile themselves side by
side, you drive it with the keyboard (the mouse works too), and everything is dark and matches
(tokyonight night colours). This guide goes from a USB stick to a working desktop in about an hour,
and `install.sh` does the desktop part for you.

What you get: a bar at the top (workspaces, clock, updates, sound, brightness, Bluetooth, Wi-Fi,
battery), an app launcher, notifications, a lock screen, a night light, clipboard history, a file
search, screenshots, Firefox, LibreOffice, a file manager, and a viewer for pictures and PDFs.

**What you need:** a USB stick of 2 GB or more (it gets erased), internet (a cable or your phone's
USB tethering are the easiest; Wi-Fi works too) and an hour.
**The computer's disk is erased completely.** To try it first without touching anything, use a
virtual machine (section 0).

---

## 0. Try it in a virtual machine first (optional)

Do sections 1 to 5 inside the virtual machine instead of on the computer: the "disk" archinstall
erases is the virtual one, and the ISO goes in the virtual CD drive instead of a USB stick.

- **VirtualBox** (Windows, macOS, Linux): New → type *Linux*, version *Arch Linux (64-bit)*, 4 GB
  of memory, 2 CPUs, a 30 GB disk. Then in Settings:
  - *System → Motherboard*: **Enable EFI**
  - *Display → Screen*: graphics controller **VMSVGA**, 128 MB, **Enable 3D Acceleration**
  - *Storage*: the Arch ISO in the optical drive
- **virt-manager** (Linux): before installing, tick *Customize configuration*: firmware **UEFI**,
  video **Virtio** with *3D acceleration*, and in *Display Spice* listen type *None* with *OpenGL*.

Click inside the window so the keys (the Windows key too) go to the virtual machine.

## 1. Prepare the USB stick and the BIOS

1. Download the ISO from <https://archlinux.org/download/> (any mirror near you).
2. Write it to the stick:
   - Windows: [Rufus](https://rufus.ie), and pick **DD image mode** when it asks.
   - Linux: `lsblk` to find the stick (e.g. `/dev/sdb`, **not** a partition like `sdb1`), then
     `sudo dd if=archlinux-x86_64.iso of=/dev/sdX bs=4M status=progress oflag=sync`
3. In the BIOS setup (a key at power-on: F2, F1, Del or Esc depending on the brand):
   **Secure Boot: Disabled**, and boot mode **UEFI**. Save and exit.
4. With the stick plugged in, open the boot menu (F12, F11, F8 or Esc depending on the brand),
   pick the USB stick, and in the Arch menu *Arch Linux install medium*.

## 2. In the live USB

You land in a text console as root.

```bash
loadkeys es                              # only if your keyboard is not US (es = Spanish)
cat /sys/firmware/efi/fw_platform_size   # must print 64 (UEFI). If the file is missing: section 1.3

# Wi-Fi (skip it with a cable or phone tethering)
iwctl
  device list                            # usually wlan0
  station wlan0 scan
  station wlan0 get-networks
  station wlan0 connect "NETWORK-NAME"   # asks for the password
  exit

ping -c 3 archlinux.org                  # Ctrl+c stops it
```

## 3. archinstall

```bash
archinstall
```

Go through the menu in this order (names can change a little between archinstall versions):

| Menu entry | Choose |
|---|---|
| Archinstall language | English |
| Locales | keyboard layout: **yours** (`es` for a Spanish keyboard, `us`...; the desktop uses the same one), locale `en_US.UTF-8` or `es_ES.UTF-8` |
| Mirrors | your country |
| Disk configuration | *Use a best-effort default partition layout* → the internal disk (**not** the USB stick) → **ext4** → separate `/home`: **no** |
| Disk encryption | on a laptop, yes: type **LUKS**, a passphrase (asked at every boot), select the **root** partition. In a virtual machine, skip it |
| Swap | **zram: yes** |
| Bootloader | **systemd-boot** |
| Hostname | any name for the computer |
| Root password | leave it empty (root stays locked; you use `sudo`) |
| User account | add your user, **superuser: yes** |
| Profile | **Minimal**. Not *Desktop*: `install.sh` installs sway |
| Audio | **Pipewire** |
| Kernels | `linux` (adding `linux-lts` too gives you a spare in the boot menu if an update breaks) |
| Network configuration | **Use NetworkManager** |
| Additional packages | `git` |
| Timezone | yours, automatic time sync: yes |

Pick **Install** and confirm. When it finishes, say **no** to chroot, type `reboot` and pull the
stick out while the screen goes black.

## 4. First boot: install the desktop

Log in with your user on the text console. Then:

```bash
nmcli device wifi connect "NETWORK-NAME" --ask   # Wi-Fi only; cable and tethering connect by themselves
git clone https://github.com/NainIglesias/arch-sway ~/arch-sway
cd ~/arch-sway
./install.sh
```

`install.sh` asks for your password once (for `sudo`), then:
- installs the packages in `packages.txt` (sway, Firefox, LibreOffice... a few minutes), and the
  video drivers for your graphics card;
- turns on Bluetooth, battery saving on a laptop (`tlp`), and the timers that keep the disk tidy;
- links the configs into `~/.config` and `~/.bash_profile` (any file it replaces is kept as
  `*.bak.<date>`), and writes your own settings file with your keyboard layout (section 6).

Firefox and LibreOffice come in Spanish: for another language, change the last lines of
`packages.txt` before running it.

Then `reboot` and log in on the first console: **sway starts by itself**. Keep the `~/arch-sway`
folder where it is: the configs in `~/.config` point into it.

`./install.sh --check` says what is in place and what is missing; run it whenever in doubt.

## 5. First steps

`Super` is the Windows key.

- `Super+Enter`: a terminal. `Super+d`: the app launcher (type `firefox`, Enter).
- `Super+/`: every key, searchable. The full list is the [Keys](#keys) table below.
- Open two terminals: they share the screen. `Super+arrows` moves between them, `Super+Shift+arrows`
  moves the window. `Super+Shift+q` closes it.
- `Super+1`, `Super+2`...: workspaces, like separate desktops. Firefox opens on 2, LibreOffice on 3.
- Wi-Fi: click the network in the bar. Bluetooth: click its icon. Sound: right click on the volume.
- `Super+Shift+e`: suspend, power off, reboot or log out.

In Firefox, set Settings → General → Website appearance to *System theme* if it stays light.

## 6. Your own settings

`~/.config/sway/config.d/local.conf` is yours: `install.sh` writes it once (with your keyboard
layout) and never touches it again, and sway reads it after its own config, so anything there wins.
The keyboard layout, your own wallpaper and a second monitor are already in it as examples.
`Super+Shift+c` reloads sway after a change.

To change something else (keys, bar, colours), edit the file in `~/arch-sway` (the configs are
links into it) and `Super+Shift+c`. Then `git pull` may complain about your changes when the repo
gets new ones; a fork on GitHub, cloned instead of this one, keeps them safe in your own repo.

## 7. Keeping it up to date

- The system: when the bar shows `󰏔` and a number, click it (it runs `sudo pacman -Syu`). Read
  <https://archlinux.org/news/> first, about once a week. If a kernel was upgraded (a yellow edge),
  reboot afterwards.
- This desktop: `cd ~/arch-sway && git pull && ./install.sh`.

## NVIDIA

With an Intel or AMD graphics card everything just works. With **NVIDIA**:
- A laptop with Intel or AMD *and* NVIDIA: the desktop runs on the Intel/AMD one. Nothing to do.
- Only NVIDIA: the open driver (nouveau) that comes with mesa is enough to try the desktop, but it
  is slow. For the full speed, install NVIDIA's own driver (see
  <https://wiki.archlinux.org/title/NVIDIA>; for cards from 2018 on it is `nvidia-open`) and reboot.
  sway then starts with `--unsupported-gpu` (`bash_profile` adds it): it works, but sway's
  developers do not support it, so small glitches can happen.

## When something goes wrong

| Problem | Fix |
|---|---|
| The USB stick does not boot | Secure Boot is still on, or the stick was written in ISO mode instead of DD (Rufus) |
| No Wi-Fi in the live USB | `rfkill unblock all`, then `iwctl` again. Or the phone: USB tethering shows up as a cable and just works |
| The LUKS passphrase is "wrong" | the keyboard at boot is the one picked in archinstall; type the passphrase as on that layout |
| After logging in, sway does not start | it only starts on the first console (`Ctrl+Alt+F1`). Run `sway` by hand to see the error; `sway --validate` finds config mistakes |
| Black screen, or sway closes at once | `Ctrl+Alt+F2`, log in, read `~/.local/state/sway/sway.log` (the end). `sway.log.old` is the session before |
| A key does nothing, a bar item vanished | the same log: sway, the bar and everything they start write there. `Super+Shift+c` and look again at its end |
| The keyboard types the wrong letters | the layout in `~/.config/sway/config.d/local.conf`, then `Super+Shift+c` |
| No mouse pointer in the virtual machine | turn on 3D acceleration (section 0) and reboot it |
| No sound | `wpctl status` shows the devices; right click the volume to pick another output; reboot after the first install |
| The lock screen turned red and takes nothing | the lock screen crashed; sway keeps the screen locked. `Ctrl+Alt+F2`, log in, `swaymsg -s /run/user/$(id -u)/sway-ipc.*.sock exec swaylock`, then `Ctrl+Alt+F1` and unlock |
| It does not boot after an update | pick `linux-lts` in the boot menu if you installed it (hold `Space` at power-on if the menu does not show), then `sudo pacman -Syu` again |

## Keys

`Super` is the Windows key.

| Keys | Action |
|---|---|
| `Super+Enter` | terminal (foot) |
| `Super+grave` | drop-down terminal (grave is the key left of 1, `º` on a Spanish keyboard): drops over any workspace, the same key hides it and its shell keeps going while hidden |
| `Super+d` | launcher (fuzzel): type part of an app's name, Enter |
| `Super+/` | this table, searchable (it comes from this README) |
| `Super+m` | btop in a floating window: CPU, memory, disks, network and processes; `q` closes it |
| `Super+o` | find a file or folder in your home: type part of its name, or an extension like `.pdf`; arrows move, `Enter` opens it, `Alt+Enter` opens its folder, `Ctrl+y` copies the path |
| `Super+n` | do not disturb: notifications wait hidden (the bell in the bar, crossed out, says how many) and when you press it again you get one card listing them |
| `Super+Shift+v` | clipboard history (the last 100 copies, text and pictures): pick one and it is on the clipboard again, ready for `Ctrl+v`; locking the screen wipes it |
| `Super+Shift+q` | close the window |
| `Super+h/j/k/l` or arrows | focus another window; with `Shift`, move the window |
| `Super+1…0` | workspace 1–10 (1 terminal · 2 browser · 3 documents); with `Shift`, send the window there |
| `Super+Tab` | back to the previous workspace |
| `Super+f` | fullscreen |
| `Super+b` / `Super+v` | the next window splits horizontally / vertically |
| `Super+w` / `Super+s` / `Super+e` | tabbed / stacked / split layout |
| `Super+Shift+space` | float or tile the window (drag it with `Super` + left mouse button, resize with the right one) |
| `Super+space` | focus between the floating windows and the tiled ones |
| `Super+a` | focus the parent container (then a move or a layout key acts on the whole group) |
| `Super+r` | resize mode (hjkl or arrows, `Esc` leaves) |
| `Super+-` / `Super+Shift+-` | show the scratchpad / send the window to it (a hidden drawer for windows) |
| `Super+Escape` | lock the screen |
| `Super+Shift+c` / `Super+Shift+e` | reload sway / suspend, power off, reboot or log out |
| `Print` / `Shift+Print` | screenshot of a region to the clipboard / to `~/Pictures`; `Esc` cancels |
| Fn volume, mic and brightness keys | work, even on the lock screen |

## The bar

From left to right: the workspaces, the clock (hover it for a calendar), then:
- `󰏔 N`: packages to upgrade (checked every hour); click to upgrade. Hidden when there are none.
- The coffee cup: click to keep the screen awake for a film or a call (2 hours at most). Normally it
  locks after 5 idle minutes and turns the screen off after 10; closing the lid always locks.
- The moon: night light, a warmer screen from 20:00 to 08:00. Click it for the tone and the hours,
  right click to turn it off or on.
- The bell: do not disturb (`Super+n`).
- Volume (click mutes, right click picks the device), brightness (scroll on it), Bluetooth, network
  and battery (hover it for the time left). A laptop-less computer has no brightness or battery.

Low battery: a warning at 20%, a red one at 10%, and at 5% it suspends so nothing is lost.

## Layout

- `install.sh`: packages, video drivers, services, links, your `local.conf`, and the default apps
  (pictures in imv, PDFs in zathura, text in Mousepad, folders in Thunar) (`--check`, `--links`).
- `packages.txt`: the pacman packages, grouped and commented.
- `sway/`, `waybar/`, `mako/` (notifications), `fuzzel/` (launcher), `foot/` (terminal),
  `hyprlock/` (lock screen), `bash_profile` (starts sway on the first console): linked into
  `~/.config` and `~`.
- `wallpaper/`: `night.png`, drawn by `make-night.py` (`python3 make-night.py` draws it again after
  a change; it needs `librsvg`).

## License

[MIT](LICENSE): use it, change it and share it freely; it comes with no warranty.
