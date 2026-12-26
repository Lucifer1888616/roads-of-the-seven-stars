#!/usr/bin/env python3
"""Regenerate every picture in assets/ from source.  python3 tools/build_art.py"""
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from tools import backgrounds, portraits, riders, scenery, ui  # noqa: E402

A = ROOT / "assets"
for d in ("sprites", "scenery", "bg", "ui", "portraits"):
    (A / d).mkdir(parents=True, exist_ok=True)
riders.build_riders(A / "sprites")
riders.build_traffic(A / "sprites")
scenery.build(A / "scenery")
backgrounds.build(A / "bg")
portraits.build(A / "portraits")
ui.build(A / "ui")
print("art built")
