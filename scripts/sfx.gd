extends Node
## Autoload: Sfx. All sounds are generated in code, no audio files needed.

const RATE := 22050

var _players := {}
const MUSIC_PATH := "res://audio/Endless_Cyber_Runner.mp3"

const SETTINGS_PATH := "user://settings.cfg"

var music_volume := 0.7    # 0.0 - 1.0, changed in the settings screen
var sfx_volume := 0.7
var _drone: AudioStreamPlayer
var _music: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	_load_settings()
	_players["pickup"] = _make_player(_tone(500, 1000, 0.12), -10.0)
	_players["flag"] = _make_player(_tone(330, 660, 0.25), -10.0)
	_players["talk"] = _make_player(_tone(220, 260, 0.08), -12.0)
	_players["loop"] = _make_player(_tone(800, 60, 0.9), -8.0)
	_players["crackle"] = _make_player(_noise(0.18), -12.0)
	_players["door"] = _make_player(_tone(110, 35, 0.4), -2.0)

	_drone = _make_player(_drone_stream(), -30.0)

	# Background music, looping the whole game
	if ResourceLoader.exists(MUSIC_PATH):
		var stream := load(MUSIC_PATH) as AudioStreamMP3
		if stream:
			stream.loop = true
			_music = _make_player(stream, -12.0, "Music")
			_music.play()

	_apply_volumes()

	Chaos.glitch.connect(func(): play("crackle"))   # Chaos must be above Sfx in the autoload list
	GameState.item_picked.connect(func(_item): play("pickup"))
	GameState.dialogue_requested.connect(func(_s, _l, _f): play("talk"))
	GameState.cycle_ended.connect(func(_c): play("loop"))
	GameState.flag_changed.connect(_on_flag)


func play(sound: String) -> void:
	_players[sound].play()


func _on_flag(flag_name: String) -> void:
	play("door" if flag_name == "security_locked" else "flag")


# The background hum gets higher and louder as chaos grows
func _process(_delta: float) -> void:
	if _music:   # the music speeds up as the Core gets cranked
		_music.pitch_scale = 1.0 + (0.12 * GameState.chaos() if GameState.running else 0.0)
	if not GameState.running:
		_drone.stop()
		return
	if not _drone.playing:
		_drone.play()
	_drone.pitch_scale = 1.0 + 0.5 * GameState.chaos()
	_drone.volume_db = lerpf(-32.0, -22.0, GameState.chaos())


## Two buses, so music and effects have their own volume
func _setup_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")

func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()
	_save_settings()

func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()
	_save_settings()

func _apply_volumes() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), _to_db(music_volume))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), _to_db(sfx_volume))

func _to_db(v: float) -> float:
	return -80.0 if v <= 0.001 else linear_to_db(v)

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.save(SETTINGS_PATH)

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		music_volume = cfg.get_value("audio", "music", music_volume)
		sfx_volume = cfg.get_value("audio", "sfx", sfx_volume)


func _make_player(stream: AudioStream, volume: float, bus := "SFX") -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume
	p.bus = bus
	add_child(p)
	return p


## A square-ish tone sliding from one pitch to another, fading out
func _tone(from_hz: float, to_hz: float, seconds: float) -> AudioStreamWAV:
	var count := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase += TAU * lerpf(from_hz, to_hz, t) / RATE
		var v := clampf(sin(phase) * 3.0, -1.0, 1.0) * (1.0 - t) * 0.5
		data.encode_s16(i * 2, int(v * 32767))
	return _wav(data)


## Short burst of static (the crackle)
func _noise(seconds: float) -> AudioStreamWAV:
	var count := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / count
		var gate := 1.0 if fmod(t * 9.0, 1.0) < 0.5 else 0.2
		var v := (randf() * 2.0 - 1.0) * (1.0 - t) * 0.6 * gate
		data.encode_s16(i * 2, int(v * 32767))
	return _wav(data)


func _drone_stream() -> AudioStreamWAV:
	var count := RATE * 2
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / RATE
		var v := (sin(TAU * 55.0 * t) + sin(TAU * 58.0 * t)) * 0.3
		data.encode_s16(i * 2, int(v * 32767))
	var wav := _wav(data)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	return wav


func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
