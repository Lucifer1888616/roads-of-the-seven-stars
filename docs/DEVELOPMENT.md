# Development

Godot 4.7.2, GDScript, Compatibility renderer. Asset scripts need Python 3.11+,
NumPy, Pillow and FFmpeg.

## Layout

| Path | Contents |
|---|---|
| `data/` | All content: bikes, riders, factions, weapons, tracks, story |
| `src/core/` | Database, settings, sound, saves, progression, sprite colouring, lettering |
| `src/race/` | `track`, `rider`, `race` and `ai` are the simulation; `road_view`, `hud`, `race_screen` draw and drive it |
| `src/ui/` | Menus, title, cutscenes, results, CRT shader |
| `tools/` | Art and audio generators, `build.sh` |
| `tests/` | Headless tests, balance report, screenshot tool |

The simulation never draws or plays anything; it appends to `race.events`. That is
what lets the tests run whole races headlessly, and it is where a network layer would
attach.

## Regenerate assets
    python3 tools/build_art.py
    python3 tools/build_audio.py
    godot --headless --path . --import

## Test
    godot --headless --path . --import
    godot --headless --fixed-fps 60 --path . res://tests/test.tscn
    godot --headless --fixed-fps 60 --path . res://tests/balance.tscn      # difficulty report
    xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --path . res://tests/shots.tscn -- /tmp/shots

## Rules for content
* Only `data/` should need to change to add a bike, rider, faction, weapon or road.
  A new *body*, *head* or scenery *sprite* needs a drawing routine in `tools/`.
* Min-Hapi is drawn only by `tools/goddess.py`.
* Sprite colours magenta, cyan and yellow are markers replaced at run time.
* Keep book canon and new canon apart (`docs/CANON.md`).

## Online multiplayer (not built)
The planned next milestone. The sim takes one input dictionary per rider and uses its
own seeded random generator, so an authoritative host that receives inputs and sends
rider state is the natural design. Menus and the race screen assume local players today.
