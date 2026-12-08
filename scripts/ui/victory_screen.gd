class_name VictoryScreen3D
extends Control
## Cierre de la demo: epílogo, estadísticas y retorno al título.

signal return_to_title
signal new_game_requested

var _time_value: Label
var _kills_value: Label
var _deaths_value: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()
	refresh_stats()


func show_screen() -> void:
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	refresh_stats()
	AudioManager.play_music("ending", 1.0)


func refresh_stats() -> void:
	if _time_value == null:
		return
	_time_value.text = _format_time(GameState.play_time)
	_kills_value.text = str(GameState.kills)
	_deaths_value.text = str(GameState.deaths)


func _build() -> void:
	var art := TextureRect.new()
	art.texture = load("res://assets/illustrations/ending_canto.png")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.018, 0.04, 0.68)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var panel := UIFactory.panel(Color(0.06, 0.048, 0.078, 0.95), UIFactory.BORDER, 18, 30)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -378
	panel.offset_right = 378
	panel.offset_top = -286
	panel.offset_bottom = 286
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)

	var small := UIFactory.label("DEMO COMPLETADA", 13, UIFactory.CRYSTAL, "bold")
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(small)
	var title := UIFactory.title("EL CANTO QUE QUEDA", 38, UIFactory.AMBER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var subtitle := UIFactory.label("La Raíz sueña. Robledal recuerda.", 19, UIFactory.CREAM, "serif")
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(subtitle)
	column.add_child(UIFactory.spacer(8))
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.custom_minimum_size = Vector2(0, 104)
	body.add_theme_font_override("normal_font", UIFactory.font("serif"))
	body.add_theme_font_size_override("normal_font_size", 18)
	body.add_theme_color_override("default_color", UIFactory.CREAM)
	body.add_theme_constant_override("line_separation", 5)
	body.text = "Has escuchado a la Raíz en lugar de borrarla. La brasa del santuario sigue ardiendo y, por primera vez en mucho tiempo, el valle no ha perdido un nombre.\n\n[i]Esta demo vertical termina aquí. La aventura completa sigue en Ceniza de Ámbar.[/i]"
	column.add_child(body)
	column.add_child(UIFactory.spacer(6))

	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 36)
	column.add_child(stats)
	_time_value = _stat(stats, "TIEMPO", "")
	_kills_value = _stat(stats, "ECOS", "")
	_deaths_value = _stat(stats, "CAÍDAS", "")
	column.add_child(UIFactory.spacer(8))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)
	var replay := UIFactory.button("Nueva partida", 240, 46, 17, true)
	replay.pressed.connect(func() -> void: new_game_requested.emit())
	buttons.add_child(replay)
	var title_button := UIFactory.button("Volver al título", 240, 46, 17)
	title_button.pressed.connect(func() -> void: return_to_title.emit())
	buttons.add_child(title_button)


func _stat(parent: HBoxContainer, label_text: String, value_text: String) -> Label:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	var label := UIFactory.label(label_text, 11, UIFactory.MUTED, "bold")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	var value := UIFactory.label(value_text, 24, UIFactory.AMBER, "cinzel")
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(value)
	parent.add_child(box)
	return value


func _format_time(seconds: float) -> String:
	var total := maxi(0, int(seconds))
	return "%02d:%02d" % [int(total / 60), total % 60]
