#!/usr/bin/env bash
# Builds dist/desktop-pet-<version>-linux-x86_64.tar.gz: the exported app, its icon, a
# launcher entry and an installer. Needs Godot and its export templates.
#   GODOT=/path/to/godot tools/package.sh [version]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
VERSION="${1:-$(git describe --tags --always 2>/dev/null || echo dev)}"
NAME="desktop-pet-${VERSION}-linux-x86_64"
STAGE="dist/$NAME"

rm -rf build "$STAGE"
mkdir -p build "$STAGE"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Linux" build/desktop-pet.x86_64
test -x build/desktop-pet.x86_64

cp build/desktop-pet.x86_64 "$STAGE/desktop-pet"
"$GODOT" --headless --path . -s tools/icon_png.gd -- "$PWD/$STAGE/desktop-pet.png" 256
cp packaging/install.sh "$STAGE/install.sh"
cp tools/get_voice.sh "$STAGE/get_voice.sh"
cp LICENSE "$STAGE/" 2>/dev/null || true
cat > "$STAGE/README.txt" <<TXT
Desktop Pet ${VERSION}

  ./install.sh              install for you (~/.local), with a launcher entry
  ./install.sh --uninstall  remove it again
  ./desktop-pet             or just run it from here
  ./get_voice.sh            optional: set up talking and listening (Piper + whisper.cpp)

It chats through Ollama (https://ollama.com) running on this computer; set OLLAMA_HOST
if yours isn't on 127.0.0.1:11434. Optional extras it uses when present: pdftotext
(reading PDFs), notify-send and canberra-gtk-play (reminders), xprop and xwininfo
(sitting on windows).
TXT
chmod +x "$STAGE/desktop-pet" "$STAGE/install.sh" "$STAGE/get_voice.sh"
tar -C dist -czf "dist/$NAME.tar.gz" "$NAME"
echo "dist/$NAME.tar.gz"
