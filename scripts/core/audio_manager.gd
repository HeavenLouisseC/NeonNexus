extends Node

## Centralized audio and user settings manager with pooled SFX playback.

const SETTINGS_PATH: String = "user://settings.cfg"

var master_volume: float = 0.85
var sfx_volume: float = 0.80
var day_night_enabled: bool = true
var autosave_enabled: bool = true
var camera_sensitivity: float = 1.0

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0

signal settings_changed


func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		add_child(p)
		_players.append(p)
	_load_sfx_library()
	load_settings()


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


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("gameplay", "day_night_enabled", day_night_enabled)
	cfg.set_value("gameplay", "autosave_enabled", autosave_enabled)
	cfg.set_value("gameplay", "camera_sensitivity", camera_sensitivity)
	cfg.save(SETTINGS_PATH)
	settings_changed.emit()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	master_volume = float(cfg.get_value("audio", "master_volume", 0.85))
	sfx_volume = float(cfg.get_value("audio", "sfx_volume", 0.80))
	day_night_enabled = bool(cfg.get_value("gameplay", "day_night_enabled", true))
	autosave_enabled = bool(cfg.get_value("gameplay", "autosave_enabled", true))
	camera_sensitivity = float(cfg.get_value("gameplay", "camera_sensitivity", 1.0))
	settings_changed.emit()
