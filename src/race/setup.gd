class_name RaceSetup
extends RefCounted
## Turns a race configuration into a populated Race. Used by the game and the tests.
##
## config: {mode, track, chapter, length, difficulty, seed, rivals, combat,
##          players: [{character, bike, upgrades, condition, paint}]}


static func build(config: Dictionary) -> Race:
	var mode: String = config["mode"]
	var seed_value: int = config.get("seed", 1)
	var track_id: String = config["track"]
	var track: Track
	if mode == "survival":
		track = Track.endless(track_id, seed_value)
	else:
		track = Track.build(DB.tracks[track_id], config.get("length", 1.0), 1)
	var race := Race.new(track, seed_value)
	race.difficulty = config.get("difficulty", 1)
	race.combat = config.get("combat", mode != "pilgrimage" and mode != "trial")
	race.timed = mode != "pilgrimage"
	race.survival = mode == "survival"
	if race.survival:
		race.clock = 45.0

	var chapter: Dictionary = {}
	if mode == "story":
		chapter = DB.story["chapters"][config["chapter"]]
		if chapter["optional"] != "ally":
			track.place_objective(chapter["optional"])
	elif mode == "pilgrimage":
		track.place_objective("sites")
		track.place_objective("manuscript")
		track.clear_hazards()

	var players: Array = config["players"]
	for i in players.size():
		race.riders.append(player_rider(players[i], i))

	add_rivals(race, config, chapter)

	var density: float = track.def.get("traffic_density", 1.0)
	if mode == "trial":
		density = 0.0
		track.clear_hazards()
		track.pickups.clear()
	elif mode == "pilgrimage":
		density *= 0.35
	elif mode == "championship":
		density *= 0.8 + 0.12 * config["chapter"]
	race.spawn_traffic(density)
	race.grid()
	race.rank()
	return race


static func apply_bike(r: Rider, bike_id: String, upgrades: Dictionary) -> void:
	var b: Dictionary = DB.bikes[bike_id]
	r.bike_id = bike_id
	r.body = b["body"]
	r.top = float(b["top"]) * 0.44704 * (1.0 + 0.03 * int(upgrades.get("engine", 0)))
	r.accel = float(b["accel"]) * (1.0 + 0.07 * int(upgrades.get("engine", 0)))
	r.handling = float(b["handling"]) * (1.0 + 0.04 * int(upgrades.get("tires", 0)))
	r.grip_bonus = 0.2 * int(upgrades.get("tires", 0))
	r.braking = float(b["braking"]) * (1.0 + 0.12 * int(upgrades.get("brakes", 0)))
	r.armor = int(upgrades.get("armor", 0))
	r.durability = float(b["durability"])
	r.weight = float(b["weight"])
	r.stability = float(b["stability"])


static func player_rider(p: Dictionary, index: int) -> Rider:
	var c: Dictionary = DB.characters[p["character"]]
	var r := Rider.new()
	r.human = index
	r.character = p["character"]
	r.name = c["name"]
	r.faction = "brotherhood"
	r.head = c["head"]
	r.suit = Color(c["suit"])
	r.trim = Color(c["trim"])
	apply_bike(r, p["bike"], p.get("upgrades", {}))
	var paint: String = p.get("paint", "")
	r.paint = Color(paint if paint != "" else DB.bikes[p["bike"]]["paint"])
	r.accel *= float(c["accel"])
	r.handling *= float(c["handling"])
	r.power = float(c["power"])
	r.toughness = float(c["toughness"])
	r.weapon = p.get("weapon", c["weapon"])
	r.condition = maxf(10.0, float(p.get("condition", 100.0)))
	return r


static func bikes_of_class(cls: int) -> Array:
	return DB.bikes.keys().filter(func(id): return int(DB.bikes[id]["cls"]) == cls)


static func ai_rider(race: Race, faction_id: String, slot: int, cls: int) -> Rider:
	var f: Dictionary = DB.factions[faction_id]
	var r := Rider.new()
	r.faction = faction_id
	r.name = f["riders"][slot % f["riders"].size()]
	r.head = f["head"]
	r.paint = Color(f["paint"])
	r.suit = Color(f["suit"])
	r.trim = Color(f["trim"])
	var pool := bikes_of_class(cls)
	var bike: String = pool[race.rng.randi() % pool.size()]
	apply_bike(r, bike, {})
	r.skill = float(f["skill"]) * race.rng.randf_range(0.95, 1.02)
	r.aggression = f["aggression"]
	var armed: Array = f["weapons"]
	r.weapon = armed[race.rng.randi() % armed.size()] if race.rng.randf() < 0.35 + 0.08 * cls else "fists"
	r.toughness = 0.75 + 0.07 * cls
	r.stamina = 100.0
	return r


static func add_rivals(race: Race, config: Dictionary, chapter: Dictionary) -> void:
	var mode: String = config["mode"]
	if mode == "trial":
		return
	var cls := 1
	match mode:
		"story":
			cls = Progress.CHAPTER_CLASS[config["chapter"]]
		"championship":
			cls = config["chapter"] + 1
		_:
			cls = int(DB.bikes[config["players"][0]["bike"]]["cls"])
	var order: Array = race.track.def.get("opponents", ["orion"])
	var count: int = config.get("rivals", order.size())
	if mode == "pilgrimage":
		for i in 3:
			var friend := ai_rider(race, "brotherhood" if i < 2 else "pleiadian", i, cls)
			friend.ally = true
			friend.skill *= 0.55
			friend.aggression = 0.0
			friend.weapon = "fists"
			race.riders.append(friend)
		return
	for i in count:
		var r := ai_rider(race, order[i % order.size()], i, cls)
		r.ally = r.faction == "brotherhood"
		# The field is spread: a couple of front runners, the rest beatable.
		r.skill *= 1.0 - 0.012 * ((i * 3) % count)
		# Early roads are gentler; the last ones give nothing away.
		if mode == "story":
			r.skill *= 0.95 + 0.005 * int(config["chapter"])
		race.riders.append(r)
	var ally: String = chapter.get("ally", "")
	if ally != "":
		var a := player_rider({"character": ally, "bike": bikes_of_class(cls)[0]}, -1)
		a.ally = true
		a.escort = true
		a.skill = 1.0
		a.aggression = 0.5
		a.toughness *= 1.2
		race.riders.append(a)
	if race.track.def.get("enforcer", false) and mode != "survival" and config.get("enforcer", true):
		var e := ai_rider(race, "cubelegion", 3, cls)
		e.name = "Enforcer"
		e.enforcer = true
		e.weapon = "shockrod"
		e.paint = Color("#e8e8f0")
		race.riders.append(e)
