#!/bin/sh
# Imports, tests and builds standalone Linux, Windows and macOS downloads into build/release/.
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
VERSION=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
NAME="min-hapi-roads-$VERSION"
"$GODOT" --headless --path . --import
[ "$1" = "--no-test" ] || "$GODOT" --headless --fixed-fps 60 --path . res://tests/test.tscn
rm -rf build/linux build/windows build/macos build/release
mkdir -p build/linux build/windows build/macos build/release
"$GODOT" --headless --path . --export-release Linux build/linux/min-hapi-roads.x86_64
"$GODOT" --headless --path . --export-release Windows build/windows/min-hapi-roads.exe
"$GODOT" --headless --path . --export-release macOS build/macos/min-hapi-roads-macos.zip
# Windows: one self-contained .exe, zipped to stay under GitHub's 100 MB file limit.
# Linux: tar keeps the executable bit. macOS: the zipped .app.
cp -r licenses README.md build/windows/
(cd build/windows && python3 -c "import shutil; shutil.make_archive('../release/$NAME-windows-x86_64', 'zip', '.')")
cp -r licenses README.md build/linux/
tar -C build/linux -czf "build/release/$NAME-linux-x86_64.tar.gz" .
cp build/macos/min-hapi-roads-macos.zip "build/release/$NAME-macos-universal.zip"
(cd build/release && sha256sum "$NAME"-* > SHA256SUMS.txt)
ls -l build/release
