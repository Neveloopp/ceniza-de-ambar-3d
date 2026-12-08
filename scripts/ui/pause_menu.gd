class_name PauseMenu3D
extends Control
## Pausa, guardado y ajustes en juego. Todo el árbol se detiene, pero este menú
## sigue procesando para poder reanudar o cambiar opciones.

signal resumed
signal return_to_title
signal saved

var _shade: ColorRect
var _main_panel: PanelContainer
var _settings_panel: PanelContainer
var _open := false
var _master: HSlider
var _music: HSlider
var _sfx: HSlider
var _voice: HSlider
var _sensitivity: HSlider
var _touch_toggle: CheckButton
var _shake_toggle: CheckButton
var _toast: Label
var _toast_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()


func _build() -> void:
	_shade = ColorRect.new()
	_shade.color = Color(0.01, 0.008, 0.02, 0.72)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)

	_main_panel = UIFactory.panel(Color(0.07, 0.056, 0.09, 0.98), UIFactory.BORDER, 16, 24)
	_main_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_main_panel.offset_left = -260
	_main_panel.offset_right = 260
	_main_panel.offset_top = -278
	_main_panel.offset_bottom = 278
	add_child(_main_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_main_panel.add_child(column)
	var title := UIFactory.title("PAUSA", 34, UIFactory.AMBER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var subtitle := UIFactory.label("La ceniza espera.", 15, UIFactory.MUTED, "italic")
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(subtitle)
	column.add_child(UIFactory.spacer(12))
	column.add_child(_menu_button("Continuar", _close))
	column.add_child(_menu_button("Guardar progreso", _save_now))
	column.add_child(_menu_button("Ajustes", _show_settings))
	column.add_child(_menu_button("Volver al título", _back_to_title))
	column.add_child(UIFactory.spacer(8))
	var stats := UIFactory.label("", 13, UIFactory.MUTED)
	stats.name = "Stats"
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(stats)
	var version := UIFactory.label("Ceniza de Ámbar 3D · prototipo 0.1.0", 12, UIFactory.MUTED, "italic")
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(version)

	_settings_panel = UIFactory.panel(Color(0.07, 0.056, 0.09, 0.98), UIFactory.BORDER, 16, 24)
	_settings_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_settings_panel.offset_left = -320
	_settings_panel.offset_right = 320
	_settings_panel.offset_top = -318
	_settings_panel.offset_bottom = 318
	_settings_panel.visible = false
	add_child(_settings_panel)
	var settings_column := VBoxContainer.new()
	settings_column.add_theme_constant_override("separation", 8)
	_settings_panel.add_child(settings_column)
	var settings_title := UIFactory.title("AJUSTES", 30, UIFactory.AMBER)
	settings_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_column.add_child(settings_title)
	_master = _slider_row(settings_column, "Volumen general", Settings.master,
		func(value: float) -> void: Settings.set_master(value))
	_music = _slider_row(settings_column, "Música", Settings.music,
		func(value: float) -> void: Settings.set_music(value))
	_sfx = _slider_row(settings_column, "Efectos", Settings.sfx,
		func(value: float) -> void: Settings.set_sfx(value))
	_voice = _slider_row(settings_column, "Voz", Settings.voice,
		func(value: float) -> void: Settings.set_voice(value))
	_sensitivity = _slider_row(settings_column, "Sensibilidad de cámara", Settings.camera_sensitivity / 2.0,
		func(value: float) -> void: Settings.set_camera_sensitivity(value * 2.0))
	_touch_toggle = CheckButton.new()
	_touch_toggle.text = "Controles táctiles"
	_touch_toggle.button_pressed = Settings.touch_controls
	_touch_toggle.add_theme_font_override("font", UIFactory.font("sans"))
	_touch_toggle.add_theme_font_size_override("font_size", 16)
	_touch_toggle.toggled.connect(func(enabled: bool) -> void: Settings.set_touch_controls(enabled))
	settings_column.add_child(_touch_toggle)
	_shake_toggle = CheckButton.new()
	_shake_toggle.text = "Sacudida de cámara"
	_shake_toggle.button_pressed = Settings.screen_shake
	_shake_toggle.add_theme_font_override("font", UIFactory.font("sans"))
	_shake_toggle.add_theme_font_size_override("font_size", 16)
	_shake_toggle.toggled.connect(func(enabled: bool) -> void: Settings.set_screen_shake(enabled))
	settings_column.add_child(_shake_toggle)
	settings_column.add_child(UIFactory.spacer(10))
	settings_column.add_child(_menu_button("Volver", _hide_settings))
	_toast = UIFactory.label("", 14, UIFactory.AMBER, "bold", true)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0.0
	settings_column.add_child(_toast)


func _menu_button(text: String, callback: Callable) -> Button:
	var button := UIFactory.button(text, 0, 44, 17)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	return button


func _slider_row(parent: VBoxContainer, text: String, value: float, callback: Callable) -> HSlider:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	parent.add_child(row)
	var label := UIFactory.label(text, 14, UIFactory.CREAM)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = clampf(value, 0.0, 1.0)
	slider.custom_minimum_size = Vector2(460, 24)
	slider.value_changed.connect(callback)
	row.add_child(slider)
	return slider


func open_menu() -> void:
	if _open:
		return
	_open = true
	visible = true
	_settings_panel.visible = false
	_main_panel.visible = true
	_refresh_stats()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.play_sfx("ui_open", -8.0)


func close_menu() -> void:
	if not _open:
		return
	_open = false
	visible = false
	get_tree().paused = false
	_set_capture_for_game()
	AudioManager.play_sfx("ui_click", -12.0)
	resumed.emit()


func _close() -> void:
	close_menu()


func _save_now() -> void:
	if SaveSystem.save_game():
		_show_toast("Progreso guardado.")
		saved.emit()


func _show_settings() -> void:
	_main_panel.visible = false
	_settings_panel.visible = true
	_master.value = Settings.master
	_music.value = Settings.music
	_sfx.value = Settings.sfx
	_voice.value = Settings.voice
	_sensitivity.value = Settings.camera_sensitivity / 2.0
	_touch_toggle.button_pressed = Settings.touch_controls
	_shake_toggle.button_pressed = Settings.screen_shake


func _hide_settings() -> void:
	_settings_panel.visible = false
	_main_panel.visible = true
	_refresh_stats()


func _back_to_title() -> void:
	SaveSystem.save_game(true)
	_open = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	return_to_title.emit()


func _refresh_stats() -> void:
	var stats := _main_panel.find_child("Stats", true, false) as Label
	if stats:
		stats.text = "Objetivo: %s\nMuertes: %d  ·  Ecos derrotados: %d" % [
			GameState.objective_text(), GameState.deaths, GameState.kills]


func _show_toast(text: String) -> void:
	_toast.text = text
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast.modulate.a = 0.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.2)
	_toast_tween.tween_interval(2.0)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.4)


func _set_capture_for_game() -> void:
	if Settings.touch_controls:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func is_open() -> bool:
	return _open
