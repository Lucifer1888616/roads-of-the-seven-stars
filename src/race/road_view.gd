class_name RoadView
extends Control
## Draws the road as seen by one rider: projected segments painted far to near,
## with scaled sprites slotted into each segment so hills hide them correctly.

const DRAW := 190          # segments ahead
const CAM_BACK := 4.0      # camera distance behind the bike
const BEND := 0.0052       # how strongly curve values bend the picture
const NEAR := 1.4
const SPRITE_PPM := 41.0   # rider sprites were rendered at this many pixels per metre

var race: Race
var rider: Rider
var ghost = null           # {z, x, lean, sheet} in time trial
var zoom := 1.0
var scroll := 0.0
var tilt := 0.0
var shake := 0.0
var flash := 0.0
var sparks: Array = []     # {pos, vel, life, col}
var weather: Array = []
var last_z := 0.0

var _sx := PackedFloat32Array()
var _sy := PackedFloat32Array()
var _sw := PackedFloat32Array()
var _off := PackedFloat32Array()


func _init() -> void:
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for a in [_sx, _sy, _sw, _off]:
		a.resize(DRAW + 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 60:
		weather.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.4, 1.0)))


func focal() -> float:
	return 160.0 * zoom


func horizon() -> float:
	return floorf(size.y * 0.43)


func cam_height() -> float:
	return (size.y - 6.0 - horizon()) / (focal() / CAM_BACK)


func advance(dt: float) -> void:
	if race == null:
		return
	var z := rider.focus_z()
	var moved := z - last_z
	last_z = z
	var c := race.track.curve_at(z)
	scroll += c * moved * 0.11
	var slope := (race.track.ground(z + 30.0) - race.track.ground(z)) / 30.0
	tilt = lerpf(tilt, clampf(slope * 45.0, -10.0, 10.0), minf(1.0, dt * 3.0))
	shake = maxf(0.0, shake - dt * 22.0)
	flash = maxf(0.0, flash - dt * 3.0)
	for s in sparks:
		s["pos"] += s["vel"] * dt
		s["vel"].y += 140.0 * dt
		s["life"] -= dt
	sparks = sparks.filter(func(s): return s["life"] > 0.0)
	queue_redraw()


func burst(at: Vector2, col: Color, n := 8) -> void:
	for i in n:
		var a := randf() * TAU
		sparks.append({"pos": at, "vel": Vector2(cos(a), sin(a)) * randf_range(20.0, 80.0), "life": randf_range(0.15, 0.4), "col": col})


func _draw() -> void:
	if race == null or rider == null:
		return
	var track := race.track
	var colors: Dictionary = track.def["colors"]
	var theme_id: String = track.def["theme"]
	var w := size.x
	var h := size.y
	var f := focal()
	var hz := horizon() + floorf(tilt * 0.5)
	var jolt := Vector2(randf_range(-shake, shake), randf_range(-shake, shake)).floor() if Settings.values["shake"] else Vector2.ZERO
	draw_set_transform(jolt)

	# Sky and parallax layers.
	draw_layer(theme_id + "_sky", hz + 4.0 - 128.0 + tilt * 0.2, scroll * 0.25)
	if hz + 4.0 - 128.0 > 0.0:
		draw_rect(Rect2(-4, -4, w + 8, hz - 120.0), Color(colors["fog"]).darkened(0.6))
	draw_layer(theme_id + "_far", hz + 4.0 - 72.0 + tilt * 0.45, scroll * 0.55)
	draw_layer(theme_id + "_near", hz + 6.0 - 48.0 + tilt * 0.7, scroll)
	var ground_far := Color(colors["ground"][0]).lerp(Color(colors["fog"]), 0.6)
	draw_rect(Rect2(-4, hz + 5.0, w + 8, h - hz), ground_far)

	var cz := rider.focus_z() - CAM_BACK
	var cx := rider.focus_x()
	var lift := maxf(0.0, rider.y - track.ground(rider.z)) * 0.45 if rider.riding() else 0.0
	var cy := track.ground(rider.focus_z()) + cam_height() + lift
	var base := int(floorf(cz / Track.SEG))
	var frac := cz / Track.SEG - base
	var flat_horizon := horizon()

	var bend := 0.0
	var dbend := -track.curve[clampi(base, 0, track.count - 1)] * frac * BEND * Track.SEG
	for n in DRAW + 1:
		var s := clampi(base + n, 0, track.count - 1)
		var zr := (base + n) * Track.SEG - cz
		var gy := track.height[clampi(base + n, 0, track.count)]
		if zr < NEAR:
			var next := track.height[clampi(base + n + 1, 0, track.count)]
			gy = lerpf(gy, next, clampf((NEAR - zr) / Track.SEG, 0.0, 1.0))
			zr = NEAR
		var scale := f / zr
		_off[n] = bend
		_sx[n] = w * 0.5 + scale * (bend - cx)
		_sy[n] = flat_horizon - scale * (gy - cy)
		_sw[n] = scale * Track.ROAD
		bend += dbend
		dbend += track.curve[s] * BEND * Track.SEG

	var buckets := collect(base)
	var fog := Color(colors["fog"])
	var finish_seg := int(track.length / Track.SEG)
	for n in range(DRAW - 1, -1, -1):
		var seg := base + n
		if seg < 0 or seg >= track.count:
			continue
		var y0 := _sy[n]           # near edge
		var y1 := _sy[n + 1]       # far edge
		if y0 > y1 and y1 < h:
			var haze := floorf(clampf((float(n) / DRAW - 0.45) / 0.55, 0.0, 1.0) * 5.0) / 5.0
			var alt := (seg / 3) % 2
			var surf: String = track.surface[seg]
			var ground := Color(colors["ground"][alt])
			var road := Color(colors["road"][alt])
			if surf == "sand" and track.def.get("surface", "asphalt") != "sand":
				road = Color("#c89858") if alt else Color("#b88c50")
			elif surf == "ice":
				road = Color("#b8d8f8") if alt else Color("#a0c8f0")
			elif surf == "water":
				road = Color("#3878b8") if alt else Color("#4890c8")
			elif surf == "snow":
				road = Color("#d0d8e8") if alt else Color("#c0c8dc")
			elif surf == "crystal":
				road = road.lerp(Color("#40c8b0"), 0.16 if (seg / 6) % 2 else 0.05)
			elif surf == "metal":
				road = road.lerp(Color("#8890a8"), 0.3 if seg % 2 else 0.12)
			var top := floorf(y1)
			var bot := ceilf(y0)
			draw_rect(Rect2(-4, top, w + 8, bot - top + 1.0), ground.lerp(fog, haze))
			quad(n, -1.13, 1.13, Color(colors["rumble"][alt]).lerp(fog, haze))
			quad(n, -1.0, 1.0, road.lerp(fog, haze))
			if n < 100:
				if alt == 0:
					var lane := Color(colors["lane"]).lerp(fog, haze)
					quad(n, -0.355, -0.33, lane)
					quad(n, 0.33, 0.355, lane)
				quad(n, -0.95, -0.925, Color(colors["lane"]).lerp(road, 0.45))
				quad(n, 0.925, 0.95, Color(colors["lane"]).lerp(road, 0.45))
			if seg >= finish_seg and seg < finish_seg + 3 and not race.survival:
				for k in 12:
					var a := -1.0 + k / 6.0
					quad(n, a, a + 1.0 / 6.0, Color.WHITE if (k + seg) % 2 else Pix.INK)
		if seg == finish_seg and not race.survival:
			gate(n)
		if buckets.has(n):
			var list: Array = buckets[n]
			list.sort_custom(func(a, b): return a[0] > b[0])
			for item in list:
				draw_item(item, n, f, cz)
		if track.props[seg] != null and n > 0:
			for p in track.props[seg]:
				draw_prop(p, n)

	draw_weather(w, h)
	for s in sparks:
		draw_rect(Rect2(s["pos"].floor(), Vector2(2, 2)), s["col"])
	draw_set_transform(Vector2.ZERO)
	if flash > 0.0 and Settings.values["flashes"]:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, flash * 0.6))


func draw_layer(layer: String, y: float, offset: float) -> void:
	var tex := Art.tex("bg/%s.png" % layer)
	if tex == null:
		return
	var x := -fposmod(floorf(offset), float(tex.get_width())) - 4.0
	while x < size.x + 4.0:
		draw_texture(tex, Vector2(x, floorf(y)))
		x += tex.get_width()


## A strip of road between two fractions of the half width.
func quad(n: int, a: float, b: float, col: Color) -> void:
	var y0 := ceilf(_sy[n])
	var y1 := floorf(_sy[n + 1])
	var pts := PackedVector2Array([
		Vector2(_sx[n + 1] + _sw[n + 1] * a, y1), Vector2(_sx[n + 1] + _sw[n + 1] * b, y1),
		Vector2(_sx[n] + _sw[n] * b, y0 + 0.5), Vector2(_sx[n] + _sw[n] * a, y0 + 0.5)])
	draw_primitive(pts, PackedColorArray([col, col, col, col]), PackedVector2Array())


func gate(n: int) -> void:
	var ppm := _sw[n] / Track.ROAD
	var top := _sy[n] - 6.0 * ppm
	for side in [-1.0, 1.0]:
		draw_rect(Rect2(_sx[n] + side * _sw[n] * 1.15 - 0.2 * ppm, top, maxf(1.0, 0.4 * ppm), 6.0 * ppm), Pix.GOLD)
	draw_rect(Rect2(_sx[n] - _sw[n] * 1.2, top, _sw[n] * 2.4, maxf(2.0, 1.3 * ppm)), Color8(24, 112, 80))
	if ppm > 4.0:
		Pix.text(self, Vector2(_sx[n], top + 0.65 * ppm - 3.0), "SEVEN STARS", Pix.BRIGHT, 1, 1)


## Movable things, keyed by how many segments ahead of the camera they are.
func collect(base: int) -> Dictionary:
	var out := {}
	var add := func(z: float, kind: String, data):
		var n := int(floorf(z / Track.SEG)) - base
		if n >= 0 and n < DRAW:
			if not out.has(n):
				out[n] = []
			out[n].append([z, kind, data])
	for t in race.traffic:
		add.call(t["z"], "traffic", t)
	for hz in race.track.hazards_between(base * Track.SEG, (base + DRAW) * Track.SEG):
		if hz["kind"] == "drift":
			hz["x"] = race.drift_x(hz)
		if hz["active"]:
			add.call(hz["z"], "hazard", hz)
	for p in race.track.pickups:
		if p["active"]:
			add.call(p["z"], "pickup", p)
	for r in race.riders:
		if r.off_bike():
			add.call(r.z, "bike", r)
			add.call(r.body_z, "body", r)
		else:
			add.call(r.z, "rider", r)
	if ghost != null:
		add.call(ghost["z"], "ghost", ghost)
	return out


## Interpolated screen position for distance z, x metres, and height above ground.
func place(n: int, z: float, x: float, cz: float, up := 0.0) -> Vector3:
	var t := clampf(z / Track.SEG - floorf(z / Track.SEG), 0.0, 1.0)
	var zr := maxf(NEAR, z - cz)
	var scale := focal() / zr
	var bend := lerpf(_off[n], _off[n + 1], t)
	# Recover camera-space height so near objects stay glued to the tarmac.
	var cam_y := race.track.ground(rider.focus_z()) + cam_height() + (maxf(0.0, rider.y - race.track.ground(rider.z)) * 0.45 if rider.riding() else 0.0)
	var sy := horizon() - scale * (race.track.ground(z) + up - cam_y)
	return Vector3(size.x * 0.5 + scale * (bend + x - rider.focus_x()), sy, scale)


func stamp(tex: Texture2D, region: Rect2, foot: Vector2, k: float, anchor: Vector2, tint := Color.WHITE) -> void:
	var dest := Rect2((foot - anchor * k).floor(), (region.size * k).ceil())
	if dest.end.x < 0 or dest.position.x > size.x or dest.position.y > size.y or dest.size.x < 1.0:
		return
	draw_texture_rect_region(tex, dest, region, tint)


func shadow(foot: Vector2, rx: float) -> void:
	if rx >= 1.0:
		draw_rect(Rect2((foot - Vector2(rx, rx * 0.18)).floor(), Vector2(rx * 2.0, maxf(1.0, rx * 0.36)).floor()), Color(0, 0, 0, 0.35))


func draw_prop(p: Array, n: int) -> void:
	var tex := Art.tex("scenery/%s.png" % p[0])
	if tex == null:
		return
	var ppm := _sw[n] / Track.ROAD
	var k: float = p[2] * ppm / float(tex.get_height())
	if p[2] * ppm < 2.0:
		return
	var foot := Vector2(_sx[n] + float(p[1]) * ppm, _sy[n] + 1.0)
	var tint := Color.WHITE
	var tick := race.time + float(p[1])
	match p[0]:
		"cube_float", "flyer", "cargo_ship", "shard":
			foot.y -= (sin(tick * 2.0) * 0.5 + 0.8) * ppm
		"veil_gate", "crystal_big", "crystal_small":
			tint = Color.WHITE.lerp(Color(0.7, 1.0, 1.3), 0.5 + 0.5 * sin(tick * 4.0))
		"neon_sign", "watcher":
			tint = Color.WHITE if fmod(tick, 1.3) < 1.0 else Color(0.55, 0.5, 0.65)
		"brazier":
			k *= 1.0 + 0.06 * sin(tick * 17.0)
		"palm", "reeds", "mars_banner":
			foot.x += roundf(sin(tick * 1.7) * 0.12 * ppm)
	stamp(tex, Rect2(Vector2.ZERO, tex.get_size()), foot, k, Vector2(tex.get_width() * 0.5, tex.get_height()), tint)


func draw_item(item: Array, n: int, f: float, cz: float) -> void:
	var kind: String = item[1]
	var d = item[2]
	match kind:
		"traffic":
			var at := place(n, d["z"], d["x"], cz)
			if d["z"] - cz < NEAR + 0.2:
				return
			var tex := Art.tex("sprites/%s_%s.png" % [d["kind"], "front" if d["speed"] < 0.0 else "rear"])
			shadow(Vector2(at.x, at.y), 1.1 * at.z)
			stamp(tex, Rect2(Vector2.ZERO, tex.get_size()), Vector2(at.x, at.y), at.z / 34.0, Vector2(60, 90))
		"hazard", "pickup":
			var at := place(n, d["z"], d["x"], cz)
			if d["z"] - cz < NEAR + 0.2:
				return
			var tex := Art.tex("scenery/%s.png" % d.get("sprite", d["kind"]))
			var metres: float = {"barrier": 2.4, "oil": 2.2, "debris": 1.6, "manuscript": 1.0, "ankh": 1.0, "prisoner": 1.1, "weapon_drop": 1.3, "drift": 1.8}[d["kind"]]
			var k: float = metres * at.z / tex.get_width()
			var bob: float = (sin(race.time * 6.0) * 0.12 + 0.3) * at.z if kind == "pickup" else 0.0
			stamp(tex, Rect2(Vector2.ZERO, tex.get_size()), Vector2(at.x, at.y - bob), k, Vector2(tex.get_width() * 0.5, tex.get_height()))
		"rider":
			draw_rider(d, n, cz)
		"bike":
			var r: Rider = d
			if r.z - cz < NEAR + 0.2:
				return
			var at := place(n, r.z, r.x, cz)
			stamp(Art.sheet_for(r), Art.frame_rect("bike_down"), Vector2(at.x, at.y), at.z / SPRITE_PPM, Vector2(44, 74))
		"body":
			var r: Rider = d
			if r.body_z - cz < NEAR + 0.2:
				return
			var at := place(n, r.body_z, r.body_x, cz, r.body_y - race.track.ground(r.body_z))
			var frame := "down"
			if r.state == Rider.State.FLY:
				frame = "fly%d" % (int(r.timer * 10.0) % 3)
			elif r.state == Rider.State.RUN:
				frame = "run%d" % (int(r.timer * 11.0) % 4)
			elif r.state == Rider.State.REMOUNT:
				frame = "run1"
			stamp(Art.sheet_for(r), Art.frame_rect(frame), Vector2(at.x, at.y), at.z / SPRITE_PPM, Vector2(44, 74))
		"ghost":
			if d["z"] - cz < NEAR + 0.2:
				return
			var at := place(n, d["z"], d["x"], cz)
			stamp(d["sheet"], Art.frame_rect("lean%d" % int(d["lean"])), Vector2(at.x, at.y), at.z / SPRITE_PPM, Vector2(44, 74), Color(1, 1, 1, 0.4))


static func frame_of(r: Rider) -> String:
	if r.attack_side != 0:
		var side := "l" if r.attack_side < 0 else "r"
		if r.attack_kick:
			return "kick_" + side
		var w: Dictionary = DB.weapons[r.weapon]
		return "atk_%s%d" % [side, 0 if r.attack_t < float(w["windup"]) else 1]
	if r.blocking:
		return "block"
	return "lean%d" % clampi(int(round(r.lean)), -3, 3)


func draw_rider(r: Rider, n: int, cz: float) -> void:
	if r.z - cz < NEAR + 0.6:
		return
	var up := maxf(0.0, r.y - race.track.ground(r.z))
	var at := place(n, r.z, r.x, cz, up)
	var k := at.z / SPRITE_PPM
	if absf(k - 1.0) < 0.06:
		k = 1.0
	var foot := Vector2(at.x, at.y)
	if r.safe > 0.0 and int(r.safe * 12.0) % 2 == 0:
		return
	shadow(Vector2(at.x, at.y + up * at.z), 0.55 * at.z)
	if r.special_t > 0.0:
		var aura: Color = {"revelation": Color8(64, 255, 160), "resolve": Color8(255, 216, 72), "velocity": Color8(112, 200, 255)}[r.special]
		for i in 3:
			draw_arc(foot - Vector2(0, 30 * k), (26.0 + i * 5.0 + sin(race.time * 9.0 + i) * 2.0) * k, 0, TAU, 20, Color(aura, 0.5 - i * 0.13), 1.0)
	var frame := frame_of(r)
	stamp(Art.sheet_for(r), Art.frame_rect(frame), foot, k, Vector2(44, 74))
	if r.attack_side != 0 and not r.attack_kick and r.weapon != "fists":
		draw_weapon(r, frame, foot, k)
	if r.blocking and r.weapon == "shield":
		draw_arc(foot - Vector2(0, 40 * k), 22.0 * k, 0, TAU, 24, Color(0.75, 0.9, 1.0, 0.9), maxf(1.0, 2.0 * k))
	if r.stun > 0.0:
		for i in 3:
			var a := race.time * 8.0 + i * TAU / 3.0
			draw_rect(Rect2((foot + Vector2(cos(a) * 10, -66 + sin(a) * 3) * k).floor(), Vector2(2, 2)), Pix.BRIGHT)
	if r.human >= 0 and r.human != rider.human:
		Pix.text(self, foot - Vector2(0, 72 * k), "P%d" % (r.human + 1), Pix.BLUE, 1, 1)
	elif r.escort and at.z > 6.0:
		Pix.text(self, foot - Vector2(0, 76 * k), r.name, Pix.EMERALD, 1, 1)


func draw_weapon(r: Rider, frame: String, foot: Vector2, k: float) -> void:
	var hands: Dictionary = Art.sheet()["hands"]
	if not hands.has(frame):
		return
	var w: Dictionary = DB.weapons[r.weapon]
	var hand := foot + Vector2(hands[frame][0], hands[frame][1]) * k
	var length := float(w["length"]) * k
	var dir := Vector2(r.attack_side * 0.35, -1.0).normalized() if frame.ends_with("0") else Vector2(r.attack_side, -0.25).normalized()
	var col := Color(w["color"])
	var tip := hand + dir * length
	if r.weapon == "chain":
		for i in 9:
			var t := i / 8.0
			draw_rect(Rect2((hand.lerp(tip, t) + Vector2(0, sin(t * PI) * 5.0 * k)).floor(), Vector2(2, 2)), col)
	else:
		draw_line(hand, tip, Pix.INK, maxf(1.0, 4.0 * k))
		draw_line(hand, tip, col, maxf(1.0, 2.0 * k))
		draw_rect(Rect2((tip - Vector2(2, 2) * k).floor(), Vector2(4, 4) * k), col.lightened(0.4))


func draw_weather(w: float, h: float) -> void:
	var kind: String = race.track.def.get("weather", "none")
	if kind == "none":
		return
	var t := race.time + rider.focus_z() * 0.004
	for i in weather.size():
		var p: Vector3 = weather[i]
		var rush := 0.3 + rider.v / 120.0
		var y := fposmod(p.y + t * p.z * (0.25 if kind != "rain" else 1.4), 1.0)
		var x := p.x
		x = fposmod(x + (x - 0.5) * y * rush, 1.0)
		var at := Vector2(floorf(x * w), floorf(y * h))
		match kind:
			"rain":
				draw_line(at, at + Vector2(-1, 6), Color(0.7, 0.8, 1.0, 0.7), 1.0)
			"snow":
				draw_rect(Rect2(at, Vector2.ONE * (2.0 if p.z > 0.7 else 1.0)), Color.WHITE)
			"dust":
				if i % 2 == 0:
					draw_rect(Rect2(at, Vector2(3, 1)), Color(1.0, 0.7, 0.45, 0.8))
			"spores":
				if i % 2 == 0:
					draw_rect(Rect2(at + Vector2(sin(t * 3.0 + i) * 3.0, 0), Vector2.ONE), Color(0.8, 1.0, 0.5))
			"embers":
				if i % 2 == 0:
					draw_rect(Rect2(Vector2(at.x, h - at.y), Vector2.ONE * 2.0), Color(1.0, 0.55 * p.z, 0.15))
			"static":
				if i % 4 == 0 and fmod(t + p.z, 0.7) < 0.1:
					draw_rect(Rect2(Vector2(0, at.y), Vector2(w * p.z * 0.4, 1)), Color(0.75, 0.4, 1.0, 0.45))
