extends Node
## Plays the trailer using the real game. Record it with Movie Maker mode:
##   xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --write-movie <dir>/f.png --path . res://tests/trailer.tscn -- <dir>
## Or save clean stills for the box:  ... --path . res://tests/trailer.tscn -- <dir> stills   (no --write-movie)

var main
var out := "user://trailer"
var stills := false
var layer := CanvasLayer.new()
var stage := Node2D.new()
var card: Callable             # draws a full-screen card, or nothing during play
var caption := ""
var caption_y := 30.0
var sub := ""
var t := 0.0                   # seconds into the current segment
var frame := 0
var flash := 0.0
var fade := 0.0                # 0 clear .. 1 black
var marks := {}
var puppet: Callable           # staging applied before each frame of play


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	stills = args.size() > 1 and args[1] == "stills"
	DirAccess.make_dir_recursive_absolute(out)
	Settings.persist = false
	Save.persist = false
	Settings.values["music"] = 0       # the score is laid over afterwards
	Settings.values["sfx"] = 9
	Settings.values["difficulty"] = 1
	Settings.changed.emit()
	Save.profile = Progress.new_profile()
	Save.profile["prologue_seen"] = true
	Save.profile["money"] = 82000
	Save.profile["chapter"] = 11
	Save.profile["unlocked"] = ["moshe", "jacob", "sean"]
	main = load("res://src/main.gd").new()
	add_child(main)
	layer.layer = 50
	add_child(layer)
	layer.add_child(stage)
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage.draw.connect(paint)
	stage.visible = not stills
	await run()
	var f := FileAccess.open(out.path_join("marks.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(marks))
	f.close()
	get_tree().quit()


# ------------------------------------------------------------------ drawing
func paint() -> void:
	if card.is_valid():
		card.call(stage)
	if caption != "":
		var slide := floorf(maxf(0.0, 1.0 - t * 5.0) * 320.0)
		var top := caption_y
		stage.draw_rect(Rect2(-slide, top - 4, 320, (30 if top > 100.0 else 24) + (11 if sub != "" else 0)), Color(0.03, 0.02, 0.09, 1.0 if top > 100.0 else 0.78))
		stage.draw_rect(Rect2(-slide, top - 5, 320, 1), Pix.GOLD)
		Pix.text(stage, Vector2(160 + slide, top), caption, Pix.BRIGHT, 2, 1)
		if sub != "":
			Pix.text(stage, Vector2(160 + slide, top + 18), sub, Pix.IVORY, 1, 1)
	if fade > 0.0:
		stage.draw_rect(Rect2(0, 0, 320, 224), Color(0, 0, 0, fade))
	if flash > 0.0:
		stage.draw_rect(Rect2(0, 0, 320, 224), Color(1, 1, 1, flash))


func typed(ci: CanvasItem, text: String, y: float, col := Pix.IVORY, delay := 0.3, scale := 1) -> void:
	var left := int(maxf(0.0, t - delay) * 32.0)
	var lines := Pix.lines_of(text, 46 / scale)
	for i in lines.size():
		if left <= 0:
			return
		# Lay the line out whole, then reveal it, so centred text does not crawl.
		var x := 160.0 - Pix.width(lines[i], scale) / 2.0
		Pix.text(ci, Vector2(x, y + i * 11 * scale), lines[i].left(left), col, scale)
		left -= lines[i].length()


# ------------------------------------------------------------------ timeline
func mark(name: String) -> void:
	marks[name] = frame / 60.0


func play(seconds: float, fade_out := true) -> void:
	var total := int(seconds * 60)
	for i in total:
		t = i / 60.0
		flash = maxf(0.0, flash - 1.0 / 14.0)
		fade = maxf(0.0, 1.0 - t * 5.0) if i < 12 else (clampf((i - total + 12) / 12.0, 0.0, 1.0) if fade_out else 0.0)
		if puppet.is_valid():
			puppet.call(i)
		stage.queue_redraw()
		await get_tree().process_frame
		frame += 1


func clear() -> void:
	card = Callable()
	puppet = Callable()
	caption = ""
	sub = ""
	caption_y = 30.0
	release()


func story_card(theme_id: String, text: String, extra := Callable()) -> void:
	card = func(ci):
		MenuScreen.backdrop(ci, theme_id, 320, 224, t + 3.0)
		ci.draw_rect(Rect2(0, 0, 320, 224), Color(0, 0, 0, 0.35))
		if extra.is_valid():
			extra.call(ci)
		ci.draw_rect(Rect2(0, 166, 320, 44), Color(0.03, 0.02, 0.09, 0.85))
		typed(ci, text, 176)


func release() -> void:
	for p in ["p1", "p2"]:
		for a in Settings.ACTIONS:
			Input.action_release("%s_%s" % [p, a])


## Starts a race already at speed, with the field gathered just ahead.
func ride(track: String, distance: float, bike := "golden_ankh", mode := "quick") -> Race:
	var players := [{"character": "moshe", "bike": bike}]
	if mode == "versus":
		players.append({"character": "sean", "bike": "pleiadian_falcon"})
	main.start_race({"mode": mode, "track": track, "difficulty": 1, "seed": 5, "players": players})
	var screen: RaceScreen = main.screen
	var race: Race = screen.race
	race.countdown = 0.0
	race.time = 20.0
	var others := 0
	for r in race.riders:
		if r.human >= 0:
			r.z = distance + r.human * 6.0
			r.x = -1.6 + r.human * 3.2
		elif r.enforcer:
			r.z = 0.0
		else:
			r.z = distance + 7.0 + others * 5.5
			r.x = [2.4, -2.6, 0.4, 3.8, -3.8][others % 5]
			others += 1
		r.v = 46.0 if not r.enforcer else 0.0
		r.lane = r.x
	for v in screen.views:
		v.last_z = v.rider.z
	screen.message_t = 0.0
	screen.message = ""
	return race


## Hands on the controls: the opponent AI chooses a line, the keys do the riding.
func autopilot(race: Race) -> void:
	for p in race.humans():
		var id := "p%d_" % (p.human + 1)
		for a in ["left", "right", "accel", "atk_l", "atk_r", "kick"]:
			Input.action_release(id + a)
		if race.humans().is_empty():
			return
		var keep: Dictionary = p.input.duplicate()
		var combat := race.combat
		race.combat = false
		RaceAI.drive(race, p, 1.0 / 60.0)
		race.combat = combat
		var steer: float = p.input["steer"]
		p.input = keep
		Input.action_press(id + "accel")
		if absf(steer) > 0.15:
			Input.action_press(id + ("right" if steer > 0.0 else "left"), minf(1.0, absf(steer)))


func calm(race: Race) -> void:
	race.traffic.clear()
	race.track.clear_hazards()


func road(track: String, distance: float, seconds: float, text: String, under := "", bike := "golden_ankh") -> void:
	clear()
	var race := ride(track, distance, bike)
	calm(race)
	caption = text
	sub = under
	puppet = func(_i):
		autopilot(race)
		race.humans()[0].condition = 100.0
	await play(seconds, false)


func still(name: String) -> void:
	if not stills:
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))


func quiet() -> void:
	release()
	Sound.stop_engines()


func run() -> void:
	# ---------------------------------------------------------- the telling
	mark("story")
	clear()
	main.show_screen(Node2D.new())
	story_card("terran", "The Pleiadian Wars have lasted longer than most worlds.")
	await play(4.2)
	story_card("veil", "Then, beneath Hyperborea, Agartha and Kemet,\nthe old roads woke.")
	await play(4.2)
	story_card("saturn", "The Black Cube means to seal them.", func(ci):
		var cube := Art.tex("scenery/cube_float.png")
		var s := 1.0 + t * 0.35
		ci.draw_texture_rect(cube, Rect2(160 - 32 * s, 86 - 40 * s, 64 * s, 80 * s), false))
	await play(3.6)
	story_card("nile", "\"Will you help keep them open?\"", func(ci):
		var rise := floorf(maxf(0.0, 1.0 - t / 1.6) * 90.0)
		for k in 4:
			ci.draw_arc(Vector2(160, 86), 58.0 + k * 9.0 + sin(t * 2.0 + k) * 3.0, 0, TAU, 56, Color(1.0, 0.88, 0.45, 0.34 - k * 0.07), 1.0)
		ci.draw_texture(Art.tex("portraits/minhapi.png"), Vector2(112, 26 + rise)))
	await play(5.0, false)

	# ---------------------------------------------------------- title
	mark("title")
	clear()
	main.title()
	flash = 1.0
	Sound.play("special")
	await play(4.0, false)

	# ---------------------------------------------------------- the roads
	mark("roads")
	flash = 1.0
	await road("nile", 300.0, 3.4, "RIDE", "FOR THE GODDESS MIN-HAPI")
	await road("hyperborea", 900.0, 2.2, "12 ROADS")
	await road("agartha", 700.0, 2.2, "12 ROADS")
	await road("mars", 1200.0, 2.2, "12 ROADS")
	await road("coast", 800.0, 2.2, "12 ROADS")

	# ---------------------------------------------------------- combat
	mark("combat")
	clear()
	var race := ride("sanctuary", 500.0)
	calm(race)
	var p: Rider = race.humans()[0]
	var foes: Array = race.riders.filter(func(r): return r.faction != "brotherhood" and r.human < 0 and not r.enforcer)
	p.weapon = "staff"
	p.x = 0.0
	foes[0].weapon = "chain"
	foes[1].weapon = "club"
	caption = "FIGHT"
	sub = "STRIKE, KICK, GUARD AND DISARM"
	flash = 0.8
	puppet = func(i):
		autopilot(race)
		p.condition = 100.0
		p.stamina = 100.0
		p.x = move_toward(p.x, 0.0, 0.08)
		for side in [[foes[0], 1.8], [foes[1], -1.8]]:
			var f: Rider = side[0]
			if f.riding():
				f.z = p.z + 0.5
				f.x = p.x + side[1]
				f.v = p.v
				f.stamina = maxf(f.stamina, 40.0) if i < 280 else f.stamina
		# A scripted exchange of blows.
		var plan := {30: "atk_r", 75: "atk_r", 120: "atk_l", 165: "kick", 215: "atk_r", 255: "atk_l", 300: "atk_r", 340: "atk_r"}
		if plan.has(i):
			Input.action_press("p1_" + plan[i])
		if i == 290:
			foes[0].stamina = 4.0
	for n in 390:
		t = n / 60.0
		flash = maxf(0.0, flash - 1.0 / 14.0)
		fade = 0.0
		puppet.call(n)
		stage.queue_redraw()
		await get_tree().process_frame
		frame += 1
		if n == 40:
			await still("combat")

	# ---------------------------------------------------------- the fall
	mark("crash")
	clear()
	race = ride("nile", 1500.0)
	calm(race)
	p = race.humans()[0]
	caption = "CRASH. GET UP."
	sub = "THEN RIDE ON"
	puppet = func(i):
		autopilot(race)
		if i == 50:
			p.safe = 0.0
			race.crash(p, "")
		main.screen.message_t = 0.0
	for n in 270:
		t = n / 60.0
		fade = 0.0
		flash = maxf(0.0, flash - 1.0 / 14.0)
		puppet.call(n)
		stage.queue_redraw()
		await get_tree().process_frame
		frame += 1
		if n == 92:
			await still("crash")

	# ---------------------------------------------------------- the brotherhood
	mark("riders")
	clear()
	quiet()
	main.show_screen(Node2D.new())
	card = func(ci):
		MenuScreen.backdrop(ci, "sanctuary", 320, 224, t)
		Pix.text(ci, Vector2(160, 14), "3 RIDERS", Pix.BRIGHT, 3, 1)
		var list := [["moshe", "MOSHE REED", "EMERALD|REVELATION"], ["jacob", "SIR JACOB", "GUARDIAN'S|RESOLVE"], ["sean", "MASTER SEAN", "LOGOS|VELOCITY"]]
		for k in 3:
			var x := 16.0 + k * 100.0 + floorf(maxf(0.0, 0.25 + k * 0.3 - t) * 900.0)
			Pix.panel(ci, Rect2(x, 46, 88, 150))
			ci.draw_texture(Art.tex("portraits/%s.png" % list[k][0]), Vector2(x + 12, 54))
			Pix.text(ci, Vector2(x + 44, 134), list[k][1], Pix.GOLD, 1, 1)
			var words: PackedStringArray = list[k][2].split("|")
			for j in words.size():
				Pix.text(ci, Vector2(x + 44, 156 + j * 11), words[j], Pix.EMERALD, 1, 1)
	for k in 3:
		marks["thud%d" % k] = frame / 60.0 + 0.25 + k * 0.3
	await play(4.6)

	clear()
	main.open("dealer")
	caption = "20 MOTORCYCLES"
	caption_y = 196.0
	puppet = func(i):
		if i % 14 == 0 and main.screen is MenuScreen:
			main.screen.index = mini(19, i / 14 + 6)
			Sound.play("move")
	await play(3.4)

	clear()
	main.show_screen(Node2D.new())
	card = func(ci):
		MenuScreen.backdrop(ci, "orion", 320, 224, t)
		ci.draw_rect(Rect2(0, 0, 320, 224), Color(0, 0, 0, 0.55))
		Pix.text(ci, Vector2(160, 18), "6 FACTIONS", Pix.BRIGHT, 3, 1)
		var ids := DB.factions.keys()
		for k in 6:
			if t < 0.2 + k * 0.22:
				continue
			var at := Vector2(34 + (k % 3) * 100, 58 + (k / 3) * 70)
			ci.draw_texture_rect(Art.tex("ui/emblem_%s.png" % ids[k]), Rect2(at + Vector2(10, 0), Vector2(32, 32)), false)
			Pix.text(ci, at + Vector2(26, 38), DB.factions[ids[k]]["short"], Pix.IVORY, 1, 1)
	for k in 6:
		marks["ping%d" % k] = frame / 60.0 + 0.2 + k * 0.22
	await play(3.6)

	# ---------------------------------------------------------- the enemy
	mark("enemy")
	flash = 1.0
	await road("saturn", 1100.0, 2.8, "BREAK THE CUBE", "", "seven_stars")
	await still("saturn")
	await road("veil", 1000.0, 2.4, "BEYOND THE VEIL", "", "logos_phantom")
	await road("liberation", 2000.0, 2.8, "THE FINAL ROAD", "", "chariot_seven_arms")

	mark("versus")
	clear()
	race = ride("coast", 1500.0, "golden_ankh", "versus")
	calm(race)
	caption = "" if stills else "2 PLAYERS"
	puppet = func(_i):
		autopilot(race)
	await play(1.6, false)
	await still("versus")
	await play(2.0)

	# ---------------------------------------------------------- the end
	mark("end")
	clear()
	quiet()
	main.show_screen(Node2D.new())
	card = func(ci):
		MenuScreen.backdrop(ci, "veil", 320, 224, t * 2.0)
		for k in 3:
			ci.draw_arc(Vector2(160, 130), 50.0 + k * 8.0 + sin(t * 2.0 + k) * 2.0, 0, TAU, 48, Color(1.0, 0.85, 0.4, 0.3 - k * 0.07), 1.0)
		ci.draw_texture_rect(Art.tex("portraits/minhapi.png"), Rect2(124, 82, 72, 96), false)
		ci.draw_texture(Art.tex("ui/logo.png"), Vector2(8, 6))
		if t > 1.0:
			ci.draw_rect(Rect2(0, 180, 320, 44), Color(0.03, 0.02, 0.09, 0.85))
			Pix.text(ci, Vector2(160, 184), "LINUX AND WINDOWS", Pix.BRIGHT, 2, 1)
			Pix.text(ci, Vector2(160, 204), "STORY ADAPTS THE PLEIADIAN WARS (C) 2026", Pix.DIM, 1, 1)
			Pix.text(ci, Vector2(160, 213), "THE LOGOS / MOSHE REED.  CC BY-SA 4.0", Pix.DIM, 1, 1)
	flash = 1.0
	Sound.play("finish")
	await play(7.0)
	mark("stop")
