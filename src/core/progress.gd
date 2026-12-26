class_name Progress
extends RefCounted
## Money, motorcycles, ranks and the two campaigns. Pure functions on a profile.

const VERSION := 1
const UPGRADES := ["engine", "tires", "brakes", "armor"]
const UPGRADE_NAMES := {"engine": "Engine", "tires": "Tyres", "brakes": "Brakes", "armor": "Armour"}
const MAX_LEVEL := 3
const PAINTS := {"Factory": "", "Emerald": "#20b070", "Ivory": "#e8e0c8", "Gold": "#e8b830", "Lapis": "#3048c0",
	"Turquoise": "#30c8c0", "Crimson": "#c02820", "Violet": "#8040c0", "Obsidian": "#383040", "Silver": "#b8c0d0", "Amber": "#e89020"}
const CLASS_CHAPTER := [0, 2, 4, 7, 10]
const CHAPTER_CLASS := [1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 5]
const DIVISIONS := [
	{"name": "Initiate Road", "tracks": ["nile", "hyperborea", "orion", "coast", "agartha"], "length": 1.0},
	{"name": "Disciple Road", "tracks": ["mars", "nile", "sanctuary", "mantid", "coast"], "length": 1.15},
	{"name": "Guardian Road", "tracks": ["hyperborea", "terran", "agartha", "orion", "mars"], "length": 1.3},
	{"name": "Celestial Road", "tracks": ["saturn", "veil", "mantid", "sanctuary", "terran"], "length": 1.45},
	{"name": "Champion's Road", "tracks": ["liberation", "saturn", "veil", "mars", "coast"], "length": 1.6},
]
const PLACE_SHARE := [1.0, 0.7, 0.5, 0.3, 0.22, 0.16, 0.12, 0.1, 0.1, 0.1]


static func new_profile() -> Dictionary:
	return {"version": VERSION, "money": 1200, "bike": "nile_runner", "bikes": {"nile_runner": new_bike()},
		"character": "moshe", "unlocked": ["moshe"], "chapter": 0, "prologue_seen": false, "division": 0, "qualified": [],
		"points": 0, "manuscripts": [], "sites": [], "records": {}, "insignia": "brotherhood", "survival_best": 0.0,
		"liberated": false}


## Fill anything an older or hand-edited save is missing.
static func upgrade_profile(data: Dictionary) -> Dictionary:
	var out := new_profile()
	for k in out:
		if data.has(k) and typeof(data[k]) == typeof(out[k]):
			out[k] = data[k]
		elif data.has(k) and typeof(out[k]) == TYPE_INT and typeof(data[k]) == TYPE_FLOAT:
			out[k] = int(data[k])
		elif data.has(k) and typeof(out[k]) == TYPE_FLOAT and typeof(data[k]) == TYPE_INT:
			out[k] = float(data[k])
	for id in out["bikes"].keys():
		if not DB.bikes.has(id):
			out["bikes"].erase(id)
			continue
		var b := new_bike()
		b.merge(out["bikes"][id], true)
		for u in UPGRADES:
			b[u] = clampi(int(b[u]), 0, MAX_LEVEL)
		out["bikes"][id] = b
	if not out["bikes"].has(out["bike"]):
		if out["bikes"].is_empty():
			out["bikes"]["nile_runner"] = new_bike()
		out["bike"] = out["bikes"].keys()[0]
	if not DB.characters.has(out["character"]):
		out["character"] = "moshe"
	out["chapter"] = clampi(out["chapter"], 0, DB.story["chapters"].size())
	out["division"] = clampi(out["division"], 0, DIVISIONS.size())
	return out


static func new_bike() -> Dictionary:
	return {"condition": 100.0, "engine": 0, "tires": 0, "brakes": 0, "armor": 0, "paint": ""}


static func max_class(p: Dictionary) -> int:
	var best := 1
	for c in 5:
		if int(p["chapter"]) >= CLASS_CHAPTER[c]:
			best = c + 1
	return maxi(best, mini(5, int(p["division"]) + 1))


static func can_buy(p: Dictionary, id: String) -> String:
	var bike: Dictionary = DB.bikes[id]
	if p["bikes"].has(id):
		return "Already in your garage"
	if int(bike["cls"]) > max_class(p):
		return "Class %d not yet open to you" % int(bike["cls"])
	if int(p["money"]) < int(bike["price"]):
		return "Not enough money"
	return ""


static func buy(p: Dictionary, id: String) -> bool:
	if can_buy(p, id) != "":
		return false
	p["money"] = int(p["money"]) - int(DB.bikes[id]["price"])
	p["bikes"][id] = new_bike()
	p["bike"] = id
	return true


static func sell_value(p: Dictionary, id: String) -> int:
	var value: float = float(DB.bikes[id]["price"]) * 0.5
	value -= repair_cost(p, id)
	return maxi(0, int(value))


static func sell(p: Dictionary, id: String) -> bool:
	if not p["bikes"].has(id) or p["bikes"].size() < 2:
		return false
	p["money"] = int(p["money"]) + sell_value(p, id)
	p["bikes"].erase(id)
	if p["bike"] == id:
		p["bike"] = p["bikes"].keys()[0]
	return true


static func upgrade_cost(p: Dictionary, id: String, kind: String) -> int:
	var level := int(p["bikes"][id][kind])
	if level >= MAX_LEVEL:
		return 0
	return int((350 + float(DB.bikes[id]["price"]) * 0.08) * (level + 1))


static func upgrade(p: Dictionary, id: String, kind: String) -> bool:
	var cost := upgrade_cost(p, id, kind)
	if cost <= 0 or int(p["money"]) < cost:
		return false
	p["money"] = int(p["money"]) - cost
	p["bikes"][id][kind] = int(p["bikes"][id][kind]) + 1
	return true


static func repair_cost(p: Dictionary, id: String) -> int:
	var damage: float = 100.0 - float(p["bikes"][id]["condition"])
	return int(ceil(damage * (4.0 + int(DB.bikes[id]["cls"]) * 3.0)))


static func repair(p: Dictionary, id: String) -> bool:
	var cost := repair_cost(p, id)
	if cost <= 0 or int(p["money"]) < cost:
		return false
	p["money"] = int(p["money"]) - cost
	p["bikes"][id]["condition"] = 100.0
	return true


static func rank_index(p: Dictionary) -> int:
	var at := 0
	for i in DB.ranks.size():
		if int(p["points"]) >= int(DB.ranks[i][1]):
			at = i
	return at


static func rank_name(p: Dictionary) -> String:
	return DB.ranks[rank_index(p)][0]


static func unlocked_tracks(p: Dictionary) -> Array:
	if p["liberated"]:
		return DB.TRACK_ORDER + Array(DB.custom)
	var n := maxi(3, int(p["chapter"]) + 1)
	var out: Array = DB.TRACK_ORDER.slice(0, n)
	for d in mini(int(p["division"]) + 1, DIVISIONS.size()):
		for t in DIVISIONS[d]["tracks"]:
			if d < int(p["division"]) and not out.has(t):
				out.append(t)
	out.append_array(DB.custom)
	return out


static func unlock_character(p: Dictionary, id: String) -> bool:
	if p["unlocked"].has(id):
		return false
	p["unlocked"].append(id)
	return true


## Applies a finished race to the profile and returns lines for the results screen.
## result: {mode, track, chapter, place, finished, time, condition, stats, ally_ok, busted, wrecked, field}
static func settle(p: Dictionary, result: Dictionary) -> Dictionary:
	var lines: Array = []
	var mode: String = result["mode"]
	var finished: bool = result["finished"]
	var place: int = result["place"]
	var stats: Dictionary = result["stats"]
	var bike: String = p["bike"]
	var success := false
	var money := 0
	var points := 0
	if mode == "story" or mode == "championship":
		p["bikes"][bike]["condition"] = clampf(float(result["condition"]), 0.0, 100.0)
	if finished and mode != "pilgrimage":
		points += 30 + (20 if place == 1 else 0)

	if mode == "story":
		var index: int = result["chapter"]
		var ch: Dictionary = DB.story["chapters"][index]
		success = finished and place <= int(ch["place"]) and (ch["ally"] == "" or result["ally_ok"])
		var prize := int((2200 + index * 1100) * PLACE_SHARE[clampi(place - 1, 0, 9)]) if finished else 0
		money += prize
		var bonus := false
		match ch["optional"]:
			"manuscript":
				if int(stats["manuscript"]) > 0:
					bonus = true
					if not p["manuscripts"].has(ch["track"]):
						p["manuscripts"].append(ch["track"])
						points += 50
					lines.append("Manuscript: " + DB.manuscripts[ch["track"]][0])
			"sites":
				if int(stats["sites"]) > 0:
					points += 15 * int(stats["sites"])
					bonus = int(stats["sites"]) >= 3
					lines.append("Sacred sites honoured: %d of 3" % int(stats["sites"]))
			"prisoners":
				if int(stats["prisoners"]) > 0:
					points += 10 * int(stats["prisoners"])
					bonus = int(stats["prisoners"]) >= 3
					lines.append("Prisoners freed: %d of 5" % int(stats["prisoners"]))
			"ally":
				if result["ally_ok"] and finished:
					bonus = true
					points += 40
					lines.append("Your companion arrived safely")
				else:
					lines.append("Your companion did not arrive")
		if success and bonus:
			money += 600 + index * 200
			points += 40
		if success and index == int(p["chapter"]):
			p["chapter"] = index + 1
			if index == 1 and unlock_character(p, "jacob"):
				lines.append("Sir Jacob is now playable")
			if index == 2 and unlock_character(p, "sean"):
				lines.append("Master Sean is now playable")
			if p["chapter"] >= DB.story["chapters"].size():
				p["liberated"] = true
				points += 200
	elif mode == "championship":
		var d: int = result["chapter"]
		var div: Dictionary = DIVISIONS[d]
		money = int((1400 + d * 2600) * PLACE_SHARE[clampi(place - 1, 0, 9)]) if finished else 0
		success = finished and place <= 3
		if success and d == int(p["division"]) and not p["qualified"].has(result["track"]):
			p["qualified"].append(result["track"])
			if p["qualified"].size() >= div["tracks"].size():
				p["division"] = d + 1
				p["qualified"] = []
				points += 100
				lines.append("Division complete: " + div["name"])
				if d >= 0 and unlock_character(p, "jacob"):
					lines.append("Sir Jacob is now playable")
				if d >= 1 and unlock_character(p, "sean"):
					lines.append("Master Sean is now playable")
	else:
		success = finished

	var rank_before := rank_index(p)
	p["money"] = int(p["money"]) + money
	p["points"] = int(p["points"]) + points
	if result.get("busted", false):
		var fine := mini(int(p["money"]), 300 + int(p["money"]) / 20)
		if mode == "story" or mode == "championship":
			p["money"] = int(p["money"]) - fine
			lines.append("The Legion takes a fine of $%d" % fine)
	# Never strand a rider: the brotherhood patches a machine nobody can pay for.
	if (mode == "story" or mode == "championship") and float(p["bikes"][bike]["condition"]) < 30.0 \
			and int(p["money"]) < repair_cost(p, bike):
		p["bikes"][bike]["condition"] = 30.0
		lines.append("The brotherhood patches your machine")
	if rank_index(p) > rank_before:
		lines.append("New rank: " + rank_name(p))
	return {"success": success, "money": money, "points": points, "lines": lines}
