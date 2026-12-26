extends Node
## Owns the current screen and the flow between them.

var screen: Node
var pick := {}                 # choices remembered by the free-race screens
var crt := ColorRect.new()


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var material := ShaderMaterial.new()
	material.shader = load("res://src/ui/crt.gdshader")
	crt.material = material
	crt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(crt)
	Settings.changed.connect(apply_video)
	apply_video()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	title()


var stick_held := {}


## An analogue stick moves a menu one step per push, however many events it sends.
func _input(event: InputEvent) -> void:
	if not event is InputEventJoypadMotion or (screen is RaceScreen and not screen.paused):
		return
	var names: Array = {JOY_AXIS_LEFT_X: ["ui_left", "ui_right"], JOY_AXIS_LEFT_Y: ["ui_up", "ui_down"]}.get(event.axis, [])
	get_viewport().set_input_as_handled()
	if names.is_empty():
		return
	var key: int = event.device * 16 + event.axis
	if absf(event.axis_value) < 0.35:
		stick_held[key] = false
	elif absf(event.axis_value) > 0.6 and not stick_held.get(key, false):
		stick_held[key] = true
		var step := InputEventAction.new()
		step.action = names[1 if event.axis_value > 0.0 else 0]
		step.pressed = true
		Input.parse_input_event(step)


func apply_video() -> void:
	var size := Vector2i(398 if Settings.values["widescreen"] else 320, 240 if Settings.values["tall"] else 224)
	var window := get_window()
	if window.content_scale_size != size:
		window.content_scale_size = size
	if DisplayServer.get_name() != "headless":
		var mode := Window.MODE_FULLSCREEN if Settings.values["fullscreen"] else Window.MODE_WINDOWED
		if window.mode != mode:
			window.mode = mode
	crt.visible = Settings.values["crt"]
	crt.size = Vector2(size)


func show_screen(next: Node) -> void:
	if screen != null:
		screen.process_mode = Node.PROCESS_MODE_DISABLED
		screen.hide()
		screen.queue_free()
	if "app" in next:
		next.app = self
	screen = next
	add_child(next)


func title() -> void:
	show_screen(TitleScreen.new())


func main_menu() -> void:
	show_screen(Menus.main_menu(self))


func open(name: String) -> void:
	match name:
		"hall":
			show_screen(Menus.hall(self))
		"garage":
			show_screen(Menus.garage(self, open.bind("hall")))
		"dealer":
			show_screen(Menus.dealer(self))
		"characters":
			show_screen(Menus.characters(self, open.bind("hall")))
		"path":
			show_screen(Menus.rider_path(self))
		"factions":
			show_screen(Menus.factions(self))
		"manuscripts":
			show_screen(Menus.manuscripts(self))
		"saves":
			show_screen(Menus.saves(self))
		"options":
			show_screen(Menus.options(self, main_menu))
		"credits":
			show_screen(Menus.credits(self))
		"controls1":
			show_screen(Menus.controls(self, "p1"))
		"controls2":
			show_screen(Menus.controls(self, "p2"))
		"championship":
			show_screen(Menus.championship(self))
		"quick", "trial", "pilgrimage", "survival", "versus":
			show_screen(Menus.race_setup(self, name))


func open_garage(back: Callable) -> void:
	show_screen(Menus.garage(self, back))


func open_characters(back: Callable) -> void:
	show_screen(Menus.characters(self, back))


func cutscene(lines: Array, theme_id: String, music: String, then: Callable) -> void:
	var c := Cutscene.new()
	c.lines = lines
	c.theme_id = theme_id
	c.music = music
	c.finished = then
	show_screen(c)


func story_menu() -> void:
	if not Save.profile["prologue_seen"]:
		Save.profile["prologue_seen"] = true
		Save.write()
		cutscene(DB.story["prologue"], "veil", "temple", story_menu)
		return
	show_screen(Menus.campaign_map(self))


func campaign_player(track_length_mult := 1.0) -> Dictionary:
	var p: Dictionary = Save.profile
	var owned: Dictionary = p["bikes"][p["bike"]]
	return {"character": p["character"], "bike": p["bike"], "upgrades": owned, "condition": owned["condition"], "paint": owned["paint"]}


func chapter(index: int) -> void:
	var ch: Dictionary = DB.story["chapters"][index]
	var goal: String = ("Win the race" if int(ch["place"]) == 1 else "Finish in the first %d" % int(ch["place"]))
	var config := {"mode": "story", "track": ch["track"], "chapter": index, "difficulty": Settings.values["difficulty"],
		"length": 1.0 + index * 0.04, "seed": 100 + index, "goal": goal}
	cutscene(ch["intro"], DB.tracks[ch["track"]]["theme"], "temple", func():
		config["players"] = [campaign_player()]
		start_race(config))


func championship_race(division: int, track: String) -> void:
	start_race({"mode": "championship", "track": track, "chapter": division, "difficulty": Settings.values["difficulty"],
		"length": Progress.DIVISIONS[division]["length"], "seed": randi(), "goal": "Finish in the first 3", "players": [campaign_player()]})


func free_race(mode: String) -> void:
	var owned: Dictionary = Save.profile["bikes"].get(pick["bike"], {})
	var players := [{"character": pick["character"], "bike": pick["bike"], "upgrades": owned, "paint": owned.get("paint", "")}]
	if mode == "versus":
		players.append({"character": pick["character2"], "bike": pick["bike2"]})
	start_race({"mode": mode, "track": pick["track"], "difficulty": Settings.values["difficulty"],
		"seed": randi() if mode != "trial" else 1, "players": players})


func start_race(config: Dictionary) -> void:
	# A restarted or continued campaign race takes the machine as it now stands.
	if config["mode"] in ["story", "championship"]:
		config["players"] = [campaign_player()]
	var r := RaceScreen.new()
	r.setup(config)
	show_screen(r)


func abandon_race(config: Dictionary, condition: float) -> void:
	if config["mode"] in ["story", "championship"]:
		var p: Dictionary = Save.profile
		p["bikes"][p["bike"]]["condition"] = maxf(30.0, condition)
		Save.write()
	leave_race(config)


func leave_race(config: Dictionary) -> void:
	match config["mode"]:
		"story":
			story_menu()
		"championship":
			open("championship")
		_:
			open(config["mode"])


func race_finished(config: Dictionary, result: Dictionary) -> void:
	var p: Dictionary = Save.profile
	if config["mode"] == "survival":
		p["survival_best"] = maxf(p["survival_best"], result["distance"])
	var outcome := {"success": result["finished"], "money": 0, "points": 0, "lines": []}
	if config["mode"] == "pilgrimage":
		if result["stats"]["sites"] > 0 and not p["sites"].has(config["track"]):
			p["sites"].append(config["track"])
			p["points"] = int(p["points"]) + 15 * int(result["stats"]["sites"])
			outcome["points"] = 15 * int(result["stats"]["sites"])
		if result["stats"]["manuscript"] > 0 and not p["manuscripts"].has(config["track"]):
			p["manuscripts"].append(config["track"])
			p["points"] = int(p["points"]) + 50
			outcome["points"] += 50
			outcome["lines"].append("Manuscript: " + DB.manuscripts[config["track"]][0])
		outcome["success"] = true
	elif config["mode"] != "versus":
		outcome = Progress.settle(p, result)
	Save.write()
	var res := Results.new()
	res.config = config
	res.result = result
	res.outcome = outcome
	show_screen(res)


func after_results(config: Dictionary, _result: Dictionary, outcome: Dictionary) -> void:
	if config["mode"] == "story" and outcome["success"]:
		var index: int = config["chapter"]
		var ch: Dictionary = DB.story["chapters"][index]
		var last: bool = index == DB.story["chapters"].size() - 1
		cutscene(ch["outro"], "sanctuary" if last else DB.tracks[ch["track"]]["theme"], "liberation" if last else "temple", story_menu)
	else:
		leave_race(config)
