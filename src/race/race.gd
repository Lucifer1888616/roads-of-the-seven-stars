class_name Race
extends RefCounted
## The whole simulation of one race. No drawing, no audio: it reports events.

const GRAVITY := 15.0
const DIFFICULTY := [
	{"name": "Easy", "speed": 0.85, "aggro": 0.55, "damage": 0.7},
	{"name": "Normal", "speed": 0.915, "aggro": 1.0, "damage": 1.0},
	{"name": "Hard", "speed": 0.985, "aggro": 1.35, "damage": 1.25},
]

var track: Track
var riders: Array[Rider] = []
var traffic: Array = []          # {kind, z, x, speed, passed}
var events: Array = []
var time := 0.0
var countdown := 3.5
var over := false
var over_timer := 0.0
var difficulty := 1
var combat := true
var timed := true                # false in Sacred Pilgrimage
var survival := false
var clock := 0.0                 # survival time left
var next_checkpoint := 1500.0
var checkpoints := 0
var rng := RandomNumberGenerator.new()
var finishers := 0


func _init(t: Track, seed_value := 1) -> void:
	track = t
	rng.seed = seed_value


func emit(type: String, r: Rider = null, text := "") -> void:
	events.append({"type": type, "rider": r, "text": text})


func humans() -> Array[Rider]:
	var out: Array[Rider] = []
	for r in riders:
		if r.human >= 0:
			out.append(r)
	return out


## Lines the field up: two abreast, humans towards the back as tradition demands.
func grid() -> void:
	var order: Array = riders.filter(func(r): return r.human < 0 and not r.enforcer)
	order.append_array(humans())
	for i in order.size():
		var r: Rider = order[i]
		r.z = 6.0 + (order.size() - 1 - i) * 3.2
		r.x = 2.4 if i % 2 else -2.4
		r.lane = r.x
	for r in riders:
		if r.enforcer:
			r.z = 0.0
			r.x = 4.0


func spawn_traffic(density: float) -> void:
	var kinds: Array = track.def.get("traffic", [])
	if kinds.is_empty() or density <= 0.0:
		return
	var oncoming: bool = track.def.get("oncoming", true)
	var z := 260.0
	while z < track.length + 200.0:
		var back := oncoming and rng.randf() < 0.45
		var x := (-1.0 if back else (1.0 if oncoming else (1.0 if rng.randf() < 0.5 else -1.0))) * rng.randf_range(2.4, 4.0)
		var speed := -rng.randf_range(14.0, 20.0) if back else rng.randf_range(15.0, 24.0)
		traffic.append({"kind": kinds[rng.randi() % kinds.size()], "z": z, "x": x, "speed": speed, "passed": {}})
		z += rng.randf_range(95.0, 190.0) / density


# ------------------------------------------------------------------ main step
func step(dt: float) -> void:
	if over:
		return
	if countdown > 0.0:
		var before := ceili(countdown)
		countdown -= dt
		if countdown <= 0.0:
			emit("go")
		elif ceili(countdown) != before and countdown < 3.0:
			emit("count")
		return
	time += dt
	# Emerald Revelation slows everyone but the seer.
	var slow_owner: Rider = null
	for r in riders:
		if r.special == "revelation" and r.special_t > 0.0:
			slow_owner = r
	var world_dt := dt * (0.86 if slow_owner != null else 1.0)

	for t in traffic:
		t["z"] += t["speed"] * world_dt
		if t["z"] < -20.0:
			t["z"] += track.length
			t["passed"] = {}

	for r in riders:
		if r.human < 0:
			RaceAI.drive(self, r, world_dt)
		step_rider(r, dt if (r == slow_owner or r.human >= 0) else world_dt)

	collide_riders()
	if combat:
		for r in riders:
			resolve_attack(r)
	rank()
	check_end(dt)


func step_rider(r: Rider, dt: float) -> void:
	r.safe = maxf(0.0, r.safe - dt)
	r.cooldown = maxf(0.0, r.cooldown - dt)
	r.stun = maxf(0.0, r.stun - dt)
	r.jam = maxf(0.0, r.jam - dt)
	r.slick = maxf(0.0, r.slick - dt)
	r.recoil = maxf(0.0, r.recoil - dt)
	r.dodge = maxf(0.0, r.dodge - dt)
	if r.special_t > 0.0:
		r.special_t -= dt
		if r.special_t <= 0.0:
			r.special = ""
	match r.state:
		Rider.State.RIDE:
			ride(r, dt)
		Rider.State.FLY, Rider.State.DOWN, Rider.State.RUN, Rider.State.REMOUNT:
			fallen(r, dt)
		Rider.State.FINISHED:
			r.v = move_toward(r.v, 12.0, 16.0 * dt)
			r.z = minf(r.z + r.v * dt, track.count * Track.SEG - 5.0)
			r.y = track.ground(r.z)
			r.x = move_toward(r.x, clampf(r.x, -5.0, 5.0), 4.0 * dt)
			r.lean = move_toward(r.lean, 0.0, 4.0 * dt)
		_:
			r.v = move_toward(r.v, 0.0, 20.0 * dt)
			r.z = minf(r.z + r.v * dt, track.count * Track.SEG - 5.0)


## Where a wandering hazard is right now.
func drift_x(h: Dictionary) -> float:
	return sin(time * 1.3 + h["phase"]) * 4.6


func grip_of(r: Rider) -> float:
	var g: float = Track.GRIP.get(track.surface[track.segment(r.z)], 1.0)
	g = 1.0 - (1.0 - g) * (1.0 - r.grip_bonus)
	if r.slick > 0.0:
		g *= 0.35
	return g


func ride(r: Rider, dt: float) -> void:
	var inp: Dictionary = r.input
	var seg := track.segment(r.z)
	var surf: String = track.surface[seg]
	var grip := grip_of(r)
	var top: float = r.top * (1.0 - (1.0 - float(Track.DRAG.get(surf, 1.0))) * (1.0 - r.grip_bonus))
	var accel := r.accel
	if r.special_t > 0.0 and r.special == "velocity":
		top *= 1.12
		accel *= 1.7
	if r.condition < 35.0:
		top *= 0.9

	# Slipstream: tucked in close behind someone.
	var tow := false
	for o in riders:
		if o != r and o.riding() and o.z - r.z > 2.0 and o.z - r.z < 16.0 and absf(o.x - r.x) < 1.1:
			tow = true
	r.slipstream = move_toward(r.slipstream, 1.0 if tow and r.v > 25.0 else 0.0, dt * 1.5)
	top *= 1.0 + 0.07 * r.slipstream
	accel *= 1.0 + 0.35 * r.slipstream

	var throttle: bool = inp["throttle"] and r.stun <= 0.0
	var steer: float = 0.0 if r.stun > 0.0 else clampf(inp["steer"], -1.0, 1.0)

	if not r.airborne:
		if inp["brake"] and r.stun <= 0.0:
			r.v -= 24.0 * r.braking * maxf(grip, 0.5) * dt
		elif throttle:
			var pull := accel * (0.45 if r.jam > 0.0 else 1.0)
			if r.v < top:
				r.v = minf(top, r.v + pull * (1.0 - pow(r.v / top, 2.0) * 0.92) * dt)
			else:
				r.v = move_toward(r.v, top, 6.0 * dt)
		else:
			r.v -= 5.0 * dt
		var slope := (track.ground(r.z + 2.0) - track.ground(r.z)) / 2.0
		r.v -= slope * 5.0 * dt
		if absf(r.x) > Track.VERGE:
			if r.v > 24.0:
				r.v -= 20.0 * dt
			r.condition -= 0.35 * dt * (r.v / 30.0)
	r.v = maxf(0.0, r.v)

	# Steering has inertia, and bends throw the bike outward.
	var authority := 9.0 * r.handling * clampf(r.v / 16.0, 0.0, 1.0)
	if not r.airborne:
		r.lv = move_toward(r.lv, steer * authority, 46.0 * grip * r.handling * dt)
	var push := track.curve[seg] * pow(r.v / 60.0, 2.0) * 1.2 / (0.55 + 0.45 * grip)
	var dodge_v := 0.0
	if inp["block"] and absf(steer) > 0.5 and r.dodge <= 0.0 and r.cooldown <= 0.0 and r.v > 10.0 and not r.blocking:
		r.dodge = 0.28
		r.cooldown = 0.6
		emit("swing", r)
	if r.dodge > 0.0:
		dodge_v = signf(r.lv) * 6.0
	r.x += (r.lv + dodge_v - (0.0 if r.airborne else push)) * dt
	r.x = clampf(r.x, -Track.LIMIT, Track.LIMIT)
	r.lean = move_toward(r.lean, clampf(steer * 2.2 + track.curve[seg] * 0.18 * clampf(r.v / 40.0, 0.0, 1.0), -3.0, 3.0), 14.0 * dt)
	if not r.airborne and absf(push) > 3.0 and grip < 0.95 and r.v > 25.0 and r.human >= 0 and rng.randf() < 3.0 * dt:
		emit("skid", r)

	var old_ground := track.ground(r.z)
	r.z += r.v * dt
	var new_ground := track.ground(r.z)
	var climb := (new_ground - old_ground) / maxf(dt, 0.001)
	if r.airborne:
		r.vy -= GRAVITY * dt
		r.y += r.vy * dt
		if r.y <= new_ground:
			r.airborne = false
			r.y = new_ground
			if climb - r.vy > 13.0:
				r.condition -= (climb - r.vy - 13.0) * 0.8 / r.stability
				r.v *= 0.92
			emit("land", r)
	else:
		# The road falls away faster than gravity can follow: take off.
		if r.ground_vy - climb > GRAVITY * dt * 2.2 and r.v > 34.0 and r.ground_vy > 1.0:
			r.airborne = true
			r.vy = r.ground_vy * 0.9
			r.y = old_ground + r.vy * dt
		else:
			r.y = new_ground
	r.ground_vy = climb

	r.attack_t += dt
	r.blocking = inp["block"] and r.attack_side == 0 and r.stun <= 0.0
	if combat:
		start_attack(r)
	if inp["special"] and r.ka >= 100.0 and r.special_t <= 0.0 and r.character != "":
		var kind: String = DB.characters[r.character]["special"]
		r.special = kind
		r.special_t = 4.5
		r.ka = 0.0
		emit("special", r, DB.characters[r.character]["special_name"])
	if r.special_t <= 0.0:
		r.ka = minf(100.0, r.ka + dt * (0.4 + 3.0 * r.slipstream + (0.7 if r.v > top * 0.85 else 0.0)))
	r.stamina = minf(100.0, r.stamina + dt * 1.6)
	r.stats["top_speed"] = maxf(r.stats["top_speed"], r.mph())

	collide_world(r)

	if r.z >= track.length and not survival:
		r.state = Rider.State.FINISHED
		r.finish_time = time
		finishers += 1
		r.place = finishers
		emit("finish", r)
	if r.condition <= 0.0 and r.state == Rider.State.RIDE:
		crash(r, "Your motorcycle is wrecked")


func collide_world(r: Rider) -> void:
	if r.airborne and r.y > track.ground(r.z) + 1.6:
		return
	# Roadside scenery.
	if absf(r.x) > Track.ROAD + 0.8:
		var s := track.segment(r.z)
		if track.props[s] != null:
			for p in track.props[s]:
				if p[3] > 0.0 and absf(r.x - p[1]) < p[3] + 0.5:
					if r.v > 14.0:
						crash(r, "")
					else:
						r.v = 0.0
						r.x = move_toward(r.x, 0.0, 0.6)
					return
	# Traffic.
	for t in traffic:
		var dz: float = t["z"] - r.z
		var dx: float = r.x - t["x"]
		var closing: float = r.v - t["speed"]
		if dz > -2.8 and dz < 2.8 + maxf(0.0, closing) / 60.0:
			if absf(dx) < 1.55:
				if r.safe > 0.0:
					continue
				if closing > 13.0:
					crash(r, "")
				else:
					r.v = maxf(0.0, t["speed"] - 3.0)
					r.x += signf(dx if dx != 0.0 else 1.0) * 0.5
					r.condition -= 2.0
					emit("bump", r)
				return
			if absf(dx) < 2.5 and closing > 25.0 and not t["passed"].has(r.get_instance_id()):
				t["passed"][r.get_instance_id()] = true
				r.ka = minf(100.0, r.ka + 9.0)
				r.stats["near_miss"] += 1
				if r.human >= 0:
					emit("near_miss", r, "NEAR MISS")
	# Road hazards.
	for h in track.hazards_between(r.z - 2.0, r.z + 2.0):
		if h["kind"] == "drift":
			h["x"] = drift_x(h)
		if not h["active"] or absf(h["z"] - r.z) > 1.8 or absf(h["x"] - r.x) > 1.2 or r.safe > 0.0:
			continue
		match h["kind"]:
			"barrier":
				h["active"] = false
				if r.v > 20.0:
					crash(r, "")
				else:
					r.v *= 0.3
					emit("bump", r)
			"oil":
				if r.slick <= 0.0:
					emit("skid", r)
				r.slick = 0.9
			_:
				h["active"] = false
				r.v *= 0.82
				r.condition -= 4.0
				emit("bump", r)
	if r.human < 0:
		return
	for p in track.pickups:
		if not p["active"] or absf(p["z"] - r.z) > 3.0 or absf(p["x"] - r.x) > 1.6:
			continue
		p["active"] = false
		match p["kind"]:
			"ankh":
				r.stamina = minf(100.0, r.stamina + 45.0)
				r.condition = minf(100.0, r.condition + 10.0)
				emit("pickup", r, "REGENERATION")
			"weapon_drop":
				var pool := ["staff", "baton", "chain", "club", "scepter", "shield"]
				r.weapon = pool[rng.randi() % pool.size()]
				emit("pickup", r, DB.weapons[r.weapon]["name"].to_upper())
			"manuscript":
				r.stats["manuscript"] += 1
				emit("pickup", r, "MANUSCRIPT RECOVERED")
			"prisoner":
				r.stats["prisoners"] += 1
				emit("pickup", r, "PRISONER FREED")
	for s in track.sites:
		if not s["found"] and absf(s["z"] - r.z) < 4.0 and r.x * s["side"] > 1.5:
			s["found"] = true
			r.stats["sites"] += 1
			emit("pickup", r, "SACRED SITE")


func crash(r: Rider, reason: String) -> void:
	if r.state != Rider.State.RIDE or (r.safe > 0.0 and r.condition > 0.0):
		return
	var speed := r.v
	r.stats["crashes"] += 1
	r.state = Rider.State.FLY
	r.body_z = r.z
	r.body_x = r.x
	r.body_y = maxf(r.y, track.ground(r.z)) + 0.8
	r.body_vz = speed * 0.55
	r.body_vx = rng.randf_range(-2.5, 2.5) + r.lv * 0.3
	r.body_vy = 3.0 + speed * 0.07
	r.v = speed * 0.45
	r.airborne = false
	r.lv = 0.0
	r.attack_side = 0
	r.blocking = false
	r.special_t = 0.0
	r.special = ""
	var hurt := (4.0 + speed * 0.14) * (100.0 / r.durability) * (1.0 - 0.14 * r.armor)
	r.condition = maxf(0.0, r.condition - hurt)
	if r.weapon != "fists":
		track.pickups.append({"kind": "weapon_drop", "z": r.z + 12.0, "x": clampf(r.x, -5.0, 5.0), "active": true})
		r.weapon = "fists"
	emit("crash", r, reason)


func fallen(r: Rider, dt: float) -> void:
	# The bike slides to rest on its own.
	if r.v > 0.0:
		r.v = maxf(0.0, r.v - 18.0 * dt)
		r.z += r.v * dt
		r.x = clampf(r.x, -8.0, 8.0)
	r.y = track.ground(r.z)
	r.timer += dt
	match r.state:
		Rider.State.FLY:
			r.body_vy -= GRAVITY * dt
			r.body_y += r.body_vy * dt
			r.body_z += r.body_vz * dt
			r.body_x = clampf(r.body_x + r.body_vx * dt, -10.0, 10.0)
			var g := track.ground(r.body_z)
			if r.body_y <= g:
				r.body_y = g
				r.body_vy = 0.0
				r.body_vz = maxf(0.0, r.body_vz - 30.0 * dt)
				r.body_vx *= 0.9
				if r.body_vz <= 0.1:
					r.state = Rider.State.DOWN
					r.timer = 0.0
		Rider.State.DOWN:
			if r.timer > 0.7:
				if r.condition <= 0.0:
					r.state = Rider.State.WRECKED
					emit("wrecked", r)
				else:
					r.state = Rider.State.RUN
					r.timer = 0.0
		Rider.State.RUN:
			var hurry: bool = r.input["throttle"] or r.human < 0
			var pace := 14.0 if hurry else 9.0
			var to := Vector2(r.x - r.body_x, r.z - r.body_z)
			if to.length() <= pace * dt or r.timer > 5.0:
				r.body_x = r.x
				r.body_z = r.z
				r.state = Rider.State.REMOUNT
				r.timer = 0.0
			else:
				var step_v := to.normalized() * pace * dt
				r.body_x += step_v.x
				r.body_z += step_v.y
				r.body_y = track.ground(r.body_z)
		Rider.State.REMOUNT:
			if r.timer > 0.45 and r.v <= 0.0:
				r.state = Rider.State.RIDE
				r.v = 0.0
				r.x = clampf(r.x, -5.0, 5.0)
				r.stamina = maxf(r.stamina, 60.0)
				r.safe = 2.2
				r.lean = 0.0
				r.ground_vy = 0.0
				emit("remount", r)


func collide_riders() -> void:
	for i in riders.size():
		var a := riders[i]
		if not a.riding():
			continue
		for j in range(i + 1, riders.size()):
			var b := riders[j]
			if not b.riding():
				continue
			var dz := b.z - a.z
			var dx := b.x - a.x
			if absf(dz) > 2.0 or absf(dx) > 1.0:
				continue
			var side := 1.0 if dx >= 0.0 else -1.0
			var total := a.weight + b.weight
			var overlap := 1.0 - absf(dx)
			a.x -= side * overlap * (b.weight / total)
			b.x += side * overlap * (a.weight / total)
			if absf(dz) > 0.9:
				var rear := a if dz > 0.0 else b
				var front := b if dz > 0.0 else a
				if rear.v > front.v:
					var mid := (rear.v + front.v) * 0.5
					rear.v = mid - 1.0
					front.v = mid + 1.0


# ------------------------------------------------------------------ combat
func nearest_side(r: Rider) -> int:
	var best := 1e9
	var side := 1
	for o in riders:
		if o == r or not o.riding():
			continue
		var d := absf(o.z - r.z) + absf(o.x - r.x)
		if d < best:
			best = d
			side = 1 if o.x >= r.x else -1
	return side


func start_attack(r: Rider) -> void:
	var inp: Dictionary = r.input
	if r.attack_side != 0:
		var w: Dictionary = DB.weapons["fists" if r.attack_kick else r.weapon]
		if r.attack_t > float(w["cooldown"]) * 0.8:
			r.attack_side = 0
		return
	if r.cooldown > 0.0 or r.stun > 0.0 or (inp["attack"] == 0 and not inp["kick"]):
		return
	r.attack_kick = inp["kick"]
	r.attack_side = int(inp["attack"]) if inp["attack"] != 0 else nearest_side(r)
	r.attack_t = 0.0
	r.attack_done = false
	var data: Dictionary = DB.weapons["fists" if r.attack_kick else r.weapon]
	r.cooldown = 0.55 if r.attack_kick else float(data["cooldown"])
	r.stats["attacks"] += 1
	emit("swing", r)


func resolve_attack(r: Rider) -> void:
	if r.attack_side == 0 or r.attack_done or not r.riding():
		return
	var w: Dictionary = DB.weapons["fists" if r.attack_kick else r.weapon]
	var windup: float = 0.14 if r.attack_kick else float(w["windup"])
	if r.attack_t < windup:
		return
	if r.attack_t > windup + 0.14:
		r.attack_done = true
		return
	var reach: float = 2.2 if r.attack_kick else float(w["reach"])
	for o in riders:
		if o == r or not o.riding() or o.safe > 0.0 or o.airborne != r.airborne:
			continue
		var dx := (o.x - r.x) * r.attack_side
		if absf(o.z - r.z) > 2.6 or dx < 0.2 or dx > reach:
			continue
		r.attack_done = true
		hit(r, o, w)
		return


func hit(a: Rider, b: Rider, w: Dictionary) -> void:
	if b.dodge > 0.0:
		return
	if b.ally and a.human >= 0:
		a.stats["ally_hits"] += 1
		emit("warn", a, "THAT IS A FRIEND")
	var damage: float = (7.0 if a.attack_kick else float(w["damage"])) * a.power
	var push: float = 4.6 if a.attack_kick else float(w["push"])
	if a.special == "resolve" and a.special_t > 0.0:
		damage *= 1.6
		push *= 1.4
	# Strike someone as they raise a weapon and it is yours.
	if not a.attack_kick and b.attack_side != 0 and not b.attack_done and not b.attack_kick \
			and b.weapon != "fists" and a.weapon == "fists":
		a.weapon = b.weapon
		b.weapon = "fists"
		b.attack_side = 0
		a.stats["disarms"] += 1
		emit("disarm", a, "DISARMED!")
	var guarded := b.blocking
	var shielded := guarded and b.weapon == "shield"
	if guarded:
		damage *= 0.0 if shielded else 0.25
		push *= 0.25
		a.recoil = 0.3
		a.cooldown += 0.25
		emit("block", b)
	else:
		emit("kick" if a.attack_kick else ("zap" if w["effect"] != "" else "hit"), b)
		if not a.attack_kick:
			if w["effect"] == "stun":
				b.stun = 0.55
			elif w["effect"] == "jam":
				b.jam = 2.0
			elif w["effect"] == "heal":
				a.stamina = minf(100.0, a.stamina + 8.0)
	if b.human >= 0:
		damage *= DIFFICULTY[difficulty]["damage"]
	damage *= 1.0 / b.toughness
	if b.special == "resolve" and b.special_t > 0.0:
		damage *= 0.3
		push *= 0.3
	b.stamina -= damage
	b.lv += a.attack_side * push * 2.0 / b.stability
	b.x += a.attack_side * push * 0.18 / b.stability
	b.v *= 0.97
	a.ka = minf(100.0, a.ka + 4.0)
	if b.stamina <= 0.0 and not (b.special == "resolve" and b.special_t > 0.0):
		b.stamina = 0.0
		a.stats["knockdowns"] += 1
		crash(b, "Knocked from the saddle")


# ------------------------------------------------------------------ standings
func rank() -> void:
	var list := riders.filter(func(r): return not r.enforcer)
	list.sort_custom(func(a, b):
		if (a.finish_time >= 0.0) != (b.finish_time >= 0.0):
			return a.finish_time >= 0.0
		if a.finish_time >= 0.0:
			return a.finish_time < b.finish_time
		if (a.state == Rider.State.WRECKED) != (b.state == Rider.State.WRECKED):
			return b.state == Rider.State.WRECKED
		return a.z > b.z)
	for i in list.size():
		list[i].place = i + 1


func standings() -> Array:
	var list := riders.filter(func(r): return not r.enforcer)
	list.sort_custom(func(a, b): return a.place < b.place)
	return list


func check_end(dt: float) -> void:
	var players := humans()
	# Saturnian enforcers arrest a rider caught stopped or on foot.
	for e in riders:
		if not e.enforcer or not e.riding():
			continue
		for p in players:
			var vulnerable := p.state == Rider.State.DOWN or p.state == Rider.State.RUN
			if vulnerable and absf(e.z - p.z) < 4.0 and e.z > 30.0:
				p.state = Rider.State.BUSTED
				emit("busted", p, "SEIZED BY THE CUBE LEGION")
	if survival:
		var p: Rider = players[0]
		clock -= dt
		if p.z >= next_checkpoint:
			checkpoints += 1
			next_checkpoint += 1500.0
			clock += maxf(20.0, 38.0 - checkpoints * 1.6)
			p.condition = minf(100.0, p.condition + 12.0)
			emit("checkpoint", p, "CHECKPOINT %d" % checkpoints)
		if clock <= 0.0 or p.out():
			over = true
			emit("over")
		return
	var done := 0
	for p in players:
		if p.out():
			done += 1
	if done == players.size():
		over_timer += dt
		if over_timer > 3.0:
			over = true
			rank()
			emit("over")
