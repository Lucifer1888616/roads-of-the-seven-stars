class_name Results
extends Screen
## The finishing order and what it was worth.

var config: Dictionary
var result: Dictionary
var outcome: Dictionary


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	Sound.play_music("results" if outcome["success"] or config["mode"] in ["pilgrimage", "survival"] else "gameover")


func heading() -> String:
	if result["busted"]:
		return "SEIZED!"
	if result["wrecked"]:
		return "WRECKED"
	match config["mode"]:
		"survival":
			return "THE ROAD ENDS"
		"pilgrimage":
			return "PILGRIMAGE COMPLETE"
		"trial":
			return "NEW RECORD!" if result.get("new_record", false) else "TIME"
		"story", "championship":
			return "QUALIFIED" if outcome["success"] else "NOT QUALIFIED"
		"versus":
			return "RACE OVER"
	return "%s PLACE" % Pix.ordinal(result["place"])


func _draw() -> void:
	var w := width()
	MenuScreen.backdrop(self, DB.tracks[config["track"]]["theme"], w, height(), t)
	draw_set_transform(Vector2(margin(), floorf((height() - 224.0) / 2.0)))
	Pix.panel(self, Rect2(8, 6, 304, 212))
	Pix.text(self, Vector2(160, 13), heading(), Pix.BRIGHT if outcome["success"] else Pix.RED, 2, 1)
	Pix.text(self, Vector2(160, 31), DB.tracks[config["track"]]["name"], Pix.GOLD, 1, 1)
	var y := 44
	var table: Array = result["standings"]
	if config["mode"] == "survival":
		Pix.text(self, Vector2(160, 60), "DISTANCE  %.2f KM" % (result["distance"] / 1000.0), Pix.IVORY, 1, 1)
		Pix.text(self, Vector2(160, 72), "CHECKPOINTS  %d" % result["checkpoints"], Pix.IVORY, 1, 1)
		Pix.text(self, Vector2(160, 84), "BEST  %.2f KM" % (Save.profile["survival_best"] / 1000.0), Pix.EMERALD, 1, 1)
		y = 100
	elif config["mode"] == "trial":
		Pix.text(self, Vector2(160, 62), Pix.clock(result["time"]), Pix.BRIGHT, 3, 1)
		Pix.text(self, Vector2(160, 92), "BEST  " + Pix.clock(Save.profile["records"].get(config["track"], -1.0)), Pix.EMERALD, 1, 1)
		y = 106
	elif config["mode"] != "pilgrimage":
		# The front of the field, and always the players.
		var listed := 0
		for i in table.size():
			var row: Dictionary = table[i]
			if listed >= 7 and row["human"] < 0:
				continue
			var col := Pix.BRIGHT if row["human"] >= 0 else Pix.IVORY
			Pix.text(self, Vector2(24, y), "%d" % (i + 1), col, 1, 2)
			var emblem := Art.tex("ui/emblem_%s.png" % row["faction"])
			draw_texture_rect(emblem, Rect2(29, y - 1, 9, 9), false)
			var who: String = ("P%d " % (row["human"] + 1) if config["mode"] == "versus" and row["human"] >= 0 else "") + row["name"]
			Pix.text(self, Vector2(42, y), who.left(22), col)
			Pix.text(self, Vector2(296, y), "OUT" if row["out"] else (Pix.clock(row["time"]) if row["time"] >= 0.0 else "RIDING"), col, 1, 2)
			y += 10
			listed += 1
	y += 4
	var extra: Array = outcome["lines"].duplicate()
	var s: Dictionary = result["stats"]
	extra.append("Top %d MPH  Falls %d  Near misses %d" % [int(s["top_speed"]), s["crashes"], s["near_miss"]])
	if outcome["money"] > 0 or outcome["points"] > 0:
		extra.append("Prize $%d   Devotion +%d" % [outcome["money"], outcome["points"]])
	for line in extra:
		if y > 196:
			break
		Pix.text(self, Vector2(160, y), line, Pix.EMERALD, 1, 1)
		y += 10
	if t > 0.8 and int(t * 2.0) % 2 == 0:
		Pix.text(self, Vector2(160, 207), "PRESS START", Pix.IVORY, 1, 1)
	draw_set_transform(Vector2.ZERO)


func _unhandled_input(event: InputEvent) -> void:
	if t > 0.8 and (pressed(event, "ok") or pressed(event, "pause") or pressed(event, "back")):
		Sound.play("select")
		app.after_results(config, result, outcome)
