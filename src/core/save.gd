extends Node
## Three save slots, plus one ghost file per track.

const SLOTS := 3

var slot := 0
var profile: Dictionary = {}
var persist := true        # tests turn this off


func _ready() -> void:
	for i in SLOTS:
		if exists(i):
			slot = i
			break
	if not load_slot(slot):
		profile = Progress.new_profile()


static func path(i: int) -> String:
	return "user://slot_%d.json" % (i + 1)


func exists(i: int) -> bool:
	return FileAccess.file_exists(path(i))


func peek(i: int) -> Dictionary:
	if not exists(i):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path(i)))
	return Progress.upgrade_profile(parsed) if parsed is Dictionary else {}


func load_slot(i: int) -> bool:
	var data := peek(i)
	if data.is_empty():
		return false
	slot = i
	profile = data
	return true


func new_game(i: int) -> void:
	slot = i
	profile = Progress.new_profile()
	write()


func write() -> void:
	if not persist:
		return
	# Write beside the old file first so a crash cannot destroy a save.
	var tmp := path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Cannot save: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(profile, "\t"))
	f.close()
	DirAccess.rename_absolute(tmp, path(slot))


func load_ghost(track: String) -> Dictionary:
	var file := "user://ghost_%d_%s.json" % [slot + 1, track]
	if not FileAccess.file_exists(file):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(file))
	return parsed if parsed is Dictionary else {}


func save_ghost(track: String, data: Dictionary) -> void:
	if not persist:
		return
	var f := FileAccess.open("user://ghost_%d_%s.json" % [slot + 1, track], FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
