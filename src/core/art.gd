class_name Art
extends RefCounted
## Texture cache and the palette swap that dresses riders in faction colours.

const MARKERS := {
	"paint": [Color8(96, 0, 96), Color8(160, 0, 160), Color8(216, 0, 216), Color8(255, 0, 255)],
	"suit": [Color8(0, 96, 96), Color8(0, 160, 160), Color8(0, 216, 216), Color8(0, 255, 255)],
	"trim": [Color8(96, 96, 0), Color8(160, 160, 0), Color8(216, 216, 0), Color8(255, 255, 0)],
}
const SHADES := [0.45, 0.7, 0.95, 1.22]

static var cache := {}
static var sheet_info: Dictionary = {}


static func tex(path: String) -> Texture2D:
	if not cache.has(path):
		cache[path] = load("res://assets/" + path) if ResourceLoader.exists("res://assets/" + path) else null
	return cache[path]


static func sheet() -> Dictionary:
	if sheet_info.is_empty():
		sheet_info = DB.load_json("res://assets/sprites/sheet.json")
	return sheet_info


static func shade(c: Color, level: int) -> Color:
	var k: float = SHADES[level]
	var lift := 0.08 if k > 1.0 else 0.0
	return Color(minf(1.0, c.r * k + lift), minf(1.0, c.g * k + lift), minf(1.0, c.b * k + lift))


static func rider_sheet(body: String, head: String, paint: Color, suit: Color, trim: Color) -> Texture2D:
	var key := "%s_%s_%s_%s_%s" % [body, head, paint.to_html(false), suit.to_html(false), trim.to_html(false)]
	if cache.has(key):
		return cache[key]
	var img: Image = tex("sprites/%s_%s.png" % [body, head]).get_image()
	img.convert(Image.FORMAT_RGBA8)
	var swap := {}
	var colours := {"paint": paint, "suit": suit, "trim": trim}
	for part in MARKERS:
		for i in 4:
			swap[MARKERS[part][i].to_rgba32()] = shade(colours[part], i).to_rgba32()
	var data := img.get_data()
	for i in range(0, data.size(), 4):
		if data[i + 3] == 0:
			continue
		var from := (data[i] << 24) | (data[i + 1] << 16) | (data[i + 2] << 8) | data[i + 3]
		if swap.has(from):
			var to: int = swap[from]
			data[i] = (to >> 24) & 255
			data[i + 1] = (to >> 16) & 255
			data[i + 2] = (to >> 8) & 255
	var out := ImageTexture.create_from_image(Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data))
	cache[key] = out
	return out


static func sheet_for(r: Rider) -> Texture2D:
	return rider_sheet(r.body, r.head, r.paint, r.suit, r.trim)


static func frame_rect(frame: String) -> Rect2:
	var info := sheet()
	var i: int = info["frames"].find(frame)
	return Rect2(maxi(i, 0) * info["w"], 0, info["w"], info["h"])
