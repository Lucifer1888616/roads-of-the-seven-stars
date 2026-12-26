class_name Cutscene
extends Screen
## Dialogue over a moving backdrop, typed out line by line.

const NAMES := {"moshe": "Moshe Reed", "jacob": "Sir Jacob", "sean": "Master Sean", "minhapi": "Min-Hapi", "elara": "Elara",
	"vrakh": "Vrakh", "sethrak": "Sethrak", "cube": "Censor of the Legion", "aion": "AION-7", "tzira": "Tz'ira", "dax": "Dax"}

var lines: Array
var theme_id := "sanctuary"
var music := "temple"
var finished: Callable
var at := 0
var shown := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	Sound.play_music(music)


func _process(delta: float) -> void:
	super(delta)
	shown += delta * 55.0


func _draw() -> void:
	var w := width()
	var h := height()
	MenuScreen.backdrop(self, theme_id, w, h, t)
	var line: Dictionary = lines[at]
	var who: String = line["who"]
	var m := margin()
	var bob := floorf(sin(t * 2.0))
	if who == "minhapi":
		var tex := Art.tex("portraits/minhapi.png")
		for k in 4:
			draw_arc(Vector2(w / 2, 82), 56.0 + k * 9.0 + sin(t * 1.7 + k) * 2.0, 0, TAU, 56, Color(0.45, 1.0, 0.7, 0.3 - k * 0.06), 1.0)
		draw_texture(tex, Vector2(w / 2 - 48, 16 + bob))
	elif who != "":
		draw_texture_rect(Art.tex("portraits/%s.png" % who), Rect2(w / 2 - 64, 4 + bob, 128, 144), false)
	Pix.panel(self, Rect2(m + 6, 150, 308, 70))
	if who != "":
		Pix.text(self, Vector2(m + 16, 156), NAMES.get(who, who), Pix.EMERALD if who == "minhapi" else Pix.GOLD)
	var text: String = line["text"]
	var wrapped := Pix.lines_of(text, 48)
	var left := int(shown)
	for i in wrapped.size():
		if left <= 0:
			break
		Pix.text(self, Vector2(m + 16, (170 if who != "" else 162) + i * 10), wrapped[i].left(left), Pix.IVORY)
		left -= wrapped[i].length()
	Pix.text(self, Vector2(m + 306, 210), "%d/%d" % [at + 1, lines.size()], Pix.DIM, 1, 2)


func _unhandled_input(event: InputEvent) -> void:
	if pressed(event, "ok"):
		if shown < lines[at]["text"].length():
			shown = 1000.0
		else:
			advance()
	elif pressed(event, "back") or pressed(event, "pause"):
		at = lines.size() - 1
		advance()


func advance() -> void:
	at += 1
	shown = 0.0
	Sound.play("move")
	if at >= lines.size():
		at = lines.size() - 1
		set_process_unhandled_input(false)
		finished.call()
