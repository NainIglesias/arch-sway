# arch-sway

Public, generic Arch Linux + sway desktop for anyone (made for a friend starting on Linux), from the
USB stick to the desktop. It is the shareable sibling of the private `arch-l480`: same look and
desktop scripts, none of its personal or laptop-specific parts. README.md is the install guide,
written for a Linux beginner: keep it in step with any change (packages, services, keys table, which
`sway/keys` reads for Super+/).

- Nothing personal, ever: no devenv, mise, tmux, notes, reminders, Google, Claude, Bitwarden, no
  names or private repos. The only GitHub reference is this repo's clone URL. When porting something
  from arch-l480, strip those parts first.
- Hardware-neutral: Intel, AMD, NVIDIA (nouveau or `--unsupported-gpu`) and virtual machines.
  Anything that needs a given machine is detected and skipped when absent (battery, GPU vendor).
- `install.sh` must stay idempotent and prompt-free when nothing is missing (no sudo then), and
  exit 0 on any OS other than Arch. Links use the `*.bak.DATE` backup pattern. The user's own
  settings live in `~/.config/sway/config.d/local.conf`, written once and never overwritten.
  Sourcing it only loads the functions (handy for testing `link_all` with a fake `HOME`).
- Colours: tokyonight night (`#1a1b26` bg, `#c0caf5` fg, `#7aa2f7` blue, `#bb9af7` purple,
  `#f7768e` red).
- Everything in English (code, comments, README, commits).

## Verification
- `shellcheck -x install.sh sway/{lock,find,clipboard,keys,network,screenshot} waybar/{updates,awake,nightlight,dnd} && shellcheck -s bash bash_profile`
- `sway --validate -c sway/config`
- Fake-HOME link test: `HOME=$(mktemp -d) bash -c 'source ./install.sh; link_all; link_all'`
  (the second run must print nothing).
- On Arch: `./install.sh --check`. The real test is a fresh archinstall in a VM (README section 0).
