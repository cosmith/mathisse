extends Node
## Sound effects and music (autoload "Sfx"). All sounds are made by tools/make_audio.py and
## live in assets/audio. Two buses: Music (quiet, ducked by effects) and Sfx (with a little
## room reverb so that the sounds sit together).

const DIR := "res://assets/audio/"
const POOL := 12

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_name := ""
var _music_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	_music_b = AudioStreamPlayer.new()
	_music_b.bus = "Music"
	add_child(_music_b)
	Store.changed.connect(_apply_mute)
	_apply_mute()


func _setup_buses() -> void:
	if AudioServer.get_bus_index("Sfx") >= 0:
		return
	AudioServer.add_bus()
	var sfx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(sfx, "Sfx")
	AudioServer.set_bus_send(sfx, "Master")
	var rev := AudioEffectReverb.new()
	rev.room_size = 0.35
	rev.damping = 0.6
	rev.wet = 0.12
	rev.dry = 1.0
	AudioServer.add_bus_effect(sfx, rev)
	AudioServer.add_bus()
	var mus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(mus, "Music")
	AudioServer.set_bus_send(mus, "Master")
	AudioServer.set_bus_volume_db(mus, -9.0)
	var comp := AudioEffectCompressor.new()
	comp.sidechain = "Sfx"
	comp.threshold = -22.0
	comp.ratio = 3.0
	comp.release_ms = 400.0
	AudioServer.add_bus_effect(mus, comp)
	var lim := AudioEffectHardLimiter.new()
	AudioServer.add_bus_effect(0, lim)


func _apply_mute() -> void:
	AudioServer.set_bus_mute(0, Store.is_muted())


func _stream(name: String) -> AudioStream:
	if _streams.has(name):
		return _streams[name]
	var s: AudioStream = null
	for ext in [".ogg", ".wav"]:
		if ResourceLoader.exists(DIR + name + ext):
			s = load(DIR + name + ext)
			break
	_streams[name] = s
	return s


## Plays a sound. Names with variants (pop_1, pop_2...) pick one at random when called as "pop".
func play(name: String, pitch := 1.0, volume_db := 0.0) -> void:
	var s := _stream(name)
	if s == null:
		var variants: Array = []
		for i in range(1, 6):
			var v := _stream("%s_%d" % [name, i])
			if v:
				variants.append(v)
		if variants.is_empty():
			return
		s = variants.pick_random()
	var p := _players[_next]
	_next = (_next + 1) % POOL
	p.stream = s
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()


func tap() -> void:
	play("tap", randf_range(0.95, 1.05), -6.0)


## The sound of popping something, depending on the world.
func burst(theme: String) -> void:
	play("burst_" + theme, randf_range(0.9, 1.12))


func music(name: String) -> void:
	if name == _music_name:
		return
	_music_name = name
	var s := _stream("music_" + name) if name != "" else null
	if s is AudioStreamOggVorbis:
		s.loop = true
	# Cross-fade from the current track to the new one.
	var old := _music
	_music = _music_b
	_music_b = old
	if _music_tween:
		_music_tween.kill()
	if not s and not old.playing:
		return
	_music_tween = create_tween().set_parallel(true)
	if s:
		_music.stream = s
		_music.volume_db = -40.0
		_music.play()
		_music_tween.tween_property(_music, "volume_db", 0.0, 1.2)
	if old.playing:
		_music_tween.tween_property(old, "volume_db", -40.0, 1.0)
		_music_tween.chain().tween_callback(old.stop)
