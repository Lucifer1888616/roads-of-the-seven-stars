class_name Hud
extends RefCounted
## The dashboard and on-road readouts.


static func nearest_rival(race: Race, r: Rider) -> Rider:
	var best: Rider = null
	var d := 30.0
	for o in race.riders:
		if o != r and not o.out() and absf(o.z - r.z) + absf(o.x - r.x) < d:
			d = absf(o.z - r.z) + absf(o.x - r.x)
			best = o
	return best


static func dashboard(ci: CanvasItem, area: Rect2, race: Race, r: Rider) -> void:
	ci.draw_rect(area, Color8(12, 24, 32))
	ci.draw_rect(Rect2(area.position, Vector2(area.size.x, 1)), Pix.GOLD)
	ci.draw_rect(Rect2(area.position + Vector2(0, 1), Vector2(area.size.x, 1)), Color8(24, 112, 80))
	var w := area.size.x
	var x := area.position.x
	var y := area.position.y + 4.0
	# Speed.
	Pix.text(ci, Vector2(x + 40, y), "%d" % int(r.mph()), Pix.BRIGHT, 2, 2)
	Pix.text(ci, Vector2(x + 43, y + 7), "MPH", Pix.DIM)
	var total := race.riders.filter(func(o): return not o.enforcer).size()
	var line2 := y + 17.0
	if race.survival:
		Pix.text(ci, Vector2(x + 4, line2), "TIME %d" % ceili(race.clock), Pix.RED if race.clock < 10.0 else Pix.IVORY)
	elif not race.timed:
		Pix.text(ci, Vector2(x + 4, line2), "PILGRIM", Pix.EMERALD)
	elif total > 1:
		Pix.text(ci, Vector2(x + 4, line2), "%s/%d" % [Pix.ordinal(r.place), total], Pix.IVORY)
	else:
		Pix.text(ci, Vector2(x + 4, line2), Pix.clock(race.time), Pix.IVORY)
	# Rider, machine and Ka.
	var mx := x + 68.0
	var labels := ["YOU", "BIKE", "KA"]
	var values := [r.stamina / 100.0, r.condition / 100.0, r.ka / 100.0]
	var cols := [Pix.EMERALD if r.stamina > 30.0 else Pix.RED, Pix.GOLD if r.condition > 30.0 else Pix.RED,
		Pix.BRIGHT if r.ka >= 100.0 and int(race.time * 6.0) % 2 == 0 else Pix.BLUE]
	for i in 3:
		Pix.text(ci, Vector2(mx, y - 1 + i * 8), labels[i], Pix.DIM)
		Pix.bar(ci, Rect2(mx + 26, y - 1 + i * 8, 52, 7), values[i], cols[i])
	# Equipment and the rider alongside.
	var rx := x + 154.0
	Pix.text(ci, Vector2(rx, y - 1), DB.weapons[r.weapon]["name"].left(16), Pix.IVORY)
	var rival := nearest_rival(race, r)
	if rival != null:
		Pix.text(ci, Vector2(rx, y + 9), rival.name.left(11), Pix.EMERALD if rival.ally else Pix.RED)
		Pix.bar(ci, Rect2(rx, y + 17, 66, 6), rival.stamina / 100.0, Pix.EMERALD if rival.ally else Pix.RED)
	# Distance.
	var dist := r.z / 1000.0 if race.survival else maxf(0.0, race.track.length - r.z) / 1000.0
	Pix.text(ci, Vector2(x + w - 4, y - 1), "%.2f KM" % dist, Pix.IVORY, 1, 2)
	Pix.text(ci, Vector2(x + w - 4, y + 7), "RIDDEN" if race.survival else "TO GO", Pix.DIM, 1, 2)
	Pix.text(ci, Vector2(x + w - 4, y + 17), Pix.clock(race.time), Pix.GOLD, 1, 2)


## Thin strip along the top showing where everyone is.
static func progress_strip(ci: CanvasItem, area: Rect2, race: Race, r: Rider) -> void:
	if race.survival:
		return
	ci.draw_rect(area, Color(0, 0, 0, 0.55))
	for o in race.riders:
		if o == r or o.enforcer:
			continue
		var px := area.position.x + area.size.x * clampf(o.z / race.track.length, 0.0, 1.0)
		ci.draw_rect(Rect2(floorf(px) - 1, area.position.y, 2, area.size.y), o.paint)
	var me := area.position.x + area.size.x * clampf(r.z / race.track.length, 0.0, 1.0)
	ci.draw_rect(Rect2(floorf(me) - 2, area.position.y - 1, 4, area.size.y + 2), Color.WHITE)


static func compact(ci: CanvasItem, area: Rect2, race: Race, r: Rider) -> void:
	var y := area.end.y - 11.0
	ci.draw_rect(Rect2(area.position.x, y - 2, area.size.x, 13), Color(0.03, 0.08, 0.1, 0.8))
	Pix.text(ci, Vector2(area.position.x + 3, y), "P%d %d MPH %s" % [r.human + 1, int(r.mph()), Pix.ordinal(r.place)], Pix.BRIGHT)
	Pix.bar(ci, Rect2(area.position.x + 108, y, 46, 7), r.stamina / 100.0, Pix.EMERALD)
	Pix.bar(ci, Rect2(area.position.x + 158, y, 46, 7), r.condition / 100.0, Pix.GOLD)
	Pix.bar(ci, Rect2(area.position.x + 208, y, 30, 7), r.ka / 100.0, Pix.BLUE)
	Pix.text(ci, Vector2(area.end.x - 3, y), "%.2f KM" % (maxf(0.0, race.track.length - r.z) / 1000.0), Pix.IVORY, 1, 2)
