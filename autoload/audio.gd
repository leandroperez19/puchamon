extends Node
## Music with crossfade, one-shot SFX, voice barks that duck the music,
## and stop_music_scratch() for the record-scratch moments.

const SCRATCH := "res://assets/audio/sfx/record_scratch.wav"
const SFX_DIR := "res://assets/audio/sfx/%s.wav"
const MUSIC_DIR := "res://assets/audio/music/%s.ogg"
const DUCK_DB := -10.0

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _current_path := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_a = _make_player("Music")
	_music_b = _make_player("Music")
	_voice = _make_player("Voice")
	_voice.finished.connect(_unduck)


func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func play_music(path: String, fade := 0.6) -> void:
	if path == _current_path or not ResourceLoader.exists(path):
		return
	_current_path = path
	var old := _music_a if _music_a.playing else _music_b
	var next := _music_b if old == _music_a else _music_a
	var stream: AudioStream = load(path)
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	next.stream = stream
	next.volume_db = -40.0
	next.play()
	var tween := create_tween().set_parallel()
	tween.tween_property(next, "volume_db", 0.0, fade)
	if old.playing:
		tween.tween_property(old, "volume_db", -40.0, fade)
		tween.chain().tween_callback(old.stop)


func stop_music(fade := 0.4) -> void:
	_current_path = ""
	for p in [_music_a, _music_b]:
		if p.playing:
			create_tween().tween_property(p, "volume_db", -40.0, fade).finished.connect(p.stop)


## Cut the music dead and play the record scratch.
func stop_music_scratch() -> void:
	_current_path = ""
	_music_a.stop()
	_music_b.stop()
	sfx(SCRATCH)


## Short sound by name: "hit" plays assets/audio/sfx/hit.wav (silent if missing).
func play_sfx(name: String, pitch := 1.0) -> void:
	sfx(SFX_DIR % name, pitch)


## Music by name: "town" plays assets/audio/music/town.ogg.
func play_track(name: String) -> void:
	play_music(MUSIC_DIR % name)


func sfx(path: String, pitch := 1.0) -> void:
	if not ResourceLoader.exists(path):
		return
	var p := _make_player("SFX")
	p.stream = load(path)
	p.pitch_scale = pitch
	p.finished.connect(p.queue_free)
	p.play()


func voice(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	_voice.stream = load(path)
	_voice.play()
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), DUCK_DB)


func _unduck() -> void:
	Settings.apply()
