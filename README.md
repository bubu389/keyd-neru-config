# keyd + neru config

CapsLock layer ([keyd](https://github.com/rvaiya/keyd)) and keyboard-driven mouse ([neru](https://github.com/y3owk1n/neru)) for Ubuntu GNOME (Wayland).

## Install on a new machine

```bash
git clone https://github.com/bubu389/keyd-neru-config.git ~/keyd-neru-config
cd ~/keyd-neru-config
./install.sh
```

Then log out and back in (needed the first time for the `input` group and neru's GNOME extension).
Your neru config is symlinked to `neru/config.toml` in this repo, so edits can be committed and pushed.
keyd's config is copied to `/etc/keyd/default.conf`. After changing it, re-run `./install.sh` or
`sudo cp keyd/default.conf /etc/keyd/ && sudo systemctl restart keyd` (the drop-in restarts neru in the right order).

## Keys

CapsLock never toggles caps; holding it activates the caps layer.

| Keys | Does |
|---|---|
| Caps + h j k l | ← ↓ ↑ → |
| Caps + p | Screenshot (Print) |
| Caps + 1 … 0, -, = | F1 … F12 |
| Caps + Backspace | Delete |
| Caps + Esc | `~` |
| Caps + Shift + Esc | `` ` `` |
| Caps + x | neru hints |
| Caps + m | neru mouse mode |
| Caps + e | neru scroll mode |

**Mouse mode:** hjkl / wasd / arrows move (hold to glide and accelerate), Shift+arrows move faster,
Shift+L left click; **hold Shift+L to drag** (move with Shift+wasd/hjkl while holding, let go to drop),
`.` right click, `,` middle click, Shift+I / Shift+U press / release left button, Esc exits.

**Hints:** type a label to move the cursor there, then Shift+L / `.` / `,` to click.

**Scroll mode:** j/k/h/l scroll, d/u page, gg top, Shift+G bottom, Esc exits.

## Files

- `keyd/default.conf`: goes to `/etc/keyd/default.conf`
- `neru/config.toml`: symlinked to `~/.config/neru/config.toml`
- `neru/keyd-drag.sh`: neru hooks call it so, only in mouse mode, Shift switches keyd to its `[mdrag]` layer (L = held left button, no Shift sent to apps, so Brave tab drags work)
- `systemd/keyd-neru-order.conf`: keyd drop-in that stops neru before keyd starts and restarts it after (keyd must grab the keyboard first, or Caps stops working)
- `udev/99-neru-uinput.rules`: lets neru use `/dev/uinput` (group `input`)
- `install.sh`: installs everything (Ubuntu/Debian)
