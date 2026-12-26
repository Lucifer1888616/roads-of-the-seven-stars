class_name Pix
extends RefCounted
## Pixel lettering and the Kemetic frames used by every menu.

const GOLD := Color8(232, 184, 48)
const BRIGHT := Color8(255, 224, 128)
const IVORY := Color8(240, 232, 208)
const EMERALD := Color8(48, 208, 136)
const DEEP := Color8(8, 40, 40)
const INK := Color8(10, 6, 20)
const DIM := Color8(136, 128, 160)
const RED := Color8(232, 64, 48)
const BLUE := Color8(112, 176, 248)

static var order := ""


static func width(text: String, scale := 1) -> int:
	return maxi(0, text.length() * 6 - 1) * scale


## align: 0 left, 1 centre, 2 right.
static func text(ci: CanvasItem, pos: Vector2, s: String, col := IVORY, scale := 1, align := 0, shadow := true) -> void:
	if order == "":
		order = FileAccess.get_file_as_string("res://assets/ui/font.txt")
	var tex := Art.tex("ui/font.png")
	s = s.to_upper()
	var p := pos.floor()
	if align == 1:
		p.x -= width(s, scale) / 2
	elif align == 2:
		p.x -= width(s, scale)
	for pass_no in (2 if shadow else 1):
		var at := p + (Vector2(scale, scale) if shadow and pass_no == 0 else Vector2.ZERO)
		var tint := INK if shadow and pass_no == 0 else col
		for i in s.length():
			var g := order.find(s[i])
			if g > 0 or s[i] == "A":
				ci.draw_texture_rect_region(tex, Rect2(at + Vector2(i * 6 * scale, 0), Vector2(5, 7) * scale), Rect2(g * 6, 0, 5, 7), tint)


static func lines_of(s: String, columns: int) -> PackedStringArray:
	var lines := PackedStringArray()
	for para in s.split("\n"):
		var line := ""
		for word in para.split(" "):
			if line != "" and line.length() + 1 + word.length() > columns:
				lines.append(line)
				line = word
			else:
				line += (" " if line != "" else "") + word
		lines.append(line)
	return lines


static func paragraph(ci: CanvasItem, pos: Vector2, s: String, columns: int, col := IVORY, spacing := 10) -> int:
	var lines := lines_of(s, columns)
	for i in lines.size():
		text(ci, pos + Vector2(0, i * spacing), lines[i], col)
	return lines.size() * spacing


static func panel(ci: CanvasItem, r: Rect2, fill := Color(0.03, 0.09, 0.11, 0.94)) -> void:
	ci.draw_rect(r, fill)
	ci.draw_rect(r.grow(-0.5), INK, false, 1.0)
	ci.draw_rect(r.grow(-1.5), GOLD, false, 1.0)
	ci.draw_rect(r.grow(-3.5), Color8(24, 112, 80), false, 1.0)
	for corner in [r.position, Vector2(r.end.x - 5, r.position.y), Vector2(r.position.x, r.end.y - 5), r.end - Vector2(5, 5)]:
		ci.draw_rect(Rect2(corner, Vector2(5, 5)), GOLD)
		ci.draw_rect(Rect2(corner + Vector2(2, 2), Vector2(1, 1)), INK)


static func bar(ci: CanvasItem, r: Rect2, value: float, col: Color) -> void:
	ci.draw_rect(r, INK)
	var w := floorf((r.size.x - 2) * clampf(value, 0.0, 1.0))
	ci.draw_rect(Rect2(r.position + Vector2.ONE, Vector2(w, r.size.y - 2)), col)
	for x in range(5, int(r.size.x) - 1, 5):
		ci.draw_rect(Rect2(r.position + Vector2(x, 1), Vector2(1, r.size.y - 2)), Color(0, 0, 0, 0.45))


static func ordinal(n: int) -> String:
	if n % 100 >= 11 and n % 100 <= 13:
		return "%dth" % n
	return "%d%s" % [n, {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")]


static func clock(seconds: float) -> String:
	if seconds < 0.0:
		return "--:--.--"
	return "%d:%05.2f" % [int(seconds) / 60, fmod(seconds, 60.0)]
