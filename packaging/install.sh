#!/usr/bin/env bash
# Installs Desktop Pet for the current user: the app in ~/.local/share/desktop-pet, a
# command in ~/.local/bin, and a launcher entry. ./install.sh --uninstall removes them
# (your chats and settings in ~/.local/share/godot/app_userdata stay unless you delete them).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
APP="$DATA/desktop-pet"
BIN="$HOME/.local/bin/desktop-pet"
ENTRY="$DATA/applications/desktop-pet.desktop"
ICON="$DATA/icons/hicolor/256x256/apps/desktop-pet.png"

if [[ "${1:-}" == "--uninstall" ]]; then
	rm -rf "$APP" "$BIN" "$ENTRY" "$ICON"
	rm -f "${XDG_CONFIG_HOME:-$HOME/.config}/autostart/desktop-pet.desktop"
	echo "Desktop Pet removed."
	exit 0
fi

mkdir -p "$APP" "$(dirname "$BIN")" "$(dirname "$ENTRY")" "$(dirname "$ICON")"
install -m 755 "$HERE/desktop-pet" "$APP/desktop-pet"
install -m 644 "$HERE/desktop-pet.png" "$ICON"
ln -sf "$APP/desktop-pet" "$BIN"
cat > "$ENTRY" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Desktop Pet
Comment=A desktop pet that chats through a local AI model
Exec=$APP/desktop-pet
Icon=desktop-pet
Terminal=false
Categories=Utility;
StartupWMClass=Desktop Pet
DESKTOP
command -v update-desktop-database >/dev/null && update-desktop-database "$DATA/applications" >/dev/null 2>&1 || true
echo "Desktop Pet installed. Find it in your apps, or run: desktop-pet"
