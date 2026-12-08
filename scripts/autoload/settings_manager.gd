extends Node
## Ajustes persistentes y control de los buses de audio.

const DEFAULT_PATH := "user://ceniza_ambar_3d_settings.cfg"

var settings_path := DEFAULT_PATH

var master := 0.9
var music := 0.7
var sfx := 0.85
var voice := 0.95
var touch_controls := false
var camera_sensitivity := 1.0
var screen_shake := true
var vibration := true
var fullscreen := false

var _loaded := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	touch_controls = OS.has_feature("android") or DisplayServer.is_touchscreen_available()
	load_settings()
	apply()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) != OK:
		_loaded = true
		apply()
		return
	master = clampf(float(cfg.get_value("audio", "master", master)), 0.0, 1.0)
	music = clampf(float(cfg.get_value("audio", "music", music)), 0.0, 1.0)
	sfx = clampf(float(cfg.get_value("audio", "sfx", sfx)), 0.0, 1.0)
	voice = clampf(float(cfg.get_value("audio", "voice", voice)), 0.0, 1.0)
	touch_controls = bool(cfg.get_value("game", "touch_controls", touch_controls))
	camera_sensitivity = clampf(float(cfg.get_value("game", "camera_sensitivity", 1.0)), 0.35, 2.0)
	screen_shake = bool(cfg.get_value("game", "screen_shake", true))
	vibration = bool(cfg.get_value("game", "vibration", true))
	fullscreen = bool(cfg.get_value("video", "fullscreen", false))
	_loaded = true


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master)
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "sfx", sfx)
	cfg.set_value("audio", "voice", voice)
	cfg.set_value("game", "touch_controls", touch_controls)
	cfg.set_value("game", "camera_sensitivity", camera_sensitivity)
	cfg.set_value("game", "screen_shake", screen_shake)
	cfg.set_value("game", "vibration", vibration)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.save(settings_path)


func apply() -> void:
	_set_bus("Master", master)
	_set_bus("Música", music)
	_set_bus("Efectos", sfx)
	_set_bus("Voz", voice)
	if not OS.has_feature("android") and not OS.has_feature("web"):
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
	EventBus.settings_changed.emit()


func _set_bus(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.001)))


func set_master(value: float, save_now: bool = true) -> void:
	master = clampf(value, 0.0, 1.0)
	_set_bus("Master", master)
	if save_now:
		save_settings()


func set_music(value: float, save_now: bool = true) -> void:
	music = clampf(value, 0.0, 1.0)
	_set_bus("Música", music)
	if save_now:
		save_settings()


func set_sfx(value: float, save_now: bool = true) -> void:
	sfx = clampf(value, 0.0, 1.0)
	_set_bus("Efectos", sfx)
	if save_now:
		save_settings()


func set_voice(value: float, save_now: bool = true) -> void:
	voice = clampf(value, 0.0, 1.0)
	_set_bus("Voz", voice)
	if save_now:
		save_settings()


func set_touch_controls(enabled: bool) -> void:
	touch_controls = enabled
	save_settings()
	EventBus.touch_controls_changed.emit(touch_controls)


func set_screen_shake(enabled: bool) -> void:
	screen_shake = enabled
	save_settings()


func set_camera_sensitivity(value: float) -> void:
	camera_sensitivity = clampf(value, 0.35, 2.0)
	save_settings()


func toggle_fullscreen() -> void:
	if OS.has_feature("android") or OS.has_feature("web"):
		return
	fullscreen = not fullscreen
	save_settings()
	apply()


func vibrate(ms: int = 35) -> void:
	if vibration and OS.has_feature("android"):
		Input.vibrate_handheld(ms)


func is_loaded() -> bool:
	return _loaded
