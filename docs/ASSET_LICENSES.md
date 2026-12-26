# Asset attribution

Every picture, sound and song is made by scripts in this repository. No ROM data,
sampled audio, downloaded art or third-party font is used.

| Asset | Made by | Notes |
|---|---|---|
| Rider, motorcycle and traffic sprites | `tools/riders.py`, `tools/raster.py` | Pre-rendered from simple 3D shapes |
| Roadside sprites, hazards, pickups | `tools/scenery.py`, `tools/pix.py` | |
| Min-Hapi (portrait, statue, sky vision) | `tools/goddess.py` | One routine: seven arms everywhere |
| Backgrounds | `tools/backgrounds.py` | |
| Character portraits | `tools/portraits.py` | |
| Font, logo, emblems, map, icon | `tools/ui.py` | Faction emblems follow the descriptions in Volume 1 |
| Music | `tools/build_audio.py` | Original compositions, FM synthesis |
| Sound effects | `tools/build_audio.py` | |

Third-party software at build time only: Python, NumPy, Pillow, FFmpeg (libvorbis).
Their licences do not attach to the files they produce. In the shipped game the only
third-party code is the Godot Engine (see `licenses/GODOT.txt`).

The game is a new work in the manner of early-1990s 16-bit motorcycle racers. It uses
no code, art, music, maps, names or interface assets from any of them. Do not use
other companies' game titles or trademarks in its marketing.
