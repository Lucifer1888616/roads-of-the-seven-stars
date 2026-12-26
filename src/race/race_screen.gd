class_name RaceScreen
extends Screen
## Runs a race: feeds controls to the sim, plays what it reports, draws the views.

const DASH := 31.0

var config: Dictionary
var race: Race
var views: Array[RoadView] = []
var overlay := Node2D.new()
var message := ""
var message_t := 0.0
var sub_message := ""
var paused := false
var pause_index := 0
var done := false
var siren_t := 0.0
var record := PackedFloat32Array()     # time-trial ghost: z, x, lean at 10 Hz
var record_clock := 0.0
var ghost_data: Dictionary = {}
var ghost_sheet: Texture2D


func setup(cfg: Dictionary) -> void:
	config = cfg


func _ready() -> void:
	race = RaceSetup.build(config)
	var players := race.humans()
	var split := players.size() > 1
	for i in players.size():
		var v := RoadView.new()
		v.race = race
		v.rider = players[i]
		v.zoom = 0.66 if split else 1.0
		v.last_z = players[i].z
		add_child(v)
		views.append(v)
	overlay.z_index = 5
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	layout()
	if config["mode"] == "trial":
		ghost_data = Save.load_ghost(config["track"])
		var p := players[0]
		ghost_sheet = Art.rider_sheet(p.body, p.head, Color8(200, 220, 255), Color8(160, 190, 240), Color8(255, 255, 255))
	Sound.play_music(race.track.def["music"])
	message = race.track.def["name"]
	message_t = 3.2
	sub_message = config.get("goal", "")


func layout() -> void:
	var w := width()
	var h := height()
	if views.size() == 1:
		views[0].position = Vector2.ZERO
		views[0].size = Vector2(w, h - DASH)
	else:
		for i in 2:
			views[i].position = Vector2(0, i * h / 2.0)
			views[i].size = Vector2(w, h / 2.0 - 1.0)


func read_controls(r: Rider) -> void:
	var p := "p%d" % (r.human + 1)
	var inp: Dictionary = r.input
	var brake := Input.is_action_pressed(p + "_brake")
	inp["brake"] = brake
	inp["throttle"] = Input.is_action_pressed(p + "_accel") or (Settings.values["auto_throttle"] and not brake)
	inp["steer"] = Input.get_axis(p + "_left", p + "_right")
	if Input.is_action_just_pressed(p + "_atk_l"):
		inp["attack"] = -1
	elif Input.is_action_just_pressed(p + "_atk_r"):
		inp["attack"] = 1
	else:
		inp["attack"] = 0
	inp["kick"] = Input.is_action_just_pressed(p + "_kick")
	inp["block"] = Input.is_action_pressed(p + "_block")
	inp["special"] = Input.is_action_just_pressed(p + "_special")


func _physics_process(delta: float) -> void:
	if paused or done:
		return
	var dt: float = delta * Settings.values["game_speed"] / 100.0
	for r in race.humans():
		read_controls(r)
		if Settings.values["quick_recover"] and r.state == Rider.State.RUN:
			r.body_x = r.x
			r.body_z = r.z
	race.step(dt)
	handle_events()
	for v in views:
		v.advance(dt)
	message_t -= delta
	if config["mode"] == "trial" and race.countdown <= 0.0:
		track_ghost(dt)
	update_sound(dt)
	if race.over:
		finish()


func update_sound(dt: float) -> void:
	var players := race.humans()
	for i in 2:
		if i < players.size():
			var r := players[i]
			Sound.engine(i, r.v / r.top, r.riding() or r.state == Rider.State.FINISHED, 0.8 if players.size() > 1 else 1.0)
		else:
			Sound.engine(i, 0.0, false)
	siren_t -= dt
	for e in race.riders:
		if e.enforcer and e.riding() and siren_t <= 0.0 and absf(e.z - players[0].focus_z()) < 80.0:
			Sound.play("siren", clampf(1.0 - absf(e.z - players[0].focus_z()) / 100.0, 0.1, 0.6))
			siren_t = 1.0


func view_of(r: Rider) -> RoadView:
	for v in views:
		if v.rider == r:
			return v
	return null


func handle_events() -> void:
	for e in race.events:
		var r: Rider = e["rider"]
		var v := view_of(r) if r != null else null
		var gain := 1.0
		if r != null and v == null:
			var near := 1e9
			for p in race.humans():
				near = minf(near, absf(r.z - p.focus_z()))
			gain = clampf(1.0 - near / 60.0, 0.0, 0.8)
		match e["type"]:
			"count":
				Sound.play("count")
			"go":
				Sound.play("go")
			"swing", "hit", "kick", "block", "zap", "bump", "crash", "land", "skid":
				if gain > 0.0:
					Sound.play(e["type"], gain, randf_range(0.92, 1.08))
				impact(e["type"], r, v)
			"disarm":
				Sound.play("block", gain)
			"pickup":
				Sound.play("pickup")
			"near_miss":
				Sound.play("coin", 0.6)
			"special":
				Sound.play("special")
			"checkpoint", "finish":
				if gain > 0.0:
					Sound.play("finish", gain)
			"busted", "wrecked":
				if v != null:
					Sound.play("deny")
		if v != null and e["text"] != "" and e["type"] != "crash":
			show_message(e["text"])
		elif v != null and e["type"] == "crash":
			show_message(e["text"] if e["text"] != "" else "SPILL!")
		if v != null and e["type"] == "finish":
			show_message("%s PLACE" % Pix.ordinal(r.place) if race.timed and config["mode"] != "trial" else "ARRIVED")
		if v != null and e["type"] == "wrecked":
			show_message("MOTORCYCLE WRECKED")
	race.events.clear()


func impact(kind: String, r: Rider, v: RoadView) -> void:
	if r == null:
		return
	for view in views:
		var dz := r.focus_z() - view.rider.focus_z()
		if dz > -2.0 and dz < 20.0 and kind in ["hit", "kick", "block", "zap", "crash", "bump"]:
			var n := int(floorf(r.z / Track.SEG)) - int(floorf((view.rider.focus_z() - RoadView.CAM_BACK) / Track.SEG))
			if n >= 0 and n < RoadView.DRAW:
				var at := view.place(n, r.z, r.x, view.rider.focus_z() - RoadView.CAM_BACK, 0.9)
				view.burst(Vector2(at.x, at.y), Color8(120, 220, 255) if kind == "block" else (Color8(200, 120, 255) if kind == "zap" else Color8(255, 220, 96)), 14 if kind == "crash" else 7)
	if v != null:
		if kind == "crash":
			v.shake = 5.0
			v.flash = 0.6
		elif kind in ["hit", "kick", "zap", "bump", "land"]:
			v.shake = 2.0


func show_message(s: String) -> void:
	message = s
	sub_message = ""
	message_t = 1.6


func track_ghost(dt: float) -> void:
	var p := race.humans()[0]
	record_clock += dt
	while record_clock >= 0.1:
		record_clock -= 0.1
		if p.state != Rider.State.FINISHED:
			record.append_array([snappedf(p.focus_z(), 0.01), snappedf(p.focus_x(), 0.01), round(p.lean)])
	if ghost_data.is_empty():
		return
	var samples: Array = ghost_data["samples"]
	var i := int(race.time / 0.1)
	if (i + 1) * 3 + 2 >= samples.size():
		views[0].ghost = null
		return
	var f := race.time / 0.1 - i
	views[0].ghost = {"z": lerpf(samples[i * 3], samples[i * 3 + 3], f), "x": lerpf(samples[i * 3 + 1], samples[i * 3 + 4], f),
		"lean": clampf(samples[i * 3 + 2], -3, 3), "sheet": ghost_sheet}


func finish() -> void:
	if done:
		return
	done = true
	Sound.stop_engines()
	var p := race.humans()[0]
	var ally_ok := false
	for r in race.riders:
		if r.escort and r.state != Rider.State.WRECKED and p.stats["ally_hits"] < 3:
			ally_ok = true
	var result := {
		"mode": config["mode"], "track": config["track"], "chapter": config.get("chapter", 0),
		"finished": p.state == Rider.State.FINISHED, "place": p.place, "time": p.finish_time,
		"condition": p.condition, "stats": p.stats, "ally_ok": ally_ok,
		"busted": p.state == Rider.State.BUSTED, "wrecked": p.state == Rider.State.WRECKED,
		"distance": p.z, "checkpoints": race.checkpoints,
		"standings": race.standings().map(func(r): return {"name": r.name, "faction": r.faction, "time": r.finish_time,
			"human": r.human, "out": r.state == Rider.State.WRECKED or r.state == Rider.State.BUSTED}),
	}
	if config["mode"] == "trial" and result["finished"]:
		var best: float = Save.profile["records"].get(config["track"], -1.0)
		if best < 0.0 or p.finish_time < best:
			result["new_record"] = true
			Save.profile["records"][config["track"]] = p.finish_time
			Save.save_ghost(config["track"], {"time": p.finish_time, "samples": Array(record)})
	app.race_finished(config, result)


func pause_options() -> Array:
	return ["Resume", "Restart race", "Give up"]


func _unhandled_input(event: InputEvent) -> void:
	if done:
		return
	if not paused:
		if pressed(event, "pause"):
			paused = true
			pause_index = 0
			Sound.stop_engines()
			Sound.play("select")
		return
	if pressed(event, "up") or pressed(event, "down"):
		pause_index = posmod(pause_index + (1 if pressed(event, "down") else -1), 3)
		Sound.play("move")
	elif pressed(event, "back") or pressed(event, "pause") and pause_index == 0:
		paused = false
	elif pressed(event, "ok") or pressed(event, "pause"):
		Sound.play("select")
		match pause_index:
			0:
				paused = false
			1:
				done = true
				app.start_race(config)
			2:
				if race.survival or not race.timed:
					race.over = true
					finish()
				else:
					done = true
					app.abandon_race(config, race.humans()[0].condition)


func _draw() -> void:
	draw_rect(Rect2(0, 0, width(), height()), Pix.INK)


func _process(delta: float) -> void:
	super(delta)
	overlay.queue_redraw()


func _draw_overlay() -> void:
	var w := width()
	var h := height()
	var players := race.humans()
	if players.size() == 1:
		Hud.dashboard(overlay, Rect2(0, h - DASH, w, DASH), race, players[0])
		Hud.progress_strip(overlay, Rect2(40, 4, w - 80, 3), race, players[0])
	else:
		for i in 2:
			Hud.compact(overlay, Rect2(views[i].position, views[i].size), race, players[i])
		overlay.draw_rect(Rect2(0, h / 2.0 - 1.0, w, 2), Pix.GOLD)
	if race.countdown > 0.0 and race.countdown < 3.0:
		var n := ceili(race.countdown)
		for i in 3:
			var at := Vector2(w / 2 - 24 + i * 24, 52)
			overlay.draw_circle(at, 9, Pix.INK)
			overlay.draw_circle(at, 7, Pix.RED if i >= n else Color8(64, 24, 24))
	elif race.countdown <= 0.0 and race.time < 0.8:
		Pix.text(overlay, Vector2(w / 2, 46), "RIDE!", Pix.EMERALD, 3, 1)
	if message_t > 0.0 and message != "":
		var scale := 2 if Pix.width(message, 2) < w - 12 else 1
		Pix.text(overlay, Vector2(w / 2, 22), message, Pix.BRIGHT, scale, 1)
		if sub_message != "":
			Pix.text(overlay, Vector2(w / 2, 38), sub_message, Pix.IVORY, 1, 1)
	if paused:
		overlay.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.55))
		Pix.panel(overlay, Rect2(w / 2 - 100, 40, 200, 144))
		Pix.text(overlay, Vector2(w / 2, 50), "PAUSED", Pix.GOLD, 2, 1)
		for i in 3:
			Pix.text(overlay, Vector2(w / 2, 76 + i * 13), pause_options()[i], Pix.BRIGHT if i == pause_index else Pix.DIM, 1, 1)
		var lines := ["%s/%s RIDE  %s/%s STEER" % [Settings.key_name("p1", 0), Settings.key_name("p1", 1), Settings.key_name("p1", 2), Settings.key_name("p1", 3)],
			"%s %s STRIKE  %s KICK" % [Settings.key_name("p1", 4), Settings.key_name("p1", 5), Settings.key_name("p1", 6)],
			"%s GUARD  %s SPECIAL" % [Settings.key_name("p1", 7), Settings.key_name("p1", 8)]]
		for i in 3:
			Pix.text(overlay, Vector2(w / 2, 124 + i * 11), lines[i], Pix.IVORY, 1, 1)
