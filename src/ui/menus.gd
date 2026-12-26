class_name Menus
extends RefCounted
## Builds every list-style screen.


static func make(app, title: String, build: Callable, back: Callable, side := Callable()) -> MenuScreen:
	var m := MenuScreen.new()
	m.app = app
	m.title = title
	m.build = build
	m.back = back
	m.side = side
	return m


static func profile() -> Dictionary:
	return Save.profile


static func money() -> String:
	return "$%d" % int(profile()["money"])


static func short_road(id: String) -> String:
	const SHORT := {"nile": "Emerald Nile", "hyperborea": "Hyperborea Pass", "agartha": "Agartha Circuit",
		"mars": "Martian Wasteland", "orion": "Orion Industrial", "sanctuary": "Seven Arms", "coast": "Celestial Coast",
		"mantid": "Mantid Works", "saturn": "Cube Causeway", "terran": "Terran Enclosure", "veil": "Beyond the Veil",
		"liberation": "Road of Liberation"}
	return SHORT.get(id, str(DB.tracks[id]["name"]))


# ------------------------------------------------------------------ temple
static func main_menu(app) -> MenuScreen:
	var build := func():
		return [
			{"label": "Story Campaign", "ok": app.story_menu, "desc": "Twelve roads against the closing of the Gates."},
			{"label": "Championship", "ok": app.open.bind("championship"), "desc": "Five divisions. Finish in the first three to advance."},
			{"label": "Quick Race", "ok": app.open.bind("quick"), "desc": "Any unlocked road, rider and motorcycle."},
			{"label": "Time Trial", "ok": app.open.bind("trial"), "desc": "Ride against your own record and its ghost."},
			{"label": "Sacred Pilgrimage", "ok": app.open.bind("pilgrimage"), "desc": "No contest and no combat. Visit the shrines."},
			{"label": "Survival Highway", "ok": app.open.bind("survival"), "desc": "An endless road. Reach each checkpoint in time."},
			{"label": "Two Riders", "ok": app.open.bind("versus"), "desc": "Split screen for two players."},
			{"label": "Brotherhood Hall", "ok": app.open.bind("hall"), "desc": "Garage, dealership, factions and manuscripts."},
			{"label": "Save and Load", "ok": app.open.bind("saves")},
			{"label": "Options", "ok": app.open.bind("options")},
			{"label": "Leave the Temple", "ok": app.get_tree().quit},
		]
	var side := func(m: MenuScreen, r: Rect2, _i: int):
		var c := r.get_center()
		for k in 3:
			m.draw_arc(c + Vector2(0, -8), 52.0 + k * 8.0 + sin(m.t * 1.6 + k) * 2.0, 0, TAU, 48, Color(1.0, 0.85, 0.4, 0.3 - k * 0.08), 1.0)
		m.draw_texture(Art.tex("portraits/minhapi.png"), Vector2(c.x - 48, r.position.y + 12 + floorf(sin(m.t * 1.3) * 2.0)))
		for s in [-1, 1]:
			var flame: float = 1.0 + sin(m.t * 11.0 + s) * 0.08
			m.draw_texture_rect(Art.tex("scenery/brazier.png"), Rect2(c.x + s * 58 - 16, r.end.y - 30 - 40 * flame + 30, 32, 40 * flame), false)
		Pix.text(m, Vector2(c.x, r.end.y - 16), Progress.rank_name(profile()).split(" of ")[0], Pix.EMERALD, 1, 1)
		Pix.text(m, Vector2(c.x, r.end.y - 6), money(), Pix.GOLD, 1, 1)
	var m := make(app, "TEMPLE OF THE SEVEN ARMS", build, app.title, side)
	m.music = "temple"
	return m


static func hall(app) -> MenuScreen:
	var build := func():
		return [
			{"label": "Garage and repairs", "ok": app.open.bind("garage")},
			{"label": "Dealership", "ok": app.open.bind("dealer")},
			{"label": "Choose your rider", "ok": app.open.bind("characters")},
			{"label": "The rider's path", "ok": app.open.bind("path")},
			{"label": "Factions", "ok": app.open.bind("factions")},
			{"label": "Sacred manuscripts", "ok": app.open.bind("manuscripts")},
			{"label": "Back", "ok": app.main_menu},
		]
	var side := func(m: MenuScreen, r: Rect2, _i: int):
		Pix.panel(m, r)
		var p := profile()
		var e := Art.tex("ui/emblem_%s.png" % p["insignia"])
		m.draw_texture_rect(e, Rect2(r.get_center().x - 32, r.position.y + 12, 64, 64), false)
		var c: Dictionary = DB.characters[p["character"]]
		var lines := [c["name"], DB.bikes[p["bike"]]["name"], money(), "Devotion %d" % int(p["points"])]
		for i in lines.size():
			Pix.text(m, Vector2(r.get_center().x, r.position.y + 90 + i * 13), str(lines[i]).left(23), Pix.IVORY if i else Pix.BRIGHT, 1, 1)
	return make(app, "BROTHERHOOD HALL", build, app.main_menu, side)


# ------------------------------------------------------------------ riders
static func characters(app, back: Callable) -> MenuScreen:
	var build := func():
		var out := []
		for id in DB.characters:
			var c: Dictionary = DB.characters[id]
			var open: bool = profile()["unlocked"].has(id)
			out.append({"label": c["name"] if open else "Sealed", "off": not open,
				"why": "Ride further in the campaign to call this disciple.",
				"ok": func():
					profile()["character"] = id
					Save.write()
					back.call(),
				"desc": c["bio"] if open else "This place in the brotherhood is not yet filled."})
		return out
	var side := func(m: MenuScreen, r: Rect2, i: int):
		Pix.panel(m, r)
		var id: String = DB.characters.keys()[i]
		var c: Dictionary = DB.characters[id]
		var open: bool = profile()["unlocked"].has(id)
		m.draw_texture(Art.tex("portraits/%s.png" % c["portrait"]), Vector2(r.position.x + 8, r.position.y + 8), Color.WHITE if open else Color(0.1, 0.1, 0.15))
		var y := r.position.y + 10
		for line in Pix.lines_of(c["title"], 11):
			Pix.text(m, Vector2(r.position.x + 78, y), line, Pix.GOLD)
			y += 10
		var stats := [["SPEED", c["accel"]], ["GRIP", c["handling"]], ["POWER", c["power"]], ["GUARD", c["toughness"]]]
		for k in 4:
			var sy := r.position.y + 88 + k * 12
			Pix.text(m, Vector2(r.position.x + 10, sy), stats[k][0], Pix.DIM)
			Pix.bar(m, Rect2(r.position.x + 52, sy, 88, 7), (float(stats[k][1]) - 0.5) / 0.9, Pix.EMERALD)
		var special := Pix.lines_of(c["special_name"], 22)
		for k in special.size():
			Pix.text(m, Vector2(r.get_center().x, r.position.y + 140 + k * 9), special[k], Pix.BRIGHT, 1, 1)
	return make(app, "CHOOSE YOUR RIDER", build, back, side)


# ------------------------------------------------------------------ machines
static func bike_card(m: MenuScreen, r: Rect2, id: String, owned = null) -> void:
	Pix.panel(m, r)
	var b: Dictionary = DB.bikes[id]
	var c: Dictionary = DB.characters[profile()["character"]]
	var paint: String = b["paint"]
	if owned != null and owned["paint"] != "":
		paint = owned["paint"]
	var sheet := Art.rider_sheet(b["body"], c["head"], Color(paint), Color(c["suit"]), Color(c["trim"]))
	var frame := "lean%d" % int(round(sin(m.t * 1.5) * 2.0))
	m.draw_texture_rect_region(sheet, Rect2(r.get_center().x - 44, r.position.y + 4, 88, 80), Art.frame_rect(frame))
	Pix.text(m, Vector2(r.get_center().x, r.position.y + 85), "CLASS %d %s" % [int(b["cls"]), DB.classes[int(b["cls"]) - 1]], Pix.GOLD, 1, 1)
	var up: Dictionary = owned if owned != null else {"engine": 0, "tires": 0, "brakes": 0, "armor": 0}
	var stats := [["TOP", float(b["top"]) * (1.0 + 0.03 * up["engine"]) / 215.0], ["ACCEL", float(b["accel"]) * (1.0 + 0.07 * up["engine"]) / 23.0],
		["GRIP", (float(b["handling"]) * (1.0 + 0.04 * up["tires"]) - 0.6) / 0.85], ["BRAKE", (float(b["braking"]) * (1.0 + 0.12 * up["brakes"]) - 0.5) / 1.2],
		["TOUGH", float(b["durability"]) * (1.0 + 0.14 * up["armor"]) / 310.0], ["WEIGHT", float(b["weight"]) / 280.0], ["STEADY", float(b["stability"]) / 1.65]]
	for k in stats.size():
		var y := r.position.y + 96 + k * 8
		Pix.text(m, Vector2(r.position.x + 8, y), stats[k][0], Pix.DIM)
		Pix.bar(m, Rect2(r.position.x + 48, y, r.size.x - 56, 7), stats[k][1], Pix.EMERALD)


static func dealer(app) -> MenuScreen:
	var ids := DB.bikes.keys()
	var build := func():
		var out := []
		for id in ids:
			var b: Dictionary = DB.bikes[id]
			var why := Progress.can_buy(profile(), id)
			out.append({"label": b["name"], "off": why != "", "why": why,
				"value": func(): return "OWNED" if profile()["bikes"].has(id) else "$%d" % int(b["price"]),
				"ok": func():
					if Progress.buy(profile(), id):
						Save.write()
						Sound.play("coin"),
				"desc": b["desc"] + ("" if why == "" else " (" + why + ".)")})
		return out
	var side := func(m: MenuScreen, r: Rect2, i: int):
		bike_card(m, r, ids[i])
		Pix.text(m, Vector2(8, 20), money(), Pix.GOLD)
	var m := make(app, "DEALERSHIP", build, app.open.bind("hall"), side)
	m.list_rect = Rect2(4, 30, 174, 160)
	m.side_rect = Rect2(180, 30, 136, 160)
	return m


static func garage(app, back: Callable) -> MenuScreen:
	var build := func():
		var p := profile()
		var id: String = p["bike"]
		var owned: Dictionary = p["bikes"][id]
		var out := []
		out.append({"label": "Bike", "value": func(): return DB.bikes[id]["name"].left(17),
			"adjust": func(d):
				var keys: Array = p["bikes"].keys()
				p["bike"] = keys[posmod(keys.find(p["bike"]) + d, keys.size())]
				Save.write(),
			"desc": "Left and right choose among the machines you own."})
		out.append({"label": "Repair", "value": func(): return "$%d" % Progress.repair_cost(p, id),
			"off": Progress.repair_cost(p, id) == 0 or int(p["money"]) < Progress.repair_cost(p, id),
			"why": "Nothing to repair." if Progress.repair_cost(p, id) == 0 else "Not enough money.",
			"ok": func():
				Progress.repair(p, id)
				Save.write()
				Sound.play("coin"),
			"desc": "Condition %d%%." % int(owned["condition"])})
		for kind in Progress.UPGRADES:
			var cost := Progress.upgrade_cost(p, id, kind)
			out.append({"label": "%s %d/3" % [Progress.UPGRADE_NAMES[kind], owned[kind]],
				"value": func(): return "MAX" if cost == 0 else "$%d" % cost,
				"off": cost == 0 or int(p["money"]) < cost, "why": "Fully upgraded." if cost == 0 else "Not enough money.",
				"ok": func():
					Progress.upgrade(p, id, kind)
					Save.write()
					Sound.play("coin")})
		out.append({"label": "Paint", "value": func():
				for name in Progress.PAINTS:
					if Progress.PAINTS[name] == owned["paint"]:
						return name.to_upper()
				return "CUSTOM",
			"adjust": func(d):
				var names: Array = Progress.PAINTS.keys()
				var at: int = maxi(0, Progress.PAINTS.values().find(owned["paint"]))
				owned["paint"] = Progress.PAINTS[names[posmod(at + d, names.size())]]
				Save.write()})
		out.append({"label": "Insignia", "value": func(): return DB.factions[p["insignia"]]["short"],
			"adjust": func(d):
				var keys: Array = DB.factions.keys()
				p["insignia"] = keys[posmod(keys.find(p["insignia"]) + d, keys.size())]
				Save.write(),
			"desc": "The emblem you carry in the hall and on your banner."})
		var sell_ok: bool = p["bikes"].size() > 1
		out.append({"label": "Sell this bike", "value": func(): return "$%d" % Progress.sell_value(p, id), "off": not sell_ok,
			"why": "You cannot sell your only motorcycle.",
			"ok": func():
				Progress.sell(p, id)
				Save.write()
				Sound.play("coin")})
		out.append({"label": "Done", "ok": back})
		return out
	var side := func(m: MenuScreen, r: Rect2, _i: int):
		var id: String = profile()["bike"]
		bike_card(m, r, id, profile()["bikes"][id])
		Pix.text(m, Vector2(8, 20), money(), Pix.GOLD)
		m.draw_texture_rect(Art.tex("ui/emblem_%s.png" % profile()["insignia"]), Rect2(r.position.x + 6, r.position.y + 6, 24, 24), false)
	var m := make(app, "GARAGE", build, back, side)
	m.list_rect = Rect2(4, 30, 174, 160)
	m.side_rect = Rect2(180, 30, 136, 160)
	return m


# ------------------------------------------------------------------ lore and record
static func factions(app) -> MenuScreen:
	var ids := DB.factions.keys()
	var build := func():
		return ids.map(func(id): return {"label": DB.factions[id]["short"]})
	var side := func(m: MenuScreen, r: Rect2, i: int):
		Pix.panel(m, r)
		var f: Dictionary = DB.factions[ids[i]]
		m.draw_texture_rect(Art.tex("ui/emblem_%s.png" % ids[i]), Rect2(r.position.x + 8, r.position.y + 8, 32, 32), false)
		m.draw_texture_rect(Art.tex("portraits/%s.png" % f["portrait"]), Rect2(r.end.x - 40, r.position.y + 6, 32, 36), false)
		var y := r.position.y + 46
		for line in Pix.lines_of(f["name"], 31):
			Pix.text(m, Vector2(r.position.x + 8, y), line, Pix.GOLD)
			y += 10
		var lines := Pix.lines_of(f["bio"], 31)
		for k in mini(9, lines.size()):
			Pix.text(m, Vector2(r.position.x + 8, y + 4 + k * 10), lines[k], Pix.IVORY)
	var m := make(app, "FACTIONS", build, app.open.bind("hall"), side)
	m.list_rect = Rect2(4, 30, 106, 160)
	m.side_rect = Rect2(114, 30, 202, 160)
	return m


static func manuscripts(app) -> MenuScreen:
	var build := func():
		return DB.TRACK_ORDER.map(func(id):
			var found: bool = profile()["manuscripts"].has(id)
			return {"label": DB.manuscripts[id][0] if found else "Unrecovered", "off": not found,
				"why": "Recover it on the road: %s." % DB.tracks[id]["name"]})
	var side := func(m: MenuScreen, r: Rect2, i: int):
		Pix.panel(m, r)
		var id: String = DB.TRACK_ORDER[i]
		var found: bool = profile()["manuscripts"].has(id)
		m.draw_texture_rect(Art.tex("scenery/manuscript.png"), Rect2(r.get_center().x - 12, r.position.y + 8, 24, 28), false, Color.WHITE if found else Color(0.2, 0.2, 0.25))
		var text: String = DB.manuscripts[id][1] if found else "Somewhere on " + DB.tracks[id]["name"] + " a copy is waiting."
		var y := r.position.y + 44
		for line in Pix.lines_of(text, 22):
			Pix.text(m, Vector2(r.position.x + 9, y), line, Pix.IVORY if found else Pix.DIM)
			y += 10
	var m := make(app, "SACRED MANUSCRIPTS", build, app.open.bind("hall"), side)
	m.list_rect = Rect2(4, 30, 164, 160)
	m.side_rect = Rect2(170, 30, 146, 160)
	return m


static func rider_path(app) -> MenuScreen:
	var build := func():
		return []
	var side := func(m: MenuScreen, r: Rect2, _i: int):
		Pix.panel(m, r)
		var p := profile()
		var now := Progress.rank_index(p)
		for i in DB.ranks.size():
			var y := r.position.y + 10 + i * 14
			var col := Pix.BRIGHT if i == now else (Pix.EMERALD if i < now else Pix.DIM)
			Pix.text(m, Vector2(r.position.x + 12, y), "%d. %s" % [i + 1, DB.ranks[i][0]], col)
			Pix.text(m, Vector2(r.end.x - 10, y), "%d" % int(DB.ranks[i][1]), col, 1, 2)
		Pix.text(m, Vector2(160, r.position.y + 114), "DEVOTION %d" % int(p["points"]), Pix.GOLD, 1, 1)
		Pix.text(m, Vector2(160, r.position.y + 128), "Manuscripts %d/12   Roads kept %d/12" % [p["manuscripts"].size(), p["chapter"]], Pix.IVORY, 1, 1)
		Pix.text(m, Vector2(160, r.position.y + 142), "Devotion grows by finishing, seeking", Pix.DIM, 1, 1)
		Pix.text(m, Vector2(160, r.position.y + 151), "and protecting, never by striking.", Pix.DIM, 1, 1)
	var m := make(app, "THE RIDER'S PATH", build, app.open.bind("hall"), side)
	m.side_rect = Rect2(8, 28, 304, 164)
	return m


# ------------------------------------------------------------------ saves and options
static func saves(app) -> MenuScreen:
	var confirm := {"slot": -1}
	var build := func():
		var out := []
		for i in Save.SLOTS:
			var data := Save.peek(i)
			var text := "Slot %d  empty" % (i + 1) if data.is_empty() else "Slot %d  %s  road %d  $%d" % [i + 1, DB.characters[data["character"]]["name"].split(" ")[-1], data["chapter"] + 1 if data["chapter"] < 12 else 12, data["money"]]
			out.append({"label": text + ("  *" if i == Save.slot else ""),
				"ok": func():
					if not Save.load_slot(i):
						Save.new_game(i)
					app.main_menu(),
				"desc": "Load this rider, or begin a new one if the slot is empty."})
		for i in Save.SLOTS:
			out.append({"label": ("Confirm: erase slot %d" if confirm["slot"] == i else "New game in slot %d") % (i + 1),
				"ok": func():
					if Save.exists(i) and confirm["slot"] != i:
						confirm["slot"] = i
					else:
						Save.new_game(i)
						app.main_menu(),
				"desc": "Starts again. An occupied slot asks twice."})
		out.append({"label": "Back", "ok": app.main_menu})
		return out
	var m := make(app, "SAVE AND LOAD", build, app.main_menu)
	m.list_rect = Rect2(20, 34, 280, 152)
	return m


static func toggle(label: String, key: String, desc := "") -> Dictionary:
	return {"label": label, "value": func(): return "ON" if Settings.values[key] else "OFF",
		"adjust": func(_d): Settings.set_value(key, not Settings.values[key]), "desc": desc}


static func stepped(label: String, key: String, choices: Array, names: Array, desc := "") -> Dictionary:
	return {"label": label, "value": func(): return str(names[maxi(0, choices.find(int(Settings.values[key])))]),
		"adjust": func(d): Settings.set_value(key, choices[posmod(choices.find(int(Settings.values[key])) + d, choices.size())]),
		"desc": desc}


static func options(app, back: Callable) -> MenuScreen:
	var levels := range(11)
	var build := func():
		return [
			stepped("Difficulty", "difficulty", [0, 1, 2], ["EASY", "NORMAL", "HARD"]),
			stepped("Music volume", "music", levels, levels),
			stepped("Effects volume", "sfx", levels, levels),
			toggle("Fullscreen", "fullscreen"),
			toggle("CRT filter", "crt", "Scanlines and a little curve, like the old set."),
			toggle("Widescreen", "widescreen", "Shows more of the road: 398 pixels wide."),
			toggle("320 x 240 picture", "tall"),
			stepped("Game speed", "game_speed", [70, 80, 90, 100], ["70%", "80%", "90%", "100%"], "Accessibility: slows the whole race."),
			toggle("Auto accelerate", "auto_throttle", "Accessibility: the throttle is held for you."),
			toggle("Quick recovery", "quick_recover", "Accessibility: no run back to the bike."),
			toggle("Screen shake", "shake"),
			toggle("Screen flashes", "flashes"),
			{"label": "Controls, player 1", "ok": app.open.bind("controls1")},
			{"label": "Controls, player 2", "ok": app.open.bind("controls2")},
			{"label": "Credits and licences", "ok": app.open.bind("credits")},
			{"label": "Back", "ok": back},
		]
	var m := make(app, "OPTIONS", build, back)
	m.list_rect = Rect2(40, 28, 240, 164)
	return m


static func credits(app) -> MenuScreen:
	var build := func():
		return [{"label": "Back", "ok": app.open.bind("options")}]
	var side := func(m: MenuScreen, r: Rect2, _i: int):
		Pix.panel(m, r)
		var text := "The setting adapts The Pleiadian Wars: The Black Cube of Mars, Volumes 1-3, (c) 2026 The Logos / Moshe Reed. " \
			+ "Story text is shared under CC BY-SA 4.0: creativecommons.org/licenses/by-sa/4.0\n\n" \
			+ "Art, music and sound were generated for this game.\n\n" \
			+ "Made with Godot Engine, (c) 2014-present Godot Engine contributors, (c) 2007-2014 Juan Linietsky and Ariel Manzur. MIT licence.\n\n" \
			+ "Full texts are in the licenses folder."
		Pix.paragraph(m, r.position + Vector2(8, 8), text, 48, Pix.IVORY, 9)
	var m := make(app, "CREDITS", build, app.open.bind("options"), side)
	m.side_rect = Rect2(8, 26, 304, 140)
	m.list_rect = Rect2(110, 166, 100, 28)
	return m


static func controls(app, player: String) -> MenuScreen:
	var holder := {"menu": null}
	var build := func():
		var out := []
		for i in Settings.ACTIONS.size():
			out.append({"label": Settings.ACTION_NAMES[i], "value": func(): return Settings.key_name(player, i),
				"ok": func():
					holder["menu"].say("Press a key or pad button. Esc cancels.")
					holder["menu"].capture = func(ev):
						if ev is InputEventKey and ev.physical_keycode != KEY_ESCAPE:
							Settings.bind_key(player, i, ev.physical_keycode)
						elif ev is InputEventJoypadButton and ev.button_index != JOY_BUTTON_START:
							Settings.bind_pad(player, i, ev.button_index)
						holder["menu"].toast_t = 0.0,
				"desc": "Pad: %s. Choose, then press the new key or button." % Settings.pad_name(player, i)})
		out.append({"label": "Restore all defaults", "ok": func():
			Settings.reset_bindings()
			Settings.register_actions()
			Settings.save_file()})
		out.append({"label": "Back", "ok": app.open.bind("options")})
		return out
	var m := make(app, "CONTROLS P%s" % player.right(1), build, app.open.bind("options"))
	holder["menu"] = m
	m.list_rect = Rect2(40, 28, 240, 164)
	return m


# ------------------------------------------------------------------ campaigns
static func championship(app) -> MenuScreen:
	var build := func():
		var p := profile()
		var d: int = mini(p["division"], Progress.DIVISIONS.size() - 1)
		var div: Dictionary = Progress.DIVISIONS[d]
		var out := []
		for track in div["tracks"]:
			var done: bool = p["qualified"].has(track) or p["division"] >= Progress.DIVISIONS.size()
			out.append({"label": short_road(track), "value": func(): return "OK" if done else "",
				"ok": app.championship_race.bind(d, track), "desc": DB.tracks[track]["blurb"]})
		out.append({"label": "Garage", "ok": app.open_garage.bind(app.open.bind("championship"))})
		out.append({"label": "Back", "ok": app.main_menu})
		return out
	var side := func(m: MenuScreen, r: Rect2, i: int):
		Pix.panel(m, r)
		var p := profile()
		var d: int = mini(p["division"], Progress.DIVISIONS.size() - 1)
		var x := r.get_center().x
		var champion: bool = p["division"] >= Progress.DIVISIONS.size()
		Pix.text(m, Vector2(x, r.position.y + 8), "CHAMPION" if champion else "DIVISION %d OF 5" % (d + 1), Pix.GOLD, 1, 1)
		Pix.text(m, Vector2(x, r.position.y + 19), Progress.DIVISIONS[d]["name"], Pix.BRIGHT, 1, 1)
		var lines := ["Qualified %d/5" % (5 if champion else p["qualified"].size()), "Winner $%d" % (1400 + d * 2600),
			"Rivals: class %d" % (d + 1), "Yours: class %d" % int(DB.bikes[p["bike"]]["cls"]),
			"Condition %d%%" % int(p["bikes"][p["bike"]]["condition"]), money()]
		for k in lines.size():
			Pix.text(m, Vector2(x, r.position.y + 40 + k * 12), lines[k], Pix.IVORY, 1, 1)
		var k := 0
		for f in DB.factions:
			m.draw_texture_rect(Art.tex("ui/emblem_%s.png" % f), Rect2(r.position.x + 10 + (k % 3) * 46, r.position.y + 114 + (k / 3) * 22, 20, 20), false)
			k += 1
	var m := make(app, "CHAMPIONSHIP", build, app.main_menu, side)
	m.list_rect = Rect2(4, 30, 164, 160)
	m.side_rect = Rect2(170, 30, 146, 160)
	return m


static func campaign_map(app) -> MenuScreen:
	var chapters: Array = DB.story["chapters"]
	var build := func():
		var out := []
		var now: int = profile()["chapter"]
		for i in chapters.size():
			var open := i <= now
			out.append({"label": chapters[i]["title"] if open else "?", "off": not open, "why": "The road is not yet open.",
				"ok": app.chapter.bind(i)})
		out.append({"label": "Garage", "ok": app.open_garage.bind(app.story_menu)})
		out.append({"label": "Rider", "ok": app.open_characters.bind(app.story_menu)})
		out.append({"label": "Back", "ok": app.main_menu})
		return out
	var side := func(m: MenuScreen, _r: Rect2, i: int):
		var now: int = profile()["chapter"]
		m.draw_texture(Art.tex("ui/map.png"), Vector2.ZERO)
		var nodes: Array = [[34, 168], [58, 128], [40, 86], [94, 66], [122, 112], [140, 164], [192, 172], [210, 122], [178, 82], [226, 58], [268, 88], [282, 38]]
		for k in nodes.size():
			var at := Vector2(nodes[k][0], nodes[k][1])
			var col := Pix.EMERALD if k < now else (Pix.BRIGHT if k == now else Pix.DIM)
			m.draw_circle(at, 5, Pix.INK)
			m.draw_circle(at, 3.5, col)
			if k == i:
				m.draw_arc(at, 8.0 + sin(m.t * 6.0), 0, TAU, 24, Pix.BRIGHT, 1.0)
		Pix.text(m, Vector2(160, 4), "THE ROADS OF THE SEVEN STARS", Pix.GOLD, 1, 1)
		var card := Rect2(152, 130, 164, 62) if i < 6 else Rect2(4, 14, 164, 62)
		Pix.panel(m, card)
		if i < chapters.size():
			var c: Dictionary = chapters[i]
			var open := i <= now
			Pix.text(m, card.position + Vector2(7, 7), "ROAD %d" % (i + 1), Pix.GOLD)
			Pix.text(m, card.position + Vector2(7, 17), str(c["title"] if open else "Unknown").left(25), Pix.BRIGHT)
			Pix.text(m, card.position + Vector2(7, 30), ("Win the race" if int(c["place"]) == 1 else "Finish in the first %d" % int(c["place"])), Pix.IVORY)
			Pix.text(m, card.position + Vector2(7, 40), "Also: " + {"manuscript": "the manuscript", "sites": "three shrines", "prisoners": "free prisoners", "ally": "keep an ally"}[c["optional"]], Pix.EMERALD)
			Pix.text(m, card.position + Vector2(7, 50), "%s  %s" % [money(), "CLEARED" if i < now else ""], Pix.DIM)
		else:
			Pix.text(m, card.get_center() + Vector2(0, -3), ["Repair and upgrade", "Choose your rider", "Return to the temple"][i - chapters.size()], Pix.IVORY, 1, 1)
	var m := make(app, "", build, app.main_menu, side)
	m.list_rect = Rect2(-500, -500, 100, 180)      # the map itself is the list
	m.index = clampi(profile()["chapter"], 0, chapters.size() - 1)
	m.music = "title"
	return m


# ------------------------------------------------------------------ free modes
static func race_setup(app, mode: String) -> MenuScreen:
	var titles := {"quick": "QUICK RACE", "trial": "TIME TRIAL", "pilgrimage": "SACRED PILGRIMAGE", "survival": "SURVIVAL HIGHWAY", "versus": "TWO RIDERS"}
	var pick: Dictionary = app.pick
	var tracks := Progress.unlocked_tracks(profile())
	var riders: Array = profile()["unlocked"]
	var bikes: Array = profile()["bikes"].keys()
	for id in RaceSetup.bikes_of_class(1):
		if not bikes.has(id):
			bikes.append(id)
	var choose := func(key: String, list: Array, fallback) -> void:
		if not list.has(pick.get(key)):
			pick[key] = fallback
	choose.call("track", tracks, tracks[0])
	choose.call("character", riders, profile()["character"])
	choose.call("bike", bikes, profile()["bike"])
	choose.call("character2", DB.characters.keys(), "jacob")
	choose.call("bike2", DB.bikes.keys(), "emerald_scout")
	var cycle := func(label: String, key: String, list: Array, name_of: Callable) -> Dictionary:
		return {"label": label, "value": func(): return str(name_of.call(pick[key])).left(17),
			"adjust": func(d): pick[key] = list[posmod(list.find(pick[key]) + d, list.size())]}
	var build := func():
		var out := []
		out.append(cycle.call("Road", "track", tracks, short_road))
		var short := func(id): return DB.characters[id]["name"].replace("Master ", "").replace("Sir ", "").split(" ")[0]
		out.append(cycle.call("Rider" if mode != "versus" else "Rider 1", "character", riders, short))
		out.append(cycle.call("Bike" if mode != "versus" else "Bike 1", "bike", bikes, func(id): return DB.bikes[id]["name"]))
		if mode == "versus":
			out.append(cycle.call("Rider 2", "character2", DB.characters.keys(), short))
			out.append(cycle.call("Bike 2", "bike2", bikes, func(id): return DB.bikes[id]["name"]))
		if mode in ["quick", "versus", "survival"]:
			out.append(stepped("Difficulty", "difficulty", [0, 1, 2], ["EASY", "NORMAL", "HARD"]))
		out.append({"label": "RIDE", "ok": app.free_race.bind(mode)})
		out.append({"label": "Back", "ok": app.main_menu})
		return out
	var side := func(m: MenuScreen, r: Rect2, _i: int):
		Pix.panel(m, r)
		var def: Dictionary = DB.tracks[pick["track"]]
		m.draw_texture_rect_region(Art.tex("bg/%s_sky.png" % def["theme"]), Rect2(r.position + Vector2(5, 5), Vector2(r.size.x - 10, 80)), Rect2(0, 48, r.size.x - 10, 80))
		m.draw_texture_rect_region(Art.tex("bg/%s_far.png" % def["theme"]), Rect2(r.position + Vector2(5, 30), Vector2(r.size.x - 10, 72)), Rect2(0, 0, r.size.x - 10, 72))
		var y := r.position.y + 108
		for line in Pix.lines_of(def["blurb"], int((r.size.x - 14) / 6)):
			Pix.text(m, Vector2(r.position.x + 8, y), line, Pix.IVORY)
			y += 10
		if mode == "trial":
			Pix.text(m, Vector2(r.get_center().x, r.end.y - 12), "Best " + Pix.clock(profile()["records"].get(pick["track"], -1.0)), Pix.BRIGHT, 1, 1)
		if mode == "survival":
			Pix.text(m, Vector2(r.get_center().x, r.end.y - 12), "Best %.2f KM" % (profile()["survival_best"] / 1000.0), Pix.BRIGHT, 1, 1)
	var m := make(app, titles[mode], build, app.main_menu, side)
	m.list_rect = Rect2(4, 30, 170, 160)
	m.side_rect = Rect2(176, 30, 140, 160)
	return m
