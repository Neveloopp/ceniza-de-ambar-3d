class_name TouchControls3D
extends Control
## Joystick, cámara por arrastre y botones táctiles para Android.

signal attack_pressed
signal dodge_pressed
signal pulse_pressed
signal interact_pressed
signal look_changed(relative: Vector2)


class Stick:
	extends Control
	signal vector_changed(value: Vector2)

	var base: TextureRect
	var knob: TextureRect
	var radius := 62.0
	var knob_size := 64.0
	var active_touch := -1
	var touching := false
	var value := Vector2.ZERO

	func _ready() -> void:
		custom_minimum_size = Vector2(176, 176)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_STOP
		base = TextureRect.new()
		base.texture = load("res://assets/ui/joystick_base.png")
		base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		base.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		base.mouse_filter = Control.MOUSE_FILTER_IGNORE
		base.modulate = Color(1, 1, 1, 0.7)
		add_child(base)
		knob = TextureRect.new()
		knob.texture = load("res://assets/ui/joystick_knob.png")
		knob.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		knob.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		knob.size = Vector2(knob_size, knob_size)
		knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(knob)
		_reset_knob()

	func reset() -> void:
		touching = false
		active_touch = -1
		value = Vector2.ZERO
		_reset_knob()
		vector_changed.emit(Vector2.ZERO)

	func _reset_knob() -> void:
		if knob:
			knob.position = (size - Vector2(knob_size, knob_size)) * 0.5

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var touch := event as InputEventScreenTouch
			if touch.pressed:
				if not touching:
					touching = true
					active_touch = touch.index
					accept_event()
					_update(touch.position)
			elif touching and touch.index == active_touch:
				accept_event()
				reset()
		elif event is InputEventScreenDrag and touching:
			var drag := event as InputEventScreenDrag
			if drag.index == active_touch:
				accept_event()
				_update(drag.position)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				touching = true
				accept_event()
				_update(event.position)
			elif touching:
				accept_event()
				reset()
		elif event is InputEventMouseMotion and touching:
			accept_event()
			_update(event.position)

	func _update(local_position: Vector2) -> void:
		var center := size * 0.5
		var delta := local_position - center
		var max_radius := minf(size.x, size.y) * 0.34
		if delta.length() > max_radius:
			delta = delta.normalized() * max_radius
		knob.position = center - Vector2(knob_size, knob_size) * 0.5 + delta
		var vector := delta / max_radius
		if vector.length() < 0.14:
			vector = Vector2.ZERO
		value = vector.limit_length(1.0)
		vector_changed.emit(value)


var move_vector := Vector2.ZERO
var _look_area: Control
var _look_touch := -1
var _stick: Stick
var _attack_button: Button
var _dodge_button: Button
var _pulse_button: Button
var _interact_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_look_area()
	_build_stick()
	_build_buttons()


func _build_look_area() -> void:
	_look_area = Control.new()
	_look_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_look_area.offset_left = 0
	_look_area.offset_top = 84
	_look_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_look_area.gui_input.connect(_on_look_input)
	add_child(_look_area)


func _build_stick() -> void:
	_stick = Stick.new()
	_stick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_stick.offset_left = 18
	_stick.offset_top = -198
	_stick.offset_right = 194
	_stick.offset_bottom = -22
	_stick.vector_changed.connect(func(value: Vector2) -> void: move_vector = value)
	add_child(_stick)


func _round_button(text: String, radius: int, font_size: int = 14, accent: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", UIFactory.font("bold"))
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color("#1a1320") if accent else UIFactory.CREAM)
	button.add_theme_color_override("font_hover_color", UIFactory.AMBER)
	button.add_theme_color_override("font_pressed_color", UIFactory.GOLD)
	button.add_theme_stylebox_override("normal", UIFactory.style(
		Color(0.10, 0.08, 0.13, 0.82) if not accent else Color(0.94, 0.72, 0.40, 0.9),
		UIFactory.BORDER if not accent else UIFactory.AMBER, radius, 1, 4))
	button.add_theme_stylebox_override("hover", UIFactory.style(
		Color(0.20, 0.16, 0.22, 0.95), UIFactory.AMBER, radius, 2, 4))
	button.add_theme_stylebox_override("pressed", UIFactory.style(
		Color(0.34, 0.24, 0.16, 0.96), UIFactory.AMBER, radius, 2, 4))
	return button


func _place(button: Button, right: float, bottom: float, size_px: float) -> void:
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = -right - size_px
	button.offset_top = -bottom - size_px
	button.offset_right = -right
	button.offset_bottom = -bottom
	add_child(button)


func _build_buttons() -> void:
	_attack_button = _round_button("GOLPE", 46, 16, true)
	_attack_button.custom_minimum_size = Vector2(104, 104)
	_place(_attack_button, 34, 34, 104)
	_attack_button.pressed.connect(func() -> void: attack_pressed.emit())

	_dodge_button = _round_button("ESQUIVA", 38, 13)
	_dodge_button.custom_minimum_size = Vector2(82, 82)
	_place(_dodge_button, 154, 26, 82)
	_dodge_button.pressed.connect(func() -> void: dodge_pressed.emit())

	_pulse_button = _round_button("PULSO", 38, 13)
	_pulse_button.custom_minimum_size = Vector2(82, 82)
	_place(_pulse_button, 42, 152, 82)
	_pulse_button.pressed.connect(func() -> void: pulse_pressed.emit())
	_pulse_button.disabled = not GameState.pulse_unlocked
	_pulse_button.modulate.a = 1.0 if GameState.pulse_unlocked else 0.35

	_interact_button = _round_button("USAR", 34, 12)
	_interact_button.custom_minimum_size = Vector2(72, 72)
	_place(_interact_button, 158, 124, 72)
	_interact_button.pressed.connect(func() -> void: interact_pressed.emit())


func _on_look_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _look_touch == -1:
			_look_touch = touch.index
		elif not touch.pressed and touch.index == _look_touch:
			_look_touch = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _look_touch:
			look_changed.emit(drag.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_look_touch = 0
		elif _look_touch == 0:
			_look_touch = -1
	elif event is InputEventMouseMotion and _look_touch == 0:
		look_changed.emit((event as InputEventMouseMotion).relative)


func get_move_vector() -> Vector2:
	return move_vector


func set_pulse_unlocked(unlocked: bool) -> void:
	if _pulse_button:
		_pulse_button.disabled = not unlocked
		_pulse_button.modulate.a = 1.0 if unlocked else 0.35


func set_controls_visible(visible_value: bool) -> void:
	visible = visible_value
	if not visible_value and _stick:
		_stick.reset()


func release_all() -> void:
	move_vector = Vector2.ZERO
	_look_touch = -1
	if _stick:
		_stick.reset()
