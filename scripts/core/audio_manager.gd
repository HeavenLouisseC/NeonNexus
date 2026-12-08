extends Node

## Centralized multi-channel audio and user settings manager.
## Supports independent Master, Music, SFX, and City Ambient volume controls,
## pooled SFX playback, and persistent gameplay/environmental density settings.

const SETTINGS_PATH: String = "user://settings.cfg"

# --- Audio Volumes (0.0..1.0) ---
var master_volume: float = 0.85
var music_volume: float = 0.42
var sfx_volume: float = 0.80
var ambient_volume: float = 0.38

# --- Gameplay & Visual Preferences ---
var day_night_enabled: bool = true
var autosave_enabled: bool = true
var camera_sensitivity: float = 1.0
var env_density: int = 1 # 0=Low, 1=Medium, 2=High
var vfx_enabled: bool = true

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _music_player: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer
var _city_activity_scale: float = 0.65

signal settings_changed


func _ready() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		add_child(p)
		_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	add_child(_music_player)

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "AmbientPlayer"
	add_child(_ambient_player)

	_load_sfx_library()
	_init_procedural_audio()
	load_settings()
	_update_loop_volumes()
	if PlatformManager != null:
		PlatformManager.app_lifecycle_paused.connect(_on_lifecycle_paused)
		PlatformManager.app_lifecycle_resumed.connect(_on_lifecycle_resumed)


func _on_lifecycle_paused() -> void:
	if _music_player != null:
		_music_player.stream_paused = true
	if _ambient_player != null:
		_ambient_player.stream_paused = true


func _on_lifecycle_resumed() -> void:
	if _music_player != null:
		_music_player.stream_paused = false
	if _ambient_player != null:
		_ambient_player.stream_paused = false
	_update_loop_volumes()


func _load_sfx_library() -> void:
	var files: Dictionary = {
		"click": "res://assets/audio/ui_click.wav",
		"build": "res://assets/audio/build_construct.wav",
		"upgrade": "res://assets/audio/upgrade_chime.wav",
		"cash": "res://assets/audio/cash_coin.wav",
		"error": "res://assets/audio/error_buzz.wav",
		"notify": "res://assets/audio/notification_pop.wav",
		"research": "res://assets/audio/research_unlock.wav",
		"achievement": "res://assets/audio/achievement_fanfare.wav",
	}
	for key in files:
		if ResourceLoader.exists(files[key]):
			_streams[key] = load(files[key])


func _init_procedural_audio() -> void:
	# Synthesize rich extra feedback SFX + looping soundtrack & city ambience cleanly in memory
	_streams["land_buy"] = ProceduralAudio.build_chord_sfx([523.25, 659.25], 0.32, 0.55, 0.055)
	_streams["hire"] = ProceduralAudio.build_chord_sfx([440.0, 587.33], 0.24, 0.48, 0.045)
	_streams["district"] = ProceduralAudio.build_chord_sfx([392.0, 493.88, 587.33, 783.99], 0.72, 0.62, 0.065)
	_streams["menu_transition"] = ProceduralAudio.build_chord_sfx([329.63, 493.88], 0.26, 0.42, 0.04)

	# Avoid audio synthesis stalls when running headless CLI checks with dummy driver
	if DisplayServer.get_name() == "headless":
		return
	var is_mob: bool = (PlatformManager != null and PlatformManager.is_mobile()) or OS.has_feature("android") or OS.has_feature("ios")
	if is_mob:
		# Defer lightweight mobile loop synthesis so Android cold start reaches the main menu rapidly
		call_deferred("_init_mobile_loops")
	else:
		_music_player.stream = ProceduralAudio.build_synthwave_music_loop(false)
		_ambient_player.stream = ProceduralAudio.build_city_ambient_loop(false)
		_music_player.play()
		_ambient_player.play()


func _init_mobile_loops() -> void:
	if _music_player == null or _ambient_player == null:
		return
	_music_player.stream = ProceduralAudio.build_synthwave_music_loop(true)
	_ambient_player.stream = ProceduralAudio.build_city_ambient_loop(true)
	_update_loop_volumes()
	if PlatformManager == null or not PlatformManager.is_app_paused():
		_music_player.play()
		_ambient_player.play()


func set_city_activity_level(level_0_to_1: float) -> void:
	_city_activity_scale = clampf(0.55 + level_0_to_1 * 0.45, 0.55, 1.0)
	_update_loop_volumes()


func _update_loop_volumes() -> void:
	if _music_player != null:
		var mv: float = clampf(master_volume * music_volume, 0.0, 1.0)
		if mv <= 0.001:
			_music_player.volume_db = -80.0
		else:
			_music_player.volume_db = linear_to_db(mv * 0.55)
			if _music_player.stream != null and not _music_player.playing:
				_music_player.play()

	if _ambient_player != null:
		var av: float = clampf(master_volume * ambient_volume * _city_activity_scale, 0.0, 1.0)
		if av <= 0.001:
			_ambient_player.volume_db = -80.0
		else:
			_ambient_player.volume_db = linear_to_db(av * 0.65)
			if _ambient_player.stream != null and not _ambient_player.playing:
				_ambient_player.play()


func play(sfx_name: String, pitch_variance: float = 0.04) -> void:
	if not _streams.has(sfx_name):
		return
	var effective_vol: float = clampf(master_volume * sfx_volume, 0.0, 1.0)
	if effective_vol <= 0.001:
		return
	var player: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = _streams[sfx_name]
	player.volume_db = linear_to_db(effective_vol)
	player.pitch_scale = randf_range(1.0 - pitch_variance, 1.0 + pitch_variance)
	player.play()


func get_density_label() -> String:
	match env_density:
		0:
			return "Low"
		2:
			return "High"
		_:
			return "Medium"


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "ambient_volume", ambient_volume)
	cfg.set_value("gameplay", "day_night_enabled", day_night_enabled)
	cfg.set_value("gameplay", "autosave_enabled", autosave_enabled)
	cfg.set_value("gameplay", "camera_sensitivity", camera_sensitivity)
	cfg.set_value("graphics", "env_density", env_density)
	cfg.set_value("graphics", "vfx_enabled", vfx_enabled)
	cfg.save(SETTINGS_PATH)
	_update_loop_volumes()
	settings_changed.emit()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		_update_loop_volumes()
		return
	master_volume = float(cfg.get_value("audio", "master_volume", 0.85))
	music_volume = float(cfg.get_value("audio", "music_volume", 0.42))
	sfx_volume = float(cfg.get_value("audio", "sfx_volume", 0.80))
	ambient_volume = float(cfg.get_value("audio", "ambient_volume", 0.38))
	day_night_enabled = bool(cfg.get_value("gameplay", "day_night_enabled", true))
	autosave_enabled = bool(cfg.get_value("gameplay", "autosave_enabled", true))
	camera_sensitivity = float(cfg.get_value("gameplay", "camera_sensitivity", 1.0))
	env_density = clampi(int(cfg.get_value("graphics", "env_density", 1)), 0, 2)
	vfx_enabled = bool(cfg.get_value("graphics", "vfx_enabled", true))
	_update_loop_volumes()
	settings_changed.emit()
