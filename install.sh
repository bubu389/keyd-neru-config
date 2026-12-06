#!/usr/bin/env bash
# Set up keyd (Caps layer) + neru (keyboard mouse) on a new Ubuntu/Debian GNOME machine.
# Usage: ./install.sh   (run from the repo folder, as your normal user; uses sudo)
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"

echo "==> Installing packages (keyd, neru runtime libraries)"
sudo apt-get update -qq
sudo apt-get install -y keyd tesseract-ocr tesseract-ocr-eng fonts-dejavu-core curl unzip

echo "==> keyd config"
sudo mkdir -p /etc/keyd
[ -f /etc/keyd/default.conf ] && sudo cp /etc/keyd/default.conf "/etc/keyd/default.conf.bak-$STAMP"
sudo install -m644 "$REPO/keyd/default.conf" /etc/keyd/default.conf
# keyd must grab the keyboard before neru; this drop-in stops/starts neru around every keyd (re)start
sudo mkdir -p /etc/systemd/system/keyd.service.d
sed "s/__USER__@/$USER@/g" "$REPO/systemd/keyd-neru-order.conf" | sudo tee /etc/systemd/system/keyd.service.d/neru-order.conf >/dev/null
sudo systemctl daemon-reload
sudo systemctl enable keyd
sudo systemctl restart keyd

echo "==> /dev/uinput permission + input group (needed by neru on Wayland)"
sudo install -m644 "$REPO/udev/99-neru-uinput.rules" /etc/udev/rules.d/99-neru-uinput.rules
sudo udevadm control --reload
sudo udevadm trigger --subsystem-match=misc --sysname-match=uinput || true
NEED_RELOGIN=0
if ! id -nG "$USER" | tr ' ' '\n' | grep -qx input; then
  sudo usermod -aG input "$USER"
  NEED_RELOGIN=1
fi

echo "==> neru (latest release, checksum verified)"
case "$(uname -m)" in
  x86_64) ARCH=amd64 ;;
  aarch64|arm64) ARCH=arm64 ;;
  *) echo "Unsupported architecture: $(uname -m)"; exit 1 ;;
esac
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
BASE="https://github.com/y3owk1n/neru/releases/latest/download"
curl -fsSL -o "$TMP/neru-linux-$ARCH.zip" "$BASE/neru-linux-$ARCH.zip"
curl -fsSL -o "$TMP/neru-linux-$ARCH.zip.sha256" "$BASE/neru-linux-$ARCH.zip.sha256"
(cd "$TMP" && sha256sum -c "neru-linux-$ARCH.zip.sha256")
unzip -q -o "$TMP/neru-linux-$ARCH.zip" -d "$TMP/x"
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/man/man1"
install -m755 "$TMP/x/bin/neru" "$HOME/.local/bin/neru"
cp "$TMP/x/share/man/man1/"* "$HOME/.local/share/man/man1/" 2>/dev/null || true

echo "==> neru config (symlinked to this repo, so edits here are tracked)"
mkdir -p "$HOME/.config/neru"
if [ -e "$HOME/.config/neru/config.toml" ] && [ ! -L "$HOME/.config/neru/config.toml" ]; then
  mv "$HOME/.config/neru/config.toml" "$HOME/.config/neru/config.toml.bak-$STAMP"
fi
ln -sfn "$REPO/neru/config.toml" "$HOME/.config/neru/config.toml"
chmod +x "$REPO/neru/keyd-drag.sh"
ln -sfn "$REPO/neru/keyd-drag.sh" "$HOME/.config/neru/keyd-drag.sh"
# neru's mouse-mode hooks talk to keyd (hold Shift+L to drag) through its socket
getent group keyd >/dev/null && sudo usermod -aG keyd "$USER"
"$HOME/.local/bin/neru" config validate | head -1

echo "==> GNOME settings"
# Caps Lock can never lock, even if keyd misses the key (keyd still uses Caps as its layer key)
opts="$(gsettings get org.gnome.desktop.input-sources xkb-options)"
case "$opts" in *caps:none*) ;; *)
  if [ "$opts" = "@as []" ] || [ "$opts" = "[]" ]; then new="['caps:none']"; else new="${opts%]}, 'caps:none']"; fi
  gsettings set org.gnome.desktop.input-sources xkb-options "$new" ;;
esac
# Screen reader off and its shortcut cleared; Orca removed so it can't be toggled by accident
gsettings set org.gnome.desktop.a11y.applications screen-reader-enabled false || true
gsettings set org.gnome.settings-daemon.plugins.media-keys screenreader "[]" || true
pkill -x orca || true
sudo apt-get remove -y orca || true
# Keep apps exposing their accessibility tree (helps neru's axtree hints)
gsettings set org.gnome.desktop.interface toolkit-accessibility true || true

echo "==> neru user service"
"$HOME/.local/bin/neru" services install || true

echo
echo "Done."
if [ "$NEED_RELOGIN" = 1 ]; then
  echo "You were added to the 'input' group: LOG OUT AND BACK IN, then run: systemctl --user restart neru"
fi
echo "First time on GNOME: log out/in once so the neru GNOME Shell extension loads,"
echo "and approve the screen-sharing / remote-desktop prompts the first time you press Caps+X."
echo "Check health with: neru doctor"
