class_name RaceAI
extends RefCounted
## Opponents: pick a line, respect the bends, use the slipstream, start fights.

const LANES := [-4.2, -2.2, 0.0, 2.2, 4.2]


static func drive(race: Race, r: Rider, dt: float) -> void:
	var inp: Dictionary = r.input
	inp["attack"] = 0
	inp["kick"] = false
	inp["special"] = false
	if not r.riding():
		inp["throttle"] = true
		return
	var diff: Dictionary = Race.DIFFICULTY[race.difficulty]
	var player: Rider = null
	for p in race.riders:
		if p.human == 0:
			player = p

	r.think -= dt
	if r.think <= 0.0:
		r.think = 0.18 + race.rng.randf() * 0.14
		r.lane = choose_lane(race, r, player)
		# Raise a guard when somebody alongside is winding up.
		inp["block"] = false
		if race.combat:
			for o in race.riders:
				if o != r and o.attack_side != 0 and not o.attack_done and absf(o.z - r.z) < 2.5 \
						and absf(o.x - r.x) < 3.0 and race.rng.randf() < (r.skill - 0.7) * 0.9:
					inp["block"] = true

	var target := r.top * r.skill * float(diff["speed"])
	if player != null and not r.enforcer:
		var gap := r.z - player.z
		# A gentle rubber band keeps the pack together without cheating past the bike's limit.
		target *= 1.0 - clampf(gap / 2500.0, -0.07, 0.09)
	if r.enforcer and player != null:
		target = r.top if r.z < player.z + 2.0 else player.v * 0.6
		if player.off_bike():
			r.lane = clampf(player.x, -5.0, 5.0)
			if r.z > player.z - 30.0:
				target = minf(target, maxf(0.0, (player.z - r.z) * 1.2))
	var bend := absf(race.track.bend_ahead(r.z, 20.0 + r.v * 0.8))
	if bend > 1.0:
		var authority := 9.0 * r.handling * race.grip_of(r)
		target = minf(target, 60.0 * sqrt(authority * 1.05 / (bend * 1.2)))
	inp["throttle"] = r.v < target
	inp["brake"] = r.v > target + 6.0
	var push := race.track.curve_at(r.z) * pow(r.v / 60.0, 2.0) * 1.2
	inp["steer"] = clampf((r.lane - r.x) * 0.55 + push / (9.0 * r.handling), -1.0, 1.0)

	if race.combat and r.cooldown <= 0.0 and race.time > 4.0:
		for o in race.riders:
			if o == r or not o.riding() or o.enforcer:
				continue
			var hostile := o.faction != r.faction and not (r.ally and (o.human >= 0 or o.ally))
			if not hostile:
				continue
			var dx := o.x - r.x
			if absf(o.z - r.z) < 1.9 and absf(dx) > 0.3 and absf(dx) < float(DB.weapons[r.weapon]["reach"]):
				if race.rng.randf() < r.aggression * float(diff["aggro"]) * dt * 3.0:
					if absf(dx) < 2.0 and race.rng.randf() < 0.25:
						inp["kick"] = true
					else:
						inp["attack"] = 1 if dx > 0.0 else -1
					break


static func choose_lane(race: Race, r: Rider, player: Rider) -> float:
	var best := r.lane
	var best_score := -1e9
	var oncoming: bool = race.track.def.get("oncoming", true)
	var sight := 20.0 + r.v * 1.6
	for lane in LANES:
		var score := -absf(lane - r.x) * 0.5 + race.rng.randf() * 1.2
		for t in race.traffic:
			var dz: float = t["z"] - r.z
			var closing: float = r.v - t["speed"]
			if dz > -3.0 and closing > 0.0 and dz < sight * (1.0 + absf(t["speed"]) / 30.0) and absf(t["x"] - lane) < 2.2:
				score -= 40.0 * r.skill / (1.0 + dz / 25.0)
		for h in race.track.hazards_between(r.z, r.z + sight):
			if h["kind"] == "drift":
				h["x"] = race.drift_x(h)
			var dz: float = h["z"] - r.z
			if h["active"] and dz > 0.0 and dz < sight and absf(h["x"] - lane) < 1.6:
				score -= 12.0 * r.skill / (1.0 + dz / 30.0)
		if oncoming and lane < -1.0:
			score -= 2.0
		for o in race.riders:
			if o == r or not o.riding():
				continue
			var dz := o.z - r.z
			if dz > 2.0 and dz < 18.0 and absf(o.x - lane) < 1.0:
				score += 1.5
		if player != null and not r.ally and race.combat and player.riding() and absf(player.z - r.z) < 6.0:
			score += r.aggression * maxf(0.0, 4.0 - absf(absf(player.x - lane) - 1.6) * 2.0)
		if score > best_score:
			best_score = score
			best = lane
	return best
