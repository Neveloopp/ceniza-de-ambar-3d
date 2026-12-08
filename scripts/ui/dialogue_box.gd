class_name DialogueBox3D
extends Control
## Caja de diálogo con retrato, texto progresivo y elecciones.

signal finished(action: String)

const DATA_PATH := "res://data/dialogues.json"

var _shade: ColorRect
var _click_catcher: Button
var _panel: PanelContainer
var _portrait: TextureRect
var _speaker: Label
var _body: Label
var _hint: Label
var _choices: HBoxContainer
var _next: Button
var _skip: Button
var _data: Dictionary = {}
var _lines: Array = []
var _choices_data: Array = []
var _line_index := 0
var _char_progress := 0.0
var _typing := false
var _open := false
var _current_action := ""
var _type_speed := 46.0
var _blink := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build()
	set_process(false)


func _build() -> void:
	_shade = ColorRect.new()
	_shade.color = Color(0.02, 0.015, 0.03, 0.28)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)

	_click_catcher = Button.new()
	_click_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_click_catcher.flat = true
	_click_catcher.focus_mode = Control.FOCUS_NONE
	_click_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_click_catcher.pressed.connect(_on_pointer)
	add_child(_click_catcher)

	_panel = UIFactory.panel(Color(0.065, 0.052, 0.088, 0.97), UIFactory.BORDER, 14, 18)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 42
	_panel.offset_right = -42
	_panel.offset_top = -294
	_panel.offset_bottom = -22
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 22)
	_panel.add_child(row)

	var portrait_frame := PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(184, 232)
	portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_theme_stylebox_override("panel", UIFactory.style(
		Color(0.045, 0.035, 0.06, 0.9), UIFactory.BORDER, 10, 1, 4))
	row.add_child(portrait_frame)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_child(_portrait)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	row.add_child(column)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	_speaker = UIFactory.title("", 24, UIFactory.AMBER)
	_speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_speaker)
	_skip = UIFactory.button("Omitir  ▶▶", 112, 30, 13)
	_skip.pressed.connect(_on_skip)
	top.add_child(_skip)
	_body = UIFactory.label("", 20, UIFactory.CREAM, "serif", true)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.custom_minimum_size = Vector2(0, 106)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	column.add_child(_body)
	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_theme_constant_override("separation", 10)
	column.add_child(footer)
	_hint = UIFactory.label("", 13, UIFactory.MUTED, "italic")
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_hint)
	_choices = HBoxContainer.new()
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices.add_theme_constant_override("separation", 10)
	footer.add_child(_choices)
	_next = UIFactory.button("Continuar  ▶", 166, 38, 16, true)
	_next.pressed.connect(_advance)
	footer.add_child(_next)


func open_dialogue(dialogue_id: String) -> bool:
	if not _load_data(dialogue_id):
		return false
	_open = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_line_index = 0
	_current_action = ""
	_show_line()
	set_process(true)
	AudioManager.play_sfx("ui_open", -14.0)
	return true


func _load_data(dialogue_id: String) -> bool:
	if _data.is_empty():
		if not FileAccess.file_exists(DATA_PATH):
			return false
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		if typeof(parsed) != TYPE_DICTIONARY:
			return false
		_data = parsed as Dictionary
	if not _data.has(dialogue_id):
		return false
	var dialogue: Variant = _data[dialogue_id]
	if typeof(dialogue) != TYPE_DICTIONARY:
		return false
	var entry := dialogue as Dictionary
	_lines = (entry.get("lines", []) as Array).duplicate()
	_choices_data = (entry.get("choices", []) as Array).duplicate(true)
	_speaker.text = str(entry.get("speaker", "Voz"))
	var portrait_id := str(entry.get("portrait", ""))
	_portrait.visible = false
	if portrait_id != "":
		var path := "res://assets/portraits/%s.png" % portrait_id
		if ResourceLoader.exists(path):
			_portrait.texture = load(path)
			_portrait.visible = true
	return not _lines.is_empty()


func _show_line() -> void:
	if _line_index >= _lines.size():
		_finish("close")
		return
	_body.text = str(_lines[_line_index])
	_body.visible_characters = 0
	_char_progress = 0.0
	_typing = true
	_choices.visible = false
	_next.visible = false
	_hint.text = "toca para continuar" if _line_index < _lines.size() - 1 else "última línea"
	for child in _choices.get_children():
		child.queue_free()
	AudioManager.play_sfx("page", -22.0)


func _process(delta: float) -> void:
	if not _open or not _typing:
		return
	_char_progress += delta * _type_speed
	var character_count := _body.text.length()
	_body.visible_characters = mini(character_count, int(_char_progress))
	if _body.visible_characters >= character_count:
		_typing = false
		_show_choices()


func _show_choices() -> void:
	_hint.text = "elige" if not _choices_data.is_empty() and _line_index >= _lines.size() - 1 else "toca para continuar"
	if _line_index < _lines.size() - 1:
		_next.visible = false
		return
	if _choices_data.is_empty():
		_next.text = "Cerrar"
		_next.visible = true
		return
	_choices.visible = true
	_next.visible = false
	for choice_value in _choices_data:
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice := choice_value as Dictionary
		var button := UIFactory.button(str(choice.get("text", "Continuar")), 0, 38, 15, true)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var action := str(choice.get("action", "close"))
		button.pressed.connect(func() -> void: _finish(action))
		_choices.add_child(button)


func _advance() -> void:
	if not _open:
		return
	if _typing:
		_body.visible_characters = -1
		_typing = false
		_show_choices()
		return
	if _line_index < _lines.size() - 1:
		_line_index += 1
		_show_line()
	elif _choices_data.is_empty():
		_finish("close")
	else:
		_hint.text = "elige una respuesta"


func _on_skip() -> void:
	if not _open:
		return
	if _choices_data.is_empty():
		_finish("close")
	else:
		_line_index = _lines.size() - 1
		_typing = false
		_show_line()
		_body.visible_characters = -1
		_typing = false
		_show_choices()


func _finish(action: String) -> void:
	if not _open:
		return
	_open = false
	_current_action = action
	visible = false
	set_process(false)
	AudioManager.play_sfx("ui_click", -16.0)
	finished.emit(action)


func close() -> void:
	if _open:
		_finish("close")


func is_open() -> bool:
	return _open


func _on_pointer() -> void:
	if not _open:
		return
	if not _typing and _line_index >= _lines.size() - 1 and not _choices_data.is_empty():
		return
	_advance()


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if not _typing and _line_index >= _lines.size() - 1 and not _choices_data.is_empty():
			return
		_advance()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_skip()
