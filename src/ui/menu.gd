class_name MenuScreen
extends Screen
## A list with an optional side panel; almost every screen is one of these.
##
## item: {label, ok: Callable, adjust: Callable(dir), value: Callable -> String,
##        off: bool, desc: String}

var title := ""
var build: Callable                 # -> Array of items; re-read after every change
var side: Callable                  # (screen, rect, index)
var back: Callable
var index := 0
var scroll := 0
var list_rect := Rect2(8, 30, 150, 160)
var side_rect := Rect2(162, 30, 150, 160)
var theme_id := "sanctuary"
var music := "menu"
var items: Array = []
var toast := ""
var toast_t := 0.0
var capture: Callable               # set while waiting for a key or button


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	Sound.play_music(music)
	refresh()


func refresh() -> void:
	items = build.call()
	index = clampi(index, 0, maxi(0, items.size() - 1))


func say(s: String) -> void:
	toast = s
	toast_t = 2.2


func rows() -> int:
	return int((list_rect.size.y - 14) / 12)


func _process(delta: float) -> void:
	super(delta)
	toast_t -= delta


static func backdrop(ci: CanvasItem, theme_name: String, w: float, h: float, time: float) -> void:
	var sky := Art.tex("bg/%s_sky.png" % theme_name)
	ci.draw_rect(Rect2(0, 0, w, h), Pix.INK)
	ci.draw_rect(Rect2(0, 128, w, 62), Color8(20, 30, 48))
	for layer in [[sky, 0.0, 4.0], [Art.tex("bg/%s_far.png" % theme_name), 108.0, 9.0], [Art.tex("bg/%s_near.png" % theme_name), 142.0, 18.0]]:
		var x := -fposmod(floorf(time * layer[2]), 512.0)
		while x < w:
			ci.draw_texture(layer[0], Vector2(x, layer[1]))
			x += 512.0
	ci.draw_rect(Rect2(0, 190, w, h - 190), Color8(12, 20, 28))


func _draw() -> void:
	backdrop(self, theme_id, width(), height(), t)
	draw_set_transform(Vector2(margin(), floorf((height() - 224.0) / 2.0)))
	if title != "":
		var scale := 2 if Pix.width(title, 2) < 300 else 1
		Pix.text(self, Vector2(160, 8), title, Pix.BRIGHT, scale, 1)
	if not items.is_empty() or not side.is_valid():
		Pix.panel(self, list_rect)
	var visible_rows := rows()
	scroll = clampi(scroll, maxi(0, index - visible_rows + 1), index)
	scroll = clampi(scroll, 0, maxi(0, items.size() - visible_rows))
	for i in range(scroll, mini(items.size(), scroll + visible_rows)):
		var it: Dictionary = items[i]
		var y := list_rect.position.y + 8 + (i - scroll) * 12
		var here := i == index
		var col := Pix.DIM if it.get("off", false) else (Pix.BRIGHT if here else Pix.IVORY)
		if here:
			draw_rect(Rect2(list_rect.position.x + 5, y - 2, list_rect.size.x - 10, 11), Color8(24, 112, 80, 200))
		var columns := int((list_rect.size.x - 18) / 6)
		var label: String = it["label"]
		if it.has("value"):
			var v: String = it["value"].call()
			label = label.left(columns - v.length() - 1)
			Pix.text(self, Vector2(list_rect.end.x - 8, y), v, Pix.EMERALD if here else Pix.DIM, 1, 2)
		Pix.text(self, Vector2(list_rect.position.x + 9, y), label.left(columns), col)
	if scroll > 0:
		Pix.text(self, Vector2(list_rect.end.x - 10, list_rect.position.y - 3), "+", Pix.GOLD)
	if scroll + visible_rows < items.size():
		Pix.text(self, Vector2(list_rect.end.x - 10, list_rect.end.y - 4), "+", Pix.GOLD)
	if side.is_valid():
		side.call(self, side_rect, index)
	var foot := toast if toast_t > 0.0 else ""
	if foot == "" and index < items.size():
		foot = items[index].get("desc", "")
	if foot != "":
		var lines := Pix.lines_of(foot, 50)
		for i in mini(3, lines.size()):
			Pix.text(self, Vector2(160, 194 + i * 10), lines[i], Pix.BRIGHT if toast_t > 0.0 else Pix.IVORY, 1, 1)
	draw_set_transform(Vector2.ZERO)


func _unhandled_input(event: InputEvent) -> void:
	if capture.is_valid():
		if event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventJoypadButton):
			var done_with := capture
			capture = Callable()
			done_with.call(event)
			get_viewport().set_input_as_handled()
			refresh()
		return
	if pressed(event, "up") or pressed(event, "down"):
		if not items.is_empty():
			index = posmod(index + (1 if pressed(event, "down") else -1), items.size())
			Sound.play("move")
	elif pressed(event, "left") or pressed(event, "right"):
		if index < items.size() and items[index].has("adjust"):
			items[index]["adjust"].call(1 if pressed(event, "right") else -1)
			Sound.play("move")
			refresh()
	elif pressed(event, "ok"):
		if index >= items.size():
			return
		var it: Dictionary = items[index]
		if it.has("ok") and not it.get("off", false):
			Sound.play("select")
			it["ok"].call()
		elif it.has("adjust") and not it.get("off", false):
			it["adjust"].call(1)
			Sound.play("move")
		else:
			Sound.play("deny")
			if it.get("off", false) and it.has("why"):
				say(it["why"])
		if is_inside_tree():
			refresh()
	elif pressed(event, "back"):
		if back.is_valid():
			Sound.play("move")
			back.call()
