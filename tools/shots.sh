#!/usr/bin/env bash
# Renders README screenshots / mood previews without stealing keyboard focus:
# a temporary override.cfg makes the window unfocusable while the shots run.
#   tools/shots.sh                       # README images
#   tools/shots.sh out_dir mood1 mood2   # one PNG per --mood
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-$HOME/Downloads/Godot_v4.7.2-stable_linux.x86_64}
printf '[display]\nwindow/size/no_focus=true\n' > override.cfg
trap 'rm -f override.cfg' EXIT
shot() { timeout 30 "$GODOT" --path . -- "$@" --wait=1.6 2>&1 | grep -E "saved|ERROR|SCRIPT" || true; }
if [ $# -eq 0 ]; then
  shot --demo --shot=docs/images/chat.png
  shot --shot=docs/images/hello.png
  shot --mood=sleep --shot=docs/images/sleep.png
else
  out=$1; shift
  for m in "$@"; do shot --mood="${m%%:*}" ${m#*:} --shot="$out/${m%%:*}.png"; done
fi
