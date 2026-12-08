class_name HUD3D
extends Control
## HUD de juego: vida, objetivo, interacción, jefe, avisos y fundidos.

signal pause_requested

var _health_bar: ProgressBar
var _health_value: Label
var _objective: Label
var _prompt_panel: PanelContainer
var _prompt: Label
var _boss_panel: PanelContainer
var _boss_name: Label
var _boss_bar: ProgressBar
var _boss_phase: Label
var _pulse_panel: PanelContainer
var _pulse_bar: ProgressBar
var _toast: Label
var _toast_tween: Tween
var _damage_flash: ColorRect
var _fade: ColorRect
var _location_title: Label
var _location_sub: Label
var _hints: Label
var _hint_tween: Tween
var _player: Player3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func _build() -> void:
	# Vida -----------------------------------------------------------------
	var health_panel := UIFactory.panel(Color(0.075, 0.06, 0.10, 0.86), UIFactory.BORDER, 10, 14)
	health_panel.position = Vector2(22, 20)
	health_panel.custom_minimum_size = Vector2(306, 84)
	health_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(health_panel)
	var health_box := VBoxContainer.new()
	health_box.add_theme_constant_override("separation", 4)
	health_panel.add_child(health_box)
	var top := HBoxContainer.new()
	health_box.add_child(top)
	var name_label := UIFactory.label("IRIA", 15, UIFactory.AMBER, "cinzel")
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)
	_health_value = UIFactory.label("100 / 100", 13, UIFactory.MUTED)
	top.add_child(_health_value)
	_health_bar = UIFactory.progress(100, 100, UIFactory.DANGER, 10)
	health_box.add_child(_health_bar)

	# Objetivo -------------------------------------------------------------
	var objective_panel := UIFactory.panel(Color(0.075, 0.06, 0.10, 0.72), Color(0.35, 0.28, 0.20, 0.8), 10, 14)
	objective_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	objective_panel.offset_left = -260
	objective_panel.offset_right = 260
	objective_panel.offset_top = 20
	objective_panel.offset_bottom = 82
	objective_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(objective_panel)
	var objective_box := VBoxContainer.new()
	objective_box.add_theme_constant_override("separation", 2)
	objective_panel.add_child(objective_box)
	objective_box.add_child(UIFactory.label("OBJETIVO", 11, UIFactory.GOLD, "bold"))
	_objective = UIFactory.label("", 16, UIFactory.CREAM, "sans", true)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_box.add_child(_objective)

	# Pausa ----------------------------------------------------------------
	var pause_button := UIFactory.button("Ⅱ", 46, 42, 18)
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_button.offset_left = -68
	pause_button.offset_top = 20
	pause_button.offset_right = -22
	pause_button.offset_bottom = 62
	pause_button.tooltip_text = "Pausa"
	pause_button.pressed.connect(func() -> void: pause_requested.emit())
	add_child(pause_button)

	# Pulso ----------------------------------------------------------------
	_pulse_panel = UIFactory.panel(Color(0.075, 0.06, 0.10, 0.82), Color(0.32, 0.34, 0.42, 0.8), 9, 11)
	_pulse_panel.position = Vector2(22, 112)
	_pulse_panel.custom_minimum_size = Vector2(230, 54)
	_pulse_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pulse_panel.visible = false
	add_child(_pulse_panel)
	var pulse_box := VBoxContainer.new()
	pulse_box.add_theme_constant_override("separation", 3)
	_pulse_panel.add_child(pulse_box)
	pulse_box.add_child(UIFactory.label("PULSO DE ECO  ·  Q", 11, UIFactory.CRYSTAL, "bold"))
	_pulse_bar = UIFactory.progress(100, 100, UIFactory.CRYSTAL, 7)
	pulse_box.add_child(_pulse_bar)

	# Jefe -----------------------------------------------------------------
	_boss_panel = UIFactory.panel(Color(0.09, 0.04, 0.05, 0.9), Color(0.62, 0.25, 0.18, 0.9), 10, 14)
	_boss_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss_panel.offset_left = -342
	_boss_panel.offset_right = 342
	_boss_panel.offset_top = 92
	_boss_panel.offset_bottom = 158
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.visible = false
	add_child(_boss_panel)
	var boss_box := VBoxContainer.new()
	boss_box.add_theme_constant_override("separation", 3)
	_boss_panel.add_child(boss_box)
	var boss_top := HBoxContainer.new()
	boss_box.add_child(boss_top)
	_boss_name = UIFactory.label("La Raíz que Sueña", 19, Color("#f2b184"), "cinzel")
	_boss_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_top.add_child(_boss_name)
	_boss_phase = UIFactory.label("FASE I", 12, UIFactory.MUTED, "bold")
	boss_top.add_child(_boss_phase)
	_boss_bar = UIFactory.progress(420, 420, Color("#d5654e"), 12)
	boss_box.add_child(_boss_bar)

	# Interacción ----------------------------------------------------------
	_prompt_panel = UIFactory.panel(Color(0.08, 0.065, 0.11, 0.94), UIFactory.AMBER, 10, 13)
	_prompt_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.offset_left = -235
	_prompt_panel.offset_right = 235
	_prompt_panel.offset_top = -124
	_prompt_panel.offset_bottom = -72
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.visible = false
	add_child(_prompt_panel)
	_prompt = UIFactory.label("", 17, UIFactory.CREAM, "bold")
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_panel.add_child(_prompt)

	# Aviso ----------------------------------------------------------------
	_toast = UIFactory.label("", 18, UIFactory.AMBER, "bold", true)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_left = -340
	_toast.offset_right = 340
	_toast.offset_top = 170
	_toast.offset_bottom = 210
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0.0
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast)

	# Título de lugar ------------------------------------------------------
	var location_box := VBoxContainer.new()
	location_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	location_box.offset_left = -360
	location_box.offset_right = 360
	location_box.offset_top = 40
	location_box.offset_bottom = 170
	location_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(location_box)
	_location_title = UIFactory.title("Robledal", 46, UIFactory.AMBER)
	_location_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_location_title.add_theme_constant_override("outline_size", 6)
	_location_title.modulate.a = 0.0
	location_box.add_child(_location_title)
	_location_sub = UIFactory.label("El último faro", 18, UIFactory.CREAM, "serif")
	_location_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_location_sub.add_theme_constant_override("outline_size", 4)
	_location_sub.modulate.a = 0.0
	location_box.add_child(_location_sub)

	# Pistas ---------------------------------------------------------------
	_hints = UIFactory.label("WASD mover  ·  Ratón cámara  ·  J golpe  ·  Espacio esquivar  ·  E interactuar  ·  Q pulso",
		13, UIFactory.MUTED, "sans")
	_hints.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hints.offset_left = -440
	_hints.offset_right = 440
	_hints.offset_top = -32
	_hints.offset_bottom = -8
	_hints.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hints.modulate.a = 0.0
	add_child(_hints)

	# Fundidos y daño ------------------------------------------------------
	_damage_flash = ColorRect.new()
	_damage_flash.color = Color(0.72, 0.08, 0.06, 0.0)
	_damage_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_damage_flash)
	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.015, 0.03, 0.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)


func bind_player(player: Player3D) -> void:
	_player = player
	player.health_changed.connect(set_health)
	set_health(player.health, player.max_health)


func set_health(current: int, maximum: int) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current
	_health_value.text = "%d / %d" % [current, maximum]
	var ratio := float(current) / float(max(1, maximum))
	if ratio <= 0.3:
		_health_bar.add_theme_stylebox_override("fill", UIFactory.style(Color("#e04c40"), Color(0, 0, 0, 0), 5, 0, 1))
	else:
		_health_bar.add_theme_stylebox_override("fill", UIFactory.style(UIFactory.DANGER, Color(0, 0, 0, 0), 5, 0, 1))


func set_objective(text: String) -> void:
	_objective.text = text


func set_prompt(text: String) -> void:
	if text.is_empty():
		_prompt_panel.visible = false
		return
	_prompt_panel.visible = true
	var key := "Usar" if Settings.touch_controls else "E"
	_prompt.text = "%s  ·  %s" % [key, text]


func hide_prompt() -> void:
	_prompt_panel.visible = false


func show_boss(boss_name: String, hp: int, max_hp: int) -> void:
	_boss_name.text = boss_name
	_boss_bar.max_value = max_hp
	_boss_bar.value = hp
	_boss_phase.text = "FASE I"
	_boss_panel.visible = true


func update_boss(hp: int, max_hp: int, phase_value: int) -> void:
	_boss_bar.max_value = max_hp
	_boss_bar.value = hp
	var names := ["FASE I", "FASE II", "FASE III"]
	_boss_phase.text = names[clampi(phase_value - 1, 0, names.size() - 1)]
	if phase_value >= 2:
		_boss_name.text = "La Raíz despierta"


func hide_boss() -> void:
	_boss_panel.visible = false


func set_pulse_visible(visible_value: bool) -> void:
	_pulse_panel.visible = visible_value


func set_pulse_ratio(ratio: float) -> void:
	_pulse_bar.value = clampf(ratio, 0.0, 1.0) * 100.0


func notify(text: String, duration: float = 3.0) -> void:
	_toast.text = text
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast.modulate.a = 0.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.2)
	_toast_tween.tween_interval(duration)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


func show_location(title: String, subtitle: String) -> void:
	_location_title.text = title
	_location_sub.text = subtitle
	_location_title.modulate.a = 0.0
	_location_sub.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_interval(0.3)
	tween.set_parallel(true)
	tween.tween_property(_location_title, "modulate:a", 1.0, 0.8)
	tween.tween_property(_location_sub, "modulate:a", 0.9, 1.1).set_delay(0.25)
	tween.chain().tween_interval(1.5)
	tween.set_parallel(true)
	tween.tween_property(_location_title, "modulate:a", 0.0, 0.9)
	tween.tween_property(_location_sub, "modulate:a", 0.0, 0.9)


func show_hints() -> void:
	if Settings.touch_controls:
		return
	_hints.text = "WASD mover  ·  Ratón cámara  ·  J golpe  ·  Espacio esquivar  ·  E interactuar  ·  Q pulso"
	_hints.modulate.a = 0.0
	if _hint_tween and _hint_tween.is_valid():
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint_tween.tween_interval(1.5)
	_hint_tween.tween_property(_hints, "modulate:a", 0.8, 0.6)
	_hint_tween.tween_interval(7.0)
	_hint_tween.tween_property(_hints, "modulate:a", 0.0, 1.2)


func flash_damage() -> void:
	_damage_flash.color.a = 0.28
	var tween := create_tween()
	tween.tween_property(_damage_flash, "color:a", 0.0, 0.5)


func fade_to(alpha: float, duration: float = 0.35) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", clampf(alpha, 0.0, 1.0), duration)


func set_fade_alpha(alpha: float) -> void:
	_fade.color.a = clampf(alpha, 0.0, 1.0)


func set_dialogue_mode(active: bool) -> void:
	hide_prompt()
	_pulse_panel.visible = GameState.pulse_unlocked and not active


func refresh_for_touch() -> void:
	_hints.visible = not Settings.touch_controls
