#!/bin/sh
# Imports, tests, exports and packages Linux and Windows builds into build/.
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
VERSION=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
"$GODOT" --headless --path . --import
[ "$1" = "--no-test" ] || "$GODOT" --headless --fixed-fps 60 --path . res://tests/test.tscn
rm -rf build/linux build/windows
mkdir -p build/linux build/windows
"$GODOT" --headless --path . --export-release Linux build/linux/min-hapi-roads.x86_64
"$GODOT" --headless --path . --export-release Windows build/windows/min-hapi-roads.exe
for p in linux windows; do
	cp -r licenses README.md build/$p/
done
tar -C build/linux -czf "build/min-hapi-roads-$VERSION-linux.tar.gz" .
(cd build/windows && python3 -c "import shutil; shutil.make_archive('../min-hapi-roads-$VERSION-windows', 'zip', '.')")
ls -l build/*.tar.gz build/*.zip
