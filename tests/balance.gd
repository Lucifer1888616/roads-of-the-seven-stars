extends Node
## How does a capable autopilot fare on each chapter with each bike of the class,
## stock and fully upgraded?  godot --headless --fixed-fps 60 --path . res://tests/balance.tscn


func _ready() -> void:
	Settings.persist = false
	Save.persist = false
	for i in 12:
		var ch: Dictionary = DB.story["chapters"][i]
		var line := "%-11s need %d:" % [ch["track"], int(ch["place"])]
		for level in [0, 3]:
			var places := []
			var wins := 0
			for bike in RaceSetup.bikes_of_class(Progress.CHAPTER_CLASS[i]):
				var up := {"engine": level, "tires": level, "brakes": level, "armor": level}
				var race := RaceSetup.build({"mode": "story", "track": ch["track"], "chapter": i, "length": 1.0 + i * 0.04,
					"seed": 100 + i, "difficulty": 1, "players": [{"character": "moshe", "bike": bike, "upgrades": up}]})
				var p: Rider = race.humans()[0]
				var t := 0.0
				while not race.over and t < 400.0:
					if p.riding():
						RaceAI.drive(race, p, 1.0 / 60.0)
						p.input["special"] = p.ka >= 100.0
					else:
						p.input["throttle"] = true
					race.step(1.0 / 60.0)
					race.events.clear()
					t += 1.0 / 60.0
				places.append("%d%s c%d" % [p.place, ["", "", "", "", "", "F", "W", "B"][p.state], p.stats["crashes"]])
				if p.state == Rider.State.FINISHED and p.place <= int(ch["place"]):
					wins += 1
			line += "  upg%d %s pass %d/4" % [level, str(places), wins]
		print(line)
	get_tree().quit()
