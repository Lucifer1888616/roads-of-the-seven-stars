extends Node
## Music, effects and the two engine notes.

var music := AudioStreamPlayer.new()
var voices: Array[AudioStreamPlayer] = []
var engines: Array[AudioStreamPlayer] = []
var current := ""
var next_voice := 0
var cache := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		voices.append(p)
	var loop: AudioStreamWAV = load("res://assets/sfx/engine.wav")
	loop = loop.duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_begin = 0
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.stream = loop
		add_child(p)
		engines.append(p)
	Settings.changed.connect(apply_volume)
	apply_volume()


static func db_for(level: int) -> float:
	return -80.0 if level <= 0 else linear_to_db(level / 10.0)


func apply_volume() -> void:
	music.volume_db = db_for(Settings.values["music"]) - 5.0


func play_music(track: String) -> void:
	if track == current:
		return
	current = track
	music.stop()
	var path := "res://assets/music/%s.ogg" % track
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStreamOggVorbis = load(path)
	stream.loop = track != "gameover"
	music.stream = stream
	music.play()


func play(sound: String, gain := 1.0, pitch := 1.0) -> void:
	if not cache.has(sound):
		var path := "res://assets/sfx/%s.wav" % sound
		cache[sound] = load(path) if ResourceLoader.exists(path) else null
	if cache[sound] == null:
		return
	var p := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	p.stream = cache[sound]
	p.volume_db = db_for(Settings.values["sfx"]) + linear_to_db(clampf(gain, 0.02, 1.0)) - 3.0
	p.pitch_scale = pitch
	p.play()


## speed is 0..1 of top speed; a false "on" silences the engine.
func engine(index: int, speed: float, on: bool, gain := 1.0) -> void:
	var p := engines[index]
	if not on or Settings.values["sfx"] <= 0:
		p.stop()
		return
	if not p.playing:
		p.play()
	# Four gears: the note climbs, drops, and climbs again.
	var gear := mini(3, int(speed * 4.0))
	var within := clampf(speed * 4.0 - gear, 0.0, 1.2)
	p.pitch_scale = 0.75 + gear * 0.2 + within * 0.7
	p.volume_db = db_for(Settings.values["sfx"]) - 14.0 + within * 3.0 + linear_to_db(gain)


func stop_engines() -> void:
	for p in engines:
		p.stop()
