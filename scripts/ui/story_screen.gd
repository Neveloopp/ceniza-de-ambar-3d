class_name StoryScreen3D
extends Control
## Lector de escenas narradas: arte, retrato, voz y avance manual/automático.

signal finished

var pages: Array = []
var page_index := 0
var _title := ""
var _subtitle := ""
var _art: TextureRect
var _panel: PanelContainer
var _body: RichTextLabel
var _speaker: Label
var _counter: Label
var _state: Label
var _next: Button
var _skip: Button
var _portrait: TextureRect
var _portrait_frame: PanelContainer
var _voice: AudioStreamPlayer
var _timer: Timer
var _click_catcher: Button
var _finished := false
var _headless := false
var _voice_page := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_headless = DisplayServer.get_name() == "headless"
	_build()
	_voice = AudioStreamPlayer.new()
	_voice.bus = "Voz"
	_voice.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_voice)
	_voice.finished.connect(_on_voice_finished)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_timer)
	_timer.timeout.connect(_on_timer_timeout)


func _build() -> void:
	_art = TextureRect.new()
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.015, 0.03, 0.36)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var top := TextureRect.new()
	top.texture = _gradient(true)
	top.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top.stretch_mode = TextureRect.STRETCH_SCALE
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 210
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	var bottom := TextureRect.new()
	bottom.texture = _gradient(false)
	bottom.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bottom.stretch_mode = TextureRect.STRETCH_SCALE
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -360
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom)

	_click_catcher = Button.new()
	_click_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_click_catcher.flat = true
	_click_catcher.focus_mode = Control.FOCUS_NONE
	_click_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_click_catcher.pressed.connect(_advance)
	add_child(_click_catcher)

	var header := VBoxContainer.new()
	header.position = Vector2(38, 26)
	header.custom_minimum_size = Vector2(880, 92)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(header)
	var title_label := UIFactory.title("", 36, UIFactory.AMBER)
	title_label.name = "Title"
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(title_label)
	var subtitle_label := UIFactory.label("", 17, UIFactory.MUTED, "italic")
	subtitle_label.name = "Subtitle"
	subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(subtitle_label)
	_skip = UIFactory.button("Saltar  ▶▶", 122, 34, 14)
	_skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_skip.offset_left = -148
	_skip.offset_top = 22
	_skip.offset_right = -26
	_skip.offset_bottom = 56
	_skip.pressed.connect(_skip_story)
	add_child(_skip)

	_portrait_frame = PanelContainer.new()
	_portrait_frame.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_portrait_frame.offset_left = -344
	_portrait_frame.offset_top = 116
	_portrait_frame.offset_right = -42
	_portrait_frame.offset_bottom = -326
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_theme_stylebox_override("panel", UIFactory.style(
		Color(0.035, 0.028, 0.048, 0.60), Color(0.44, 0.35, 0.24, 0.55), 14, 1, 4))
	add_child(_portrait_frame)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_child(_portrait)

	_panel = UIFactory.panel(Color(0.06, 0.048, 0.078, 0.94), UIFactory.BORDER, 16, 22)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 44
	_panel.offset_right = -44
	_panel.offset_top = -306
	_panel.offset_bottom = -20
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(column)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = false
	_body.scroll_active = true
	_body.custom_minimum_size = Vector2(0, 126)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_font_override("normal_font", UIFactory.font("serif"))
	_body.add_theme_font_size_override("normal_font_size", 23)
	_body.add_theme_color_override("default_color", UIFactory.CREAM)
	_body.add_theme_constant_override("line_separation", 7)
	column.add_child(_body)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 14)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(footer)
	_speaker = UIFactory.label("Narración", 15, UIFactory.AMBER, "bold")
	_speaker.custom_minimum_size.x = 140
	_speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(_speaker)
	_counter = UIFactory.label("", 13, UIFactory.MUTED)
	_counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(_counter)
	_state = UIFactory.label("", 12, UIFactory.MUTED, "italic")
	_state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(_state)
	footer.add_child(UIFactory.spacer(8, true))
	_next = UIFactory.button("Continuar  ▶", 188, 42, 17, true)
	_next.pressed.connect(_advance)
	footer.add_child(_next)


func _gradient(top: bool) -> Texture2D:
	var gradient := Gradient.new()
	if top:
		gradient.set_color(0, Color(0.02, 0.015, 0.03, 0.86))
		gradient.set_color(1, Color(0.02, 0.015, 0.03, 0.0))
	else:
		gradient.set_color(0, Color(0.02, 0.015, 0.03, 0.0))
		gradient.set_color(1, Color(0.02, 0.015, 0.03, 0.9))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 8
	texture.height = 128
	texture.fill_from = Vector2(0, 0)
	texture.fill_to = Vector2(0, 1)
	return texture


func present_cutscene(scene: Dictionary) -> void:
	if scene.is_empty():
		return
	_finished = false
	pages = (scene.get("pages", []) as Array).duplicate(true)
	page_index = 0
	_title = str(scene.get("title", ""))
	_subtitle = str(scene.get("subtitle", ""))
	var image_path := str(scene.get("image", ""))
	_art.texture = load(image_path) if ResourceLoader.exists(image_path) else null
	var header := get_node_or_null("Title")
	if header:
		header.text = _title
	_apply_header()
	var music := str(scene.get("music", ""))
	if music != "":
		AudioManager.play_music(music, 0.7)
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	AudioManager.play_sfx("page", -15.0)
	_show_page()


func _apply_header() -> void:
	var title_label := find_child("Title", true, false) as Label
	if title_label:
		title_label.text = _title
	var subtitle_label := find_child("Subtitle", true, false) as Label
	if subtitle_label:
		subtitle_label.text = _subtitle


func _show_page() -> void:
	_timer.stop()
	_voice.stop()
	_voice.stream = null
	if pages.is_empty():
		_body.text = ""
		_counter.text = ""
		_state.text = ""
		_next.text = "Continuar"
		return
	var entry: Variant = pages[page_index]
	var text := ""
	var portrait := ""
	var voice_path := ""
	var duration := 0.0
	if typeof(entry) == TYPE_DICTIONARY:
		var page := entry as Dictionary
		text = str(page.get("text", ""))
		portrait = str(page.get("portrait", ""))
		voice_path = str(page.get("voice", ""))
		duration = float(page.get("duration", 0.0))
	else:
		text = str(entry)
	_body.text = text
	_counter.text = "%d / %d" % [page_index + 1, pages.size()]
	_next.text = "Continuar  ▶" if page_index < pages.size() - 1 else "Continuar"
	_speaker.text = portrait.capitalize() if portrait != "" else "Narración"
	_portrait_frame.visible = portrait != ""
	if portrait != "":
		var path := "res://assets/portraits/%s.png" % portrait
		if ResourceLoader.exists(path):
			_portrait.texture = load(path)
		else:
			_portrait_frame.visible = false
	_voice_page = page_index
	if voice_path != "" and ResourceLoader.exists(voice_path):
		_voice.stream = load(voice_path)
		_state.text = "● narración"
		if not _headless:
			_voice.play()
		else:
			_start_auto_timer(maxf(1.0, duration))
	elif page_index < pages.size() - 1:
		_state.text = "toca para avanzar"
		_start_auto_timer(duration if duration > 0.0 else _estimate(text))
	else:
		_state.text = "toca para continuar"
	_body.modulate.a = 0.0
	create_tween().tween_property(_body, "modulate:a", 1.0, 0.28)


func _estimate(text: String) -> float:
	var words := text.split(" ", false).size()
	return clampf(float(words) / 3.1 + 1.6, 3.0, 11.0)


func _start_auto_timer(seconds: float) -> void:
	if _headless:
		return
	_timer.start(seconds + 0.45)


func _on_voice_finished() -> void:
	if not visible or _voice_page != page_index or _headless:
		return
	if page_index < pages.size() - 1:
		_state.text = "continuando…"
		_timer.start(0.5)
	else:
		_state.text = "toca para continuar"


func _on_timer_timeout() -> void:
	if visible and page_index < pages.size() - 1:
		_advance()


func _advance() -> void:
	if not visible or _finished:
		return
	if pages.is_empty() or page_index >= pages.size() - 1:
		_finish()
		return
	page_index += 1
	_show_page()
	AudioManager.play_sfx("page", -20.0)


func _skip_story() -> void:
	if not visible or _finished:
		return
	_finish()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	_timer.stop()
	_voice.stop()
	_voice.stream = null
	visible = false
	get_tree().paused = false
	finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _finished:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_advance()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_skip_story()
