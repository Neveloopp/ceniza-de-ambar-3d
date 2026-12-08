class_name TitleScreen3D
extends Control
## Pantalla de título construida sobre la ilustración original de Robledal.

signal new_game_requested
signal continue_requested

var _continue_button: Button
var _art: TextureRect
var _settings_panel: PanelContainer
var _credits_panel: PanelContainer
var _fade: ColorRect
var _main_buttons: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()
	_refresh_continue()
	AudioManager.play_music("title", 0.8)


func _build() -> void:
	_art = TextureRect.new()
	_art.texture = load("res://assets/illustrations/title.png")
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	var zoom := create_tween().set_loops()
	_art.pivot_offset = Vector2(1280, 720) * 0.5
	zoom.tween_property(_art, "scale", Vector2(1.04, 1.04), 16.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	zoom.tween_property(_art, "scale", Vector2.ONE, 16.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var right_shade := TextureRect.new()
	right_shade.texture = _side_gradient(true)
	right_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	right_shade.stretch_mode = TextureRect.STRETCH_SCALE
	right_shade.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	right_shade.offset_left = -760
	right_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(right_shade)
	var bottom_shade := TextureRect.new()
	bottom_shade.texture = _bottom_gradient()
	bottom_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bottom_shade.stretch_mode = TextureRect.STRETCH_SCALE
	bottom_shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_shade.offset_top = -300
	bottom_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom_shade)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	margin.offset_left = -640
	margin.offset_right = -60
	margin.offset_top = 40
	margin.offset_bottom = -30
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)

	var prototype := UIFactory.label("PROTOTIPO 3D  ·  DEMO VERTICAL", 13, UIFactory.CRYSTAL, "bold")
	prototype.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(prototype)
	var title_one := UIFactory.title("CENIZA", 76, UIFactory.AMBER)
	title_one.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(title_one)
	var title_two := UIFactory.title("DE ÁMBAR", 76, UIFactory.AMBER)
	title_two.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_two.add_theme_constant_override("line_spacing", -10)
	column.add_child(title_two)
	var subtitle := UIFactory.label("El último faro de Robledal", 24, UIFactory.CREAM, "serif")
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(subtitle)
	var tagline := UIFactory.label("Una historia de memoria y ceniza, ahora en 3D.", 15, UIFactory.MUTED, "italic", true)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(tagline)
	column.add_child(UIFactory.spacer(18))

	_main_buttons = VBoxContainer.new()
	_main_buttons.add_theme_constant_override("separation", 9)
	_main_buttons.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(_main_buttons)
	var new_button := UIFactory.button("Comenzar de nuevo", 320, 48, 18, true)
	new_button.pressed.connect(func() -> void: new_game_requested.emit())
	_main_buttons.add_child(new_button)
	_continue_button = UIFactory.button("Continuar", 320, 48, 18)
	_continue_button.pressed.connect(func() -> void: continue_requested.emit())
	_main_buttons.add_child(_continue_button)
	var settings_button := UIFactory.button("Ajustes", 320, 42, 16)
	settings_button.pressed.connect(_show_settings)
	_main_buttons.add_child(settings_button)
	var credits_button := UIFactory.button("Créditos y licencias", 320, 42, 16)
	credits_button.pressed.connect(_show_credits)
	_main_buttons.add_child(credits_button)

	var footer := UIFactory.label("Kenney · CC0   ·   Godot 4.7.2   ·   v0.1.0", 12, Color(0.72, 0.66, 0.58, 0.85))
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	footer.offset_left = 26
	footer.offset_top = -32
	footer.offset_right = 600
	footer.offset_bottom = -10
	add_child(footer)

	_build_settings()
	_build_credits()

	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.015, 0.03, 1.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	var fade_tween := create_tween()
	fade_tween.tween_property(_fade, "color:a", 0.0, 0.9)


func _side_gradient(from_right: bool) -> Texture2D:
	var gradient := Gradient.new()
	if from_right:
		gradient.set_color(0, Color(0.02, 0.015, 0.035, 0.0))
		gradient.set_color(1, Color(0.02, 0.015, 0.035, 0.88))
	else:
		gradient.set_color(0, Color(0.02, 0.015, 0.035, 0.0))
		gradient.set_color(1, Color(0.02, 0.015, 0.035, 0.88))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 128
	texture.height = 8
	texture.fill_from = Vector2(0, 0)
	texture.fill_to = Vector2(1, 0)
	return texture


func _bottom_gradient() -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.02, 0.015, 0.035, 0.0))
	gradient.set_color(1, Color(0.02, 0.015, 0.035, 0.62))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 8
	texture.height = 128
	texture.fill_from = Vector2(0, 0)
	texture.fill_to = Vector2(0, 1)
	return texture


func _build_settings() -> void:
	_settings_panel = _overlay_panel(Vector2(600, 560))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_settings_panel.add_child(column)
	var title := UIFactory.title("AJUSTES", 30, UIFactory.AMBER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_slider_row(column, "Volumen general", Settings.master,
		func(value: float) -> void: Settings.set_master(value))
	_slider_row(column, "Música", Settings.music,
		func(value: float) -> void: Settings.set_music(value))
	_slider_row(column, "Efectos", Settings.sfx,
		func(value: float) -> void: Settings.set_sfx(value))
	_slider_row(column, "Voz", Settings.voice,
		func(value: float) -> void: Settings.set_voice(value))
	var touch_toggle := CheckButton.new()
	touch_toggle.text = "Controles táctiles"
	touch_toggle.button_pressed = Settings.touch_controls
	touch_toggle.add_theme_font_override("font", UIFactory.font("sans"))
	touch_toggle.add_theme_font_size_override("font_size", 17)
	touch_toggle.toggled.connect(func(enabled: bool) -> void: Settings.set_touch_controls(enabled))
	column.add_child(touch_toggle)
	column.add_child(UIFactory.spacer(14))
	var close := UIFactory.button("Volver", 0, 44, 17, true)
	close.pressed.connect(func() -> void: _settings_panel.visible = false)
	column.add_child(close)
	_settings_panel.visible = false


func _slider_row(parent: VBoxContainer, text: String, value: float, callback: Callable) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	parent.add_child(row)
	row.add_child(UIFactory.label(text, 15, UIFactory.CREAM))
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(480, 26)
	slider.value_changed.connect(callback)
	row.add_child(slider)


func _build_credits() -> void:
	_credits_panel = _overlay_panel(Vector2(780, 600))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_credits_panel.add_child(column)
	var title := UIFactory.title("CRÉDITOS", 30, UIFactory.AMBER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.custom_minimum_size = Vector2(720, 0)
	text.add_theme_font_override("normal_font", UIFactory.font("sans"))
	text.add_theme_font_size_override("normal_font_size", 15)
	text.add_theme_color_override("default_color", UIFactory.CREAM)
	text.text = """[color=#f0c47c][b]Ceniza de Ámbar 3D · prototipo 0.1.0[/b][/color]

Una demo vertical independiente de la aventura 2D. Todo el texto, los retratos, la música, los efectos y la voz en off proceden de [i]Ceniza de Ámbar 1.1.0[/i], creados para el proyecto.

[color=#f0c47c][b]Modelos 3D[/b][/color]
Packs de Kenney (kenney.nl), licencia CC0:
· Mini Characters 2.0
· Mini Dungeon 2.0
· Nature Kit 2.1
· Fantasy Town Kit 2.0
Los textos completos de licencia están en assets/licenses/.

[color=#f0c47c][b]Motor[/b][/color]
Godot Engine 4.7.2 · MIT.

[color=#f0c47c][b]Tipografías[/b][/color]
Cinzel y Alegreya / Alegreya Sans · SIL Open Font License 1.1. Textos en assets/fonts/.

[color=#f0c47c][b]Aviso[/b][/color]
Prototipo sin verificar en dispositivo Android físico. No se ha validado audio, táctil, rendimiento ni render real. La versión 2D publicada no forma parte de esta demo."""
	scroll.add_child(text)
	var close := UIFactory.button("Volver", 0, 44, 17, true)
	close.pressed.connect(func() -> void: _credits_panel.visible = false)
	column.add_child(close)
	_credits_panel.visible = false


func _overlay_panel(size: Vector2) -> PanelContainer:
	var panel := UIFactory.panel(Color(0.06, 0.048, 0.078, 0.98), UIFactory.BORDER, 16, 22)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -size.x * 0.5
	panel.offset_right = size.x * 0.5
	panel.offset_top = -size.y * 0.5
	panel.offset_bottom = size.y * 0.5
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	return panel


func _show_settings() -> void:
	_settings_panel.visible = true
	_credits_panel.visible = false


func _show_credits() -> void:
	_credits_panel.visible = true
	_settings_panel.visible = false


func refresh_continue() -> void:
	_refresh_continue()


func _refresh_continue() -> void:
	var info := SaveSystem.save_info()
	_continue_button.disabled = not bool(info.get("exists", false)) or bool(info.get("corrupt", false))
	if bool(info.get("victory", false)):
		_continue_button.text = "Continuar · epílogo"
	elif bool(info.get("exists", false)):
		_continue_button.text = "Continuar"
	else:
		_continue_button.text = "Continuar (sin partida)"
