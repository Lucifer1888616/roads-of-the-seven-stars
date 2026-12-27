#!/bin/sh
# Records the trailer from the real game and lays the score over it.
# Needs xvfb-run and ffmpeg. Output: marketing/trailer.mp4 (1920x1080, 60 fps).
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
WORK="$(mktemp -d)"
"$GODOT" --headless --path . --import >/dev/null 2>&1
xvfb-run -a -s "-screen 0 1280x896x24" "$GODOT" --rendering-driver opengl3 --fixed-fps 60 \
	--write-movie "$WORK/f.png" --path . res://tests/trailer.tscn -- "$WORK"
python3 tools/trailer_mix.py "$WORK" marketing/trailer.mp4
rm -rf "$WORK"
