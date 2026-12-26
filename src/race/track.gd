class_name Track
extends RefCounted
## A road built from a track definition (see docs/TRACK_FORMAT.md).
## Distances are metres: z along the road, x across it, y up.

const SEG := 3.0
const ROAD := 6.0          # half width of the tarmac
const VERGE := 6.4         # beyond this a bike is off road
const LIMIT := 17.0        # furthest a bike can wander
const CELL := 40.0         # hazard index cell length

const GRIP := {"asphalt": 1.0, "sand": 0.68, "snow": 0.74, "ice": 0.42, "water": 0.62, "crystal": 0.9, "metal": 0.84}
const DRAG := {"asphalt": 1.0, "sand": 0.84, "snow": 0.9, "ice": 1.0, "water": 0.88, "crystal": 1.0, "metal": 1.0}

var def: Dictionary
var id := ""
var count := 0
var length := 0.0
var curve := PackedFloat32Array()
var height := PackedFloat32Array()   # count + 1 entries
var surface: Array[String] = []
var props: Array = []                # per segment: null or Array of [name, x, height, solid]
var hazards: Array = []              # {kind, z, x, active}
var hazard_cells: Dictionary = {}    # int(z / CELL) -> Array of hazards
var pickups: Array = []              # {kind, z, x, active}
var sites: Array = []                # {z, side}


static func build(definition: Dictionary, length_mult := 1.0, seed_value := 1) -> Track:
	var t := Track.new()
	t.def = definition
	t.id = definition.get("id", "custom")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(t.id) + seed_value
	var sections: Array = definition["sections"]
	var total := 0
	for s in sections:
		total += int(s[0])
	var wanted := int(total * length_mult)
	var i := 0
	while t.count < wanted:
		var s: Array = sections[i % sections.size()]
		t.add_section(int(s[0]), float(s[1]), float(s[2]))
		i += 1
	t.add_section(120, 0.0, 0.0)       # run-off beyond the line
	t.length = (t.count - 120) * SEG
	t.decorate(rng)
	return t


## Curve eases in and out over the outer quarters; height eases over the whole run.
func add_section(n: int, c: float, h: float) -> void:
	if height.is_empty():
		height.append(0.0)
	var y0 := height[height.size() - 1]
	var q := maxi(1, n / 4)
	var base_surface: String = def.get("surface", "asphalt")
	for i in n:
		var k := 1.0
		if i < q:
			k = smoothstep(0.0, 1.0, float(i + 1) / q)
		elif i >= n - q:
			k = smoothstep(0.0, 1.0, float(n - i) / q)
		curve.append(c * k)
		height.append(y0 + h * (0.5 - 0.5 * cos(PI * float(i + 1) / n)))
		surface.append(base_surface)
		props.append(null)
	count += n


func add_prop(seg: int, prop: String, x: float) -> void:
	if seg < 0 or seg >= count or not DB.scenery.has(prop):
		return
	if props[seg] == null:
		props[seg] = []
	var info: Dictionary = DB.scenery[prop]
	props[seg].append([prop, x, float(info["height"]), float(info["solid"])])


func decorate(rng: RandomNumberGenerator) -> void:
	var finish := int(length / SEG)
	for patch in def.get("patches", []):
		for s in range(int(float(patch[0]) * finish), int(float(patch[1]) * finish)):
			surface[s] = patch[2]
	for rule in def.get("scenery", []):
		var every := int(rule["every"])
		var s := rng.randi_range(2, every + 1)
		while s < count:
			for side in [-1.0, 1.0]:
				if rng.randf() < 0.75:
					var names: Array = rule["sprites"]
					add_prop(s + rng.randi_range(0, 2), names[rng.randi() % names.size()],
						side * rng.randf_range(float(rule["near"]), float(rule["far"])))
			s += every
	for mark in def.get("landmarks", []):
		add_prop(int(float(mark[0]) * finish), mark[1], float(mark[2]))
	for entry in def.get("hazards", []):
		var n := int(int(entry[1]) * length / 4500.0 + 0.5)
		for k in n:
			var z := lerpf(250.0, length - 100.0, (k + rng.randf()) / n)
			var h := {"kind": entry[0], "z": z, "x": rng.randf_range(-4.8, 4.8), "active": true}
			if entry[0] == "drift":
				h["sprite"] = entry[2]
				h["phase"] = rng.randf() * TAU
			hazards.append(h)
	index_hazards()
	for k in 3:
		pickups.append({"kind": "ankh", "z": length * (0.22 + 0.26 * k), "x": rng.randf_range(-4.0, 4.0), "active": true})
	for k in 2:
		pickups.append({"kind": "weapon_drop", "z": length * (0.12 + 0.5 * k), "x": rng.randf_range(-4.0, 4.0), "active": true})


func index_hazards() -> void:
	hazard_cells.clear()
	for h in hazards:
		var cell := int(h["z"] / CELL)
		if not hazard_cells.has(cell):
			hazard_cells[cell] = []
		hazard_cells[cell].append(h)


## Every hazard between two distances (and a few just outside them).
func hazards_between(from: float, to: float) -> Array:
	var out: Array = []
	for cell in range(int(from / CELL), int(to / CELL) + 1):
		if hazard_cells.has(cell):
			out.append_array(hazard_cells[cell])
	return out


func clear_hazards() -> void:
	hazards.clear()
	hazard_cells.clear()


## Objective items for campaign and pilgrimage races.
func place_objective(kind: String, seed_value := 3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id + kind) + seed_value
	match kind:
		"manuscript":
			pickups.append({"kind": "manuscript", "z": length * rng.randf_range(0.45, 0.75), "x": rng.randf_range(-4.0, 4.0), "active": true})
		"prisoners":
			for k in 5:
				pickups.append({"kind": "prisoner", "z": length * (0.14 + 0.17 * k), "x": (4.6 if k % 2 else -4.6), "active": true})
		"sites":
			for k in 3:
				var z := length * (0.2 + 0.28 * k)
				var side := 1.0 if k % 2 else -1.0
				sites.append({"z": z, "side": side, "found": false})
				add_prop(int(z / SEG), "shrine", side * 8.6)


func segment(z: float) -> int:
	return clampi(int(z / SEG), 0, count - 1)


func ground(z: float) -> float:
	var f := clampf(z / SEG, 0.0, count - 0.001)
	var i := int(f)
	return lerpf(height[i], height[i + 1], f - i)


func curve_at(z: float) -> float:
	return curve[segment(z)]


## Sharpest bend in the next `metres`.
func bend_ahead(z: float, metres: float) -> float:
	var worst := 0.0
	var s := segment(z)
	while s < count and s * SEG < z + metres:
		if absf(curve[s]) > absf(worst):
			worst = curve[s]
		s += 4
	return worst


## Endless road for Survival Highway: themes cycle, difficulty climbs.
static func endless(theme_id: String, seed_value: int) -> Track:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var d: Dictionary = DB.tracks[theme_id].duplicate(true)
	var sections := [[100, 0, 0]]
	var segs := 100
	while segs < 24000:
		var hard := 1.0 + 3.5 * minf(1.0, segs / 16000.0)
		var n := rng.randi_range(50, 130)
		var c := 0.0 if rng.randf() < 0.3 else rng.randf_range(1.0, 1.5 + hard) * (1.0 if rng.randf() < 0.5 else -1.0)
		var h := 0.0 if rng.randf() < 0.45 else rng.randf_range(-14.0, 14.0)
		sections.append([n, c, h])
		segs += n
	d["sections"] = sections
	d["landmarks"] = []
	d["patches"] = []
	d["id"] = theme_id
	return build(d, 1.0, seed_value)
