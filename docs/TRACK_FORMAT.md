# Track definition format

A road is one JSON file. The twelve built-in ones are in `data/tracks/`. Put your own
in the `tracks` folder of the game's user directory and it appears in Quick Race and
Time Trial under the id `user_<filename>`:

* Linux: `~/.local/share/min-hapi-roads/tracks/`
* Windows: `%APPDATA%\min-hapi-roads\tracks\`

A file that fails validation is skipped and the reason is printed to the console.

```json
{
  "name": "My Road",
  "blurb": "Shown in the race setup screen.",
  "theme": "nile",
  "music": "nile",
  "colors": {"ground": ["#d8b068", "#c8a058"], "road": ["#686870", "#70707a"],
             "rumble": ["#20a070", "#f0e8d0"], "lane": "#e8e8e8", "fog": "#f8e0a8"},
  "surface": "asphalt",
  "weather": "none",
  "sections": [[100, 0, 0], [120, 2.5, 0], [90, 0, 14], [120, -3, -14], [200, 0, 0]],
  "patches": [[0.4, 0.46, "sand"]],
  "scenery": [{"sprites": ["palm", "rock"], "every": 6, "near": 9, "far": 16}],
  "landmarks": [[0.5, "statue_minhapi", -13]],
  "traffic": ["sedan", "hauler"],
  "traffic_density": 0.8,
  "oncoming": true,
  "hazards": [["debris", 6], ["barrier", 3], ["drift", 4, "rock"]],
  "opponents": ["brotherhood", "orion", "blackscale", "pleiadian"],
  "enforcer": false
}
```

| Key | Meaning |
|---|---|
| `theme` | Background set: nile, hyperborea, agartha, mars, orion, sanctuary, coast, mantid, saturn, terran, veil, liberation |
| `sections` | `[segments, curve, climb]`. A segment is 3 m. Curve -6..6 (positive bends right). Climb in metres over the section |
| `surface`, `patches` | asphalt, sand, snow, ice, water, crystal, metal. A patch is `[from, to, surface]` as fractions of the length |
| `weather` | none, rain, snow, dust, spores, embers, static |
| `scenery` | Every `every` segments, a sprite from the list on either side, `near`..`far` metres from the centre (the road's half width is 6 m) |
| `landmarks` | `[fraction, sprite, metres from centre]` |
| `hazards` | `[kind, count per 4.5 km]`; kinds: debris, barrier, oil, and drift (which also names its sprite) |
| `opponents` | One rider per entry: brotherhood, pleiadian, blackscale, cubelegion, mantid, orion |

Sprite names and their heights and collision widths are in `data/scenery.json`.
