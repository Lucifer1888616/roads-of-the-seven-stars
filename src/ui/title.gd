class_name TitleScreen
extends Screen
## The road into the stars, with the Lady above it.


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	Sound.play_music("title")


func _draw() -> void:
	var w := width()
	var h := height()
	MenuScreen.backdrop(self, "veil", w, h, t * 2.0)
	# A road running to the horizon.
	var hz := 150.0
	draw_rect(Rect2(0, hz, w, h - hz), Color8(24, 16, 56))
	for i in int(h - hz):
		var p := (i + 1.0) / (h - hz)
		var half := 6.0 + p * 190.0
		var band := int(fposmod(1.0 / (p + 0.06) * 3.0 + t * 7.0, 2.0))
		var cx := w / 2.0 + sin(t * 0.4) * 30.0 * (1.0 - p)
		draw_rect(Rect2(cx - half * 1.14, hz + i, half * 2.28, 1), Color8(64, 232, 248) if band else Color8(168, 72, 248))
		draw_rect(Rect2(cx - half, hz + i, half * 2.0, 1), Color8(72, 64, 112) if band else Color8(80, 72, 120))
		if band:
			draw_rect(Rect2(cx - half * 0.02 - 1, hz + i, half * 0.04 + 1, 1), Color.WHITE)
	var goddess := Art.tex("portraits/minhapi.png")
	var bob := floorf(sin(t * 1.4) * 2.0)
	for k in 3:
		draw_arc(Vector2(w / 2, 116 + bob), 58.0 + k * 7.0 + sin(t * 2.0 + k) * 2.0, 0, TAU, 48, Color(1.0, 0.85, 0.4, 0.28 - k * 0.07), 1.0)
	draw_texture(goddess, Vector2(w / 2 - 48, 74 + bob))
	var sheet := Art.rider_sheet("divine", "human", Color("#20c890"), Color("#20905c"), Color("#e8b830"))
	var lean := int(round(sin(t * 0.9) * 2.0))
	draw_texture_rect_region(sheet, Rect2(w / 2 - 44 + sin(t * 0.9) * 40.0, h - 84, 88, 80), Art.frame_rect("lean%d" % lean))
	draw_texture(Art.tex("ui/logo.png"), Vector2(w / 2 - 152, 4))
	if int(t * 1.6) % 2 == 0:
		Pix.text(self, Vector2(w / 2, h - 11), "PRESS START", Pix.BRIGHT, 1, 1)
	Pix.text(self, Vector2(4, h - 11), "V" + str(ProjectSettings.get_setting("application/config/version")), Pix.DIM)


func _unhandled_input(event: InputEvent) -> void:
	if t > 0.3 and (pressed(event, "ok") or pressed(event, "pause")):
		Sound.play("select")
		app.main_menu()
