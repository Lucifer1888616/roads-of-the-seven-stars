extends Node
## Headless checks:  godot --headless --fixed-fps 60 --path . res://tests/test.tscn

var failures := 0
var checks := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _ready() -> void:
	Settings.persist = false
	Save.persist = false
	Save.profile = Progress.new_profile()
	test_data()
	test_races()
	test_crash_and_combat()
	test_economy()
	test_campaign_rules()
	test_custom_tracks()
	test_performance()
	await test_screens()
	await test_input()
	print("%d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func test_data() -> void:
	check(DB.tracks.size() == 12, "twelve tracks")
	check(DB.bikes.size() == 20, "twenty bikes")
	for c in range(1, 6):
		check(RaceSetup.bikes_of_class(c).size() == 4, "four bikes in class %d" % c)
	for id in DB.tracks:
		var d: Dictionary = DB.tracks[id]
		for rule in d["scenery"]:
			for s in rule["sprites"]:
				check(DB.scenery.has(s) and Art.tex("scenery/%s.png" % s) != null, "%s scenery %s" % [id, s])
		for mark in d["landmarks"]:
			check(DB.scenery.has(mark[1]), "%s landmark %s" % [id, mark[1]])
		for f in d["opponents"]:
			check(DB.factions.has(f), "%s faction %s" % [id, f])
		for k in d["traffic"]:
			check(Art.tex("sprites/%s_rear.png" % k) != null, "%s traffic %s" % [id, k])
		for h in d["hazards"]:
			var art: String = h[2] if h[0] == "drift" else h[0]
			check(Art.tex("scenery/%s.png" % art) != null, "%s hazard %s" % [id, art])
		for layer in ["sky", "far", "near"]:
			check(Art.tex("bg/%s_%s.png" % [d["theme"], layer]) != null, "%s background %s" % [id, layer])
		check(ResourceLoader.exists("res://assets/music/%s.ogg" % d["music"]), "%s music" % id)
	for b in DB.bikes.values():
		for h in ["human", "nordic", "reptile", "mantid", "cyborg"]:
			check(Art.tex("sprites/%s_%s.png" % [b["body"], h]) != null, "sheet %s %s" % [b["body"], h])
	for f in DB.factions.values():
		for w in f["weapons"]:
			check(DB.weapons.has(w), "weapon " + w)
		check(Art.tex("portraits/%s.png" % f["portrait"]) != null, "portrait " + f["portrait"])
	check(DB.story["chapters"].size() == 12, "twelve chapters")
	for ch in DB.story["chapters"]:
		check(DB.tracks.has(ch["track"]) and DB.manuscripts.has(ch["track"]), "chapter track " + ch["track"])
		for line in ch["intro"] + ch["outro"]:
			check(line["who"] == "" or line["who"] == "minhapi" or Art.tex("portraits/%s.png" % line["who"]) != null, "speaker " + line["who"])
			check(Pix.lines_of(line["text"], 48).size() <= 4, "dialogue fits: " + line["text"])
	var goddess := load("res://assets/portraits/minhapi.png")
	check(goddess != null, "Min-Hapi portrait")


## Lets the opponent AI drive the player and returns when the race ends.
func run(config: Dictionary, limit := 420.0) -> Race:
	var race := RaceSetup.build(config)
	var p: Rider = race.humans()[0]
	p.skill = 1.0
	var t := 0.0
	while not race.over and t < limit:
		if p.riding():
			RaceAI.drive(race, p, 1.0 / 60.0)
		else:
			p.input["throttle"] = true
		race.step(1.0 / 60.0)
		race.events.clear()
		t += 1.0 / 60.0
	return race


func test_races() -> void:
	var places := []
	for i in 12:
		var ch: Dictionary = DB.story["chapters"][i]
		var cls: int = Progress.CHAPTER_CLASS[i]
		var bike: String = RaceSetup.bikes_of_class(cls)[1]
		var race := run({"mode": "story", "track": ch["track"], "chapter": i, "length": 1.0 + i * 0.04, "seed": 100 + i, "difficulty": 1,
			"players": [{"character": "moshe", "bike": bike}]})
		var p: Rider = race.humans()[0]
		check(race.over, "%s race ends" % ch["track"])
		check(p.state == Rider.State.FINISHED or p.state == Rider.State.BUSTED or p.state == Rider.State.WRECKED, "%s player resolves" % ch["track"])
		check(not is_nan(p.z) and not is_nan(p.x) and not is_nan(p.y), "%s no NaN" % ch["track"])
		var finished_rivals := race.riders.filter(func(r): return r.human < 0 and r.z > race.track.length * 0.6 and not r.enforcer).size()
		check(finished_rivals >= 4, "%s rivals keep up (%d)" % [ch["track"], finished_rivals])
		places.append("%s: %s in %s, %d falls, bike %d%%, state %d" % [ch["track"], Pix.ordinal(p.place), Pix.clock(p.finish_time), p.stats["crashes"], int(p.condition), p.state])
	for line in places:
		print("  autopilot ", line)
	for mode in ["quick", "trial", "pilgrimage", "versus"]:
		var players := [{"character": "moshe", "bike": "nile_runner"}]
		if mode == "versus":
			players.append({"character": "jacob", "bike": "emerald_scout"})
		var race := run({"mode": mode, "track": "nile", "seed": 4, "players": players}, 200.0)
		check(race.humans()[0].z > 1000.0, mode + " makes progress")
		if mode == "trial":
			check(race.riders.size() == 1 and race.traffic.is_empty(), "trial is alone on the road")
		if mode == "pilgrimage":
			check(not race.combat and race.track.sites.size() == 3, "pilgrimage is peaceful with shrines")
	var survival := run({"mode": "survival", "track": "veil", "seed": 9, "players": [{"character": "sean", "bike": "nile_runner"}]}, 300.0)
	check(survival.checkpoints >= 1, "survival reaches a checkpoint (%d)" % survival.checkpoints)


func duel() -> Race:
	var race := Race.new(Track.build(DB.tracks["nile"]), 1)
	for i in 2:
		var r := Rider.new()
		RaceSetup.apply_bike(r, "nile_runner", {})
		r.human = i
		r.z = 40.0
		r.x = -0.8 + i * 1.6
		race.riders.append(r)
	race.countdown = 0.0
	return race


func steps(race: Race, seconds: float) -> void:
	for i in int(seconds * 60):
		race.step(1.0 / 60.0)


func test_crash_and_combat() -> void:
	var race := duel()
	var a := race.riders[0]
	var b := race.riders[1]
	a.input["attack"] = 1
	steps(race, 0.25)
	check(b.stamina < 95.0, "a strike to the right lands (%d)" % int(b.stamina))
	a.input["attack"] = 0
	steps(race, 0.6)
	var before := b.stamina
	b.x = a.x + 1.6
	b.input["block"] = true
	a.input["attack"] = 1
	steps(race, 0.25)
	check(before - b.stamina < 4.0, "guarding softens a blow")
	race = duel()
	a = race.riders[0]
	b = race.riders[1]
	b.weapon = "chain"
	b.input["attack"] = -1
	steps(race, 0.05)
	a.input["attack"] = 1
	steps(race, 0.15)
	check(a.weapon == "chain" and b.weapon == "fists", "a well-timed blow disarms")
	race = duel()
	a = race.riders[0]
	b = race.riders[1]
	b.stamina = 3.0
	a.input["attack"] = 1
	steps(race, 0.25)
	check(b.off_bike(), "no stamina means a fall")
	check(a.stats["knockdowns"] == 1, "knockdown counted")
	b.input["throttle"] = true
	steps(race, 12.0)
	check(b.riding(), "the fallen rider runs back and remounts (state %d)" % b.state)
	b.safe = 0.0
	b.condition = 2.0
	b.v = 40.0
	race.crash(b, "")
	steps(race, 8.0)
	check(b.state == Rider.State.WRECKED, "a spent machine is wrecked")
	race = duel()
	a = race.riders[0]
	a.v = 50.0
	race.track.clear_hazards()
	race.traffic.append({"kind": "sedan", "z": a.z + 8.0, "x": a.x, "speed": -15.0, "passed": {}})
	steps(race, 0.5)
	check(a.off_bike(), "a head-on collision throws the rider")
	race = duel()
	a = race.riders[0]
	a.character = "moshe"
	a.ka = 100.0
	a.input["special"] = true
	steps(race, 0.1)
	check(a.special == "revelation" and a.ka < 1.0, "special power spends Ka")


func test_economy() -> void:
	var p := Progress.new_profile()
	check(not Progress.buy(p, "liberation_eternal"), "champion bikes are locked at first")
	p["money"] = 10000
	check(Progress.buy(p, "emerald_scout") and p["bike"] == "emerald_scout" and p["money"] == 8200, "buying")
	check(Progress.upgrade(p, "emerald_scout", "engine") and p["bikes"]["emerald_scout"]["engine"] == 1, "upgrading")
	p["bikes"]["emerald_scout"]["condition"] = 50.0
	var cost := Progress.repair_cost(p, "emerald_scout")
	var had: int = p["money"]
	check(Progress.repair(p, "emerald_scout") and p["money"] == had - cost, "repairing")
	check(Progress.sell(p, "emerald_scout") and p["bike"] == "nile_runner", "selling")
	check(not Progress.sell(p, "nile_runner"), "never sells the last bike")
	var text := JSON.stringify(p)
	var back := Progress.upgrade_profile(JSON.parse_string(text))
	check(back["money"] == p["money"] and typeof(back["money"]) == TYPE_INT and back["bikes"].has("nile_runner"), "save round trip")
	var junk := Progress.upgrade_profile({"money": "lots", "bike": "nothing", "bikes": {}, "chapter": 99.0})
	check(junk["money"] == 1200 and junk["bike"] == "nile_runner" and junk["chapter"] == 12, "a damaged save is repaired")


func test_campaign_rules() -> void:
	var p := Progress.new_profile()
	var base := {"mode": "story", "track": "nile", "chapter": 0, "finished": true, "place": 2, "condition": 80.0, "ally_ok": true,
		"busted": false, "stats": {"manuscript": 1, "sites": 0, "prisoners": 0}}
	var out := Progress.settle(p, base)
	check(out["success"] and p["chapter"] == 1 and p["manuscripts"].has("nile") and out["money"] > 2000, "clearing the first road")
	base.merge({"track": "hyperborea", "chapter": 1, "place": 5}, true)
	out = Progress.settle(p, base)
	check(not out["success"] and p["chapter"] == 1, "a poor place does not advance")
	base["place"] = 1
	Progress.settle(p, base)
	check(p["unlocked"].has("jacob"), "Jacob joins after the second road")
	base.merge({"track": "agartha", "chapter": 2, "ally_ok": false}, true)
	check(not Progress.settle(p, base)["success"], "the ally must arrive")
	base["ally_ok"] = true
	Progress.settle(p, base)
	check(p["unlocked"].has("sean") and p["chapter"] == 3, "Sean joins after the third road")
	for i in range(3, 12):
		base.merge({"track": DB.TRACK_ORDER[i], "chapter": i, "place": 1}, true)
		Progress.settle(p, base)
	check(p["chapter"] == 12 and p["liberated"], "the campaign can be completed")
	check(Progress.rank_index(p) >= 2, "devotion raises rank")
	var q := Progress.new_profile()
	for d in 5:
		for track in Progress.DIVISIONS[d]["tracks"]:
			Progress.settle(q, {"mode": "championship", "track": track, "chapter": d, "finished": true, "place": 3, "condition": 90.0,
				"busted": false, "stats": {}})
	check(q["division"] == 5 and q["unlocked"].size() == 3, "the championship can be completed")


func test_custom_tracks() -> void:
	check(DB.track_problem({}) != "", "an empty track is refused")
	for id in DB.TRACK_ORDER:
		check(DB.track_problem(DB.tracks[id]) == "", "%s passes its own validator: %s" % [id, DB.track_problem(DB.tracks[id])])
	var bad: Dictionary = DB.tracks["nile"].duplicate(true)
	bad["sections"] = [[1, 0, 0]]
	check(DB.track_problem(bad) != "", "a bad section is refused")


## The heaviest case: Survival, many hazards, a full field.
func test_performance() -> void:
	var race := RaceSetup.build({"mode": "survival", "track": "liberation", "seed": 2, "players": [{"character": "moshe", "bike": "nile_runner"}]})
	race.countdown = 0.0
	var start := Time.get_ticks_usec()
	for i in 600:
		race.step(1.0 / 60.0)
	var ms := (Time.get_ticks_usec() - start) / 600000.0
	print("  simulation step: %.2f ms (%d hazards, %d vehicles)" % [ms, race.track.hazards.size(), race.traffic.size()])
	check(ms < 6.0, "simulation leaves room in a 16 ms frame")


func test_screens() -> void:
	var main = load("res://src/main.gd").new()
	add_child(main)
	await frames(3)
	main.main_menu()
	await frames(3)
	for name in ["hall", "garage", "dealer", "characters", "path", "factions", "manuscripts", "saves", "options",
			"credits", "controls1", "controls2", "championship", "quick", "trial", "pilgrimage", "survival", "versus"]:
		main.open(name)
		await frames(3)
		check(main.screen is MenuScreen, "screen " + name)
		for i in main.screen.items.size():
			main.screen.index = i
			await frames(1)
	Save.profile["prologue_seen"] = false
	main.story_menu()
	await frames(3)
	check(main.screen is Cutscene, "prologue plays first")
	for i in 30:
		if main.screen is Cutscene:
			main.screen.shown = 1000.0
			main.screen.advance()
			await frames(1)
	check(main.screen is MenuScreen, "then the map")
	for mode in ["quick", "versus"]:
		main.open(mode)
		main.free_race(mode)
		await frames(400)
		check(main.screen is RaceScreen, mode + " race runs")
	Settings.values["widescreen"] = true
	Settings.values["crt"] = true
	main.apply_video()
	await frames(10)
	main.screen.race.over = true
	await frames(5)
	check(main.screen is Results, "results follow a race")
	await frames(70)
	main.after_results(main.screen.config, main.screen.result, main.screen.outcome)
	await frames(3)
	Settings.values["widescreen"] = false
	Settings.values["crt"] = false
	main.chapter(2)
	await frames(2)
	main.screen.finished.call()
	await frames(240)
	check(main.screen is RaceScreen, "a chapter race starts")
	main.queue_free()
	Sound.stop_engines()
	Sound.music.stop()


func key(code: int, down := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func tap(code: int) -> void:
	key(code)
	await frames(2)
	key(code, false)
	await frames(2)


## Real key and pad events, as a player would send them.
func test_input() -> void:
	Save.profile = Progress.new_profile()
	var main = load("res://src/main.gd").new()
	add_child(main)
	await frames(30)
	await tap(KEY_ENTER)
	check(main.screen is MenuScreen and main.screen.title.begins_with("TEMPLE"), "Enter leaves the title")
	await tap(KEY_DOWN)
	await tap(KEY_DOWN)
	check(main.screen.index == 2, "arrows move the cursor (%d)" % main.screen.index)
	await tap(KEY_ENTER)
	check(main.screen is MenuScreen and main.screen.title == "QUICK RACE", "Quick Race opens")
	await tap(KEY_RIGHT)
	check(main.pick["track"] == "hyperborea", "right changes the road")
	for i in 4:
		await tap(KEY_DOWN)
	await tap(KEY_Z)
	check(main.screen is RaceScreen, "RIDE starts the race")
	await frames(230)
	var p: Rider = main.screen.race.humans()[0]
	key(KEY_UP)
	await frames(120)
	check(p.v > 10.0, "Up accelerates (%.1f m/s)" % p.v)
	var x := p.x
	key(KEY_LEFT)
	await frames(30)
	check(p.x < x, "Left steers left")
	key(KEY_LEFT, false)
	await tap(KEY_X)
	check(p.stats["attacks"] == 1, "X strikes")
	key(KEY_UP, false)
	await tap(KEY_ESCAPE)
	var at: float = main.screen.race.time
	await frames(30)
	check(main.screen.paused and main.screen.race.time == at, "Escape pauses")
	await tap(KEY_ESCAPE)
	check(not main.screen.paused, "Escape resumes")
	var trigger := InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = 1.0
	Input.parse_input_event(trigger)
	Input.flush_buffered_events()
	check(Input.is_action_pressed("p1_accel"), "right trigger accelerates")
	trigger.axis_value = 0.0
	Input.parse_input_event(trigger)
	await tap(KEY_ESCAPE)
	await tap(KEY_DOWN)
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	check(main.screen is MenuScreen, "giving up returns to the menu")
	main.main_menu()
	await frames(3)
	# One push of the stick is one step, however many motion events arrive.
	for value in [0.7, 0.9, 1.0, 0.95]:
		var stick := InputEventJoypadMotion.new()
		stick.axis = JOY_AXIS_LEFT_Y
		stick.axis_value = value
		Input.parse_input_event(stick)
		await frames(2)
	check(main.screen.index == 1, "stick moves one step (%d)" % main.screen.index)
	Settings.bind_key("p1", 0, KEY_I)
	key(KEY_I)
	check(Input.is_action_pressed("p1_accel"), "rebinding works")
	key(KEY_I, false)
	Settings.reset_bindings()
	Settings.register_actions()
	main.queue_free()
	Sound.stop_engines()
	Sound.music.stop()


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
