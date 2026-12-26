extends Node
## Read-only game content, loaded from data/*.json.

const TRACK_ORDER := ["nile", "hyperborea", "agartha", "mars", "orion", "sanctuary",
	"coast", "mantid", "saturn", "terran", "veil", "liberation"]

var factions: Dictionary
var weapons: Dictionary
var characters: Dictionary
var bikes: Dictionary
var classes: Array
var scenery: Dictionary
var story: Dictionary
var manuscripts: Dictionary
var ranks: Array
var tracks: Dictionary = {}
var custom: Array[String] = []


func _init() -> void:
	factions = load_json("res://data/factions.json")
	weapons = load_json("res://data/weapons.json")
	characters = load_json("res://data/characters.json")
	bikes = load_json("res://data/bikes.json")
	classes = load_json("res://data/classes.json")
	scenery = load_json("res://data/scenery.json")
	story = load_json("res://data/story.json")
	manuscripts = load_json("res://data/manuscripts.json")
	ranks = load_json("res://data/ranks.json")
	for id in TRACK_ORDER:
		tracks[id] = load_json("res://data/tracks/%s.json" % id)
	load_custom_tracks("user://tracks")


## Extra roads dropped into the user folder appear in Quick Race and Time Trial.
func load_custom_tracks(folder: String) -> void:
	var dir := DirAccess.open(folder)
	if dir == null:
		return
	for file in dir.get_files():
		if not file.ends_with(".json"):
			continue
		var def = load_json(folder.path_join(file))
		var id := "user_" + file.get_basename()
		var problem := track_problem(def)
		if problem != "":
			push_warning("Skipping track %s: %s" % [file, problem])
			continue
		def["id"] = id
		tracks[id] = def
		custom.append(id)


## Empty string if a definition can be raced.
func track_problem(def) -> String:
	if not def is Dictionary:
		return "not a JSON object"
	for key in ["name", "theme", "music", "colors", "sections", "opponents", "blurb"]:
		if not def.has(key):
			return "missing " + key
	if not ResourceLoader.exists("res://assets/bg/%s_sky.png" % str(def["theme"])):
		return "unknown theme"
	for key in ["ground", "road", "rumble"]:
		if not def["colors"] is Dictionary or not def["colors"].get(key) is Array or def["colors"][key].size() < 2:
			return "colors." + key + " needs two colours"
	if not def["colors"].has("lane") or not def["colors"].has("fog"):
		return "colors.lane and colors.fog are required"
	var total := 0
	if not def["sections"] is Array or def["sections"].is_empty():
		return "no sections"
	for s in def["sections"]:
		if not s is Array or s.size() != 3 or int(s[0]) < 4:
			return "each section is [segments >= 4, curve, hill]"
		total += int(s[0])
	if total < 300 or total > 20000:
		return "total segments must be 300 to 20000"
	if not def["opponents"] is Array or def["opponents"].is_empty():
		return "no opponents"
	for f in def["opponents"]:
		if not factions.has(f):
			return "unknown faction " + str(f)
	for h in def.get("hazards", []):
		if not h is Array or h.size() < 2 or not h[0] in ["debris", "barrier", "oil", "drift"] or (h[0] == "drift" and h.size() < 3):
			return "bad hazard entry"
	return ""


static func load_json(path: String):
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if parsed == null:
		push_error("Cannot read " + path)
		return {}
	return parsed
