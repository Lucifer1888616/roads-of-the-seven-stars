extends Node
## Saves pictures of the game for review:
## xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --path . res://tests/shots.tscn -- <dir> [set]

var dir := "user://shots"
var main


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		dir = args[0]
	var which: String = args[1] if args.size() > 1 else "all"
	DirAccess.make_dir_recursive_absolute(dir)
	Settings.persist = false
	Save.persist = false
	Save.profile = Progress.new_profile()
	Save.profile["prologue_seen"] = true
	Save.profile["money"] = 9000
	main = load("res://src/main.gd").new()
	add_child(main)
	await frames(30)
	if which in ["all", "menus"]:
		await snap("title")
		main.main_menu()
		await frames(20)
		await snap("temple")
		for name in ["garage", "dealer", "characters", "factions", "championship", "quick", "options", "credits", "path", "manuscripts"]:
			main.open(name)
			await frames(15)
			await snap(name)
		main.story_menu()
		await frames(15)
		await snap("map")
		main.cutscene(DB.story["prologue"].slice(3), "veil", "temple", main.main_menu)
		await frames(150)
		await snap("cutscene")
	if which in ["all", "tracks"]:
		for id in DB.TRACK_ORDER:
			await ride(id, 640)
			await snap("track_" + id)
	if which in ["all", "action"]:
		await ride("nile", 215)
		await snap("start")
		var race: Race = main.screen.race
		var p: Rider = race.humans()[0]
		var foe: Rider = race.riders[1]
		foe.z = p.z + 0.5
		foe.x = p.x + 1.7
		foe.v = p.v
		p.weapon = "staff"
		p.input["attack"] = 1
		race.start_attack(p)
		p.attack_t = 0.17
		main.screen.views[0].advance(0.001)
		main.screen.set_physics_process(false)
		await frames(3)
		await snap("combat")
		main.screen.set_physics_process(true)
		race.crash(p, "Knocked from the saddle")
		await frames(35)
		await snap("crash")
		await frames(100)
		await snap("run_back")
		race.over = true
		await frames(90)
		await snap("results")
		Settings.values["widescreen"] = true
		main.apply_video()
		main.pick = {}
		main.open("versus")
		await frames(5)
		main.free_race("versus")
		await drive(520)
		await snap("versus_wide")
	get_tree().quit()


func ride(track: String, n: int) -> void:
	var cls := 2
	main.start_race({"mode": "quick", "track": track, "difficulty": 1, "seed": 3,
		"players": [{"character": "moshe", "bike": RaceSetup.bikes_of_class(cls)[0]}]})
	await drive(n)


func drive(n: int) -> void:
	for i in n:
		if main.screen is RaceScreen:
			for p in main.screen.race.humans():
				for a in ["accel", "brake", "left", "right"]:
					Input.action_release("p%d_%s" % [p.human + 1, a])
				RaceAI.drive(main.screen.race, p, 1.0 / 60.0)
				Input.action_press("p%d_accel" % (p.human + 1))
				var s: float = p.input["steer"]
				if absf(s) > 0.15:
					Input.action_press("p%d_%s" % [p.human + 1, "right" if s > 0 else "left"], minf(1.0, absf(s)))
		await get_tree().process_frame


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
