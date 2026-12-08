extends Node
## Director de la demo: título, prólogo, mundo, diálogos, pausa y epílogo.

const CUTSCENES_PATH := "res://data/cutscenes.json"

var cutscenes: Dictionary = {}
var ui_layer: CanvasLayer
var game_root: Control
var touch_controls: TouchControls3D
var hud: HUD3D
var dialogue_box: DialogueBox3D
var pause_menu: PauseMenu3D
var title_screen: TitleScreen3D
var story_screen: StoryScreen3D
var victory_screen: VictoryScreen3D
var world: Robledal3D

var _story_after: Callable = Callable()
var _dialogue_id := ""
var _game_active := false
var _in_cutscene := false
var _in_victory := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_cutscenes()
	_build_ui()
	_connect_signals()
	_show_title()


func _load_cutscenes() -> void:
	if not FileAccess.file_exists(CUTSCENES_PATH):
		push_error("[Main] Falta %s" % CUTSCENES_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CUTSCENES_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		cutscenes = parsed as Dictionary


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	game_root = Control.new()
	game_root.name = "GameUI"
	game_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game_root.visible = false
	ui_layer.add_child(game_root)

	touch_controls = TouchControls3D.new()
	touch_controls.name = "TouchControls"
	game_root.add_child(touch_controls)
	hud = HUD3D.new()
	hud.name = "HUD"
	game_root.add_child(hud)
	dialogue_box = DialogueBox3D.new()
	dialogue_box.name = "Dialogue"
	game_root.add_child(dialogue_box)
	pause_menu = PauseMenu3D.new()
	pause_menu.name = "PauseMenu"
	game_root.add_child(pause_menu)

	title_screen = TitleScreen3D.new()
	title_screen.name = "Title"
	ui_layer.add_child(title_screen)
	story_screen = StoryScreen3D.new()
	story_screen.name = "Story"
	ui_layer.add_child(story_screen)
	victory_screen = VictoryScreen3D.new()
	victory_screen.name = "Victory"
	ui_layer.add_child(victory_screen)
	victory_screen.visible = false


func _connect_signals() -> void:
	title_screen.new_game_requested.connect(_on_new_game)
	title_screen.continue_requested.connect(_on_continue)
	story_screen.finished.connect(_on_story_finished)
	dialogue_box.finished.connect(_on_dialogue_finished)
	hud.pause_requested.connect(_open_pause)
	pause_menu.resumed.connect(_on_pause_resumed)
	pause_menu.return_to_title.connect(_return_to_title)
	victory_screen.return_to_title.connect(_return_to_title)
	victory_screen.new_game_requested.connect(_on_new_game)
	touch_controls.attack_pressed.connect(_on_touch_attack)
	touch_controls.dodge_pressed.connect(_on_touch_dodge)
	touch_controls.pulse_pressed.connect(_on_touch_pulse)
	touch_controls.interact_pressed.connect(_on_touch_interact)
	touch_controls.look_changed.connect(_on_touch_look)
	EventBus.objective_changed.connect(_on_objective_changed)
	EventBus.notification.connect(_on_notification)
	EventBus.touch_controls_changed.connect(_on_touch_setting_changed)


func _show_title() -> void:
	get_tree().paused = false
	_clear_world()
	_game_active = false
	_in_cutscene = false
	_in_victory = false
	GameState.in_game = false
	game_root.visible = false
	story_screen.visible = false
	victory_screen.visible = false
	title_screen.visible = true
	title_screen.refresh_continue()
	AudioManager.play_music("title", 0.8)
	_sync_touch_controls()
	_set_game_input_mode()


func _on_new_game() -> void:
	get_tree().paused = false
	_clear_world()
	_game_active = false
	_in_cutscene = false
	_in_victory = false
	GameState.new_game()
	SaveSystem.delete_save()
	title_screen.visible = false
	victory_screen.visible = false
	story_screen.visible = false
	game_root.visible = false
	_present_cutscene("prologue", Callable(self, "_start_from_prologue"))


func _start_from_prologue() -> void:
	GameState.mark_prologue_seen()
	_start_world()
	SaveSystem.save_game(true)


func _on_continue() -> void:
	if not SaveSystem.load_game():
		title_screen.refresh_continue()
		return
	title_screen.visible = false
	story_screen.visible = false
	victory_screen.visible = false
	if GameState.boss_defeated or GameState.quest == GameState.QUEST_VICTORY:
		_show_victory_screen()
		return
	GameState.in_game = true
	_start_world()


func _start_world() -> void:
	_clear_world()
	world = Robledal3D.new()
	world.name = "World3D"
	world.configure(hud, touch_controls, dialogue_box)
	world.cutscene_requested.connect(_on_world_cutscene)
	world.ending_requested.connect(_on_ending_requested)
	world.dialogue_requested.connect(_on_dialogue_requested)
	game_root.visible = true
	title_screen.visible = false
	story_screen.visible = false
	victory_screen.visible = false
	add_child(world)
	if world.player:
		hud.bind_player(world.player)
	hud.set_objective(GameState.objective_text())
	hud.set_pulse_visible(GameState.pulse_unlocked)
	hud.hide_boss()
	hud.set_dialogue_mode(false)
	_game_active = true
	_in_cutscene = false
	_in_victory = false
	_sync_touch_controls()
	_set_game_input_mode()


func _show_victory_screen() -> void:
	_clear_world()
	GameState.in_game = false
	_game_active = false
	_in_cutscene = false
	_in_victory = true
	game_root.visible = false
	title_screen.visible = false
	story_screen.visible = false
	victory_screen.show_screen()
	_sync_touch_controls()
	_set_game_input_mode()


func _complete_victory() -> void:
	SaveSystem.save_game(true)
	GameState.in_game = false
	_clear_world()
	_game_active = false
	_in_cutscene = false
	_in_victory = true
	game_root.visible = false
	title_screen.visible = false
	story_screen.visible = false
	victory_screen.show_screen()
	_sync_touch_controls()
	_set_game_input_mode()


func _return_to_title() -> void:
	get_tree().paused = false
	if _game_active and GameState.started:
		SaveSystem.save_game(true)
	_clear_world()
	_game_active = false
	_in_cutscene = false
	_in_victory = false
	GameState.in_game = false
	game_root.visible = false
	story_screen.visible = false
	victory_screen.visible = false
	title_screen.visible = true
	title_screen.refresh_continue()
	AudioManager.play_music("title", 0.8)
	_sync_touch_controls()
	_set_game_input_mode()


func _clear_world() -> void:
	if world and is_instance_valid(world):
		world.queue_free()
	world = null
	if hud:
		hud.hide_prompt()
		hud.hide_boss()


func _present_cutscene(id: String, after: Callable) -> void:
	get_tree().paused = false
	var scene_value: Variant = cutscenes.get(id, {})
	if typeof(scene_value) != TYPE_DICTIONARY or (scene_value as Dictionary).is_empty():
		if after.is_valid():
			after.call_deferred()
		return
	_story_after = after
	_in_cutscene = true
	_set_game_input_mode()
	story_screen.present_cutscene(scene_value as Dictionary)


func _on_story_finished() -> void:
	_in_cutscene = false
	story_screen.visible = false
	get_tree().paused = false
	var after := _story_after
	_story_after = Callable()
	if after.is_valid():
		after.call()
	_set_game_input_mode()


func _on_world_cutscene(id: String) -> void:
	match id:
		"boss_raiz":
			_present_cutscene("boss_raiz", Callable(self, "_after_boss_intro"))
		_:
			_present_cutscene(id, Callable())


func _after_boss_intro() -> void:
	if world and is_instance_valid(world):
		world.begin_boss()
	_set_game_input_mode()


func _on_ending_requested() -> void:
	if _in_victory:
		return
	_present_cutscene("ending_canto", Callable(self, "_complete_victory"))


func _on_dialogue_requested(id: String) -> void:
	if dialogue_box == null:
		if world:
			world.on_dialogue_finished(id, "close")
		return
	_dialogue_id = id
	get_tree().paused = true
	hud.set_dialogue_mode(true)
	_set_game_input_mode()
	if not dialogue_box.open_dialogue(id):
		_dialogue_id = ""
		get_tree().paused = false
		hud.set_dialogue_mode(false)
		if world:
			world.on_dialogue_finished(id, "close")
		_set_game_input_mode()


func _on_dialogue_finished(action: String) -> void:
	var id := _dialogue_id
	_dialogue_id = ""
	get_tree().paused = false
	hud.set_dialogue_mode(false)
	if world and is_instance_valid(world):
		world.on_dialogue_finished(id, action)
	_set_game_input_mode()


func _open_pause() -> void:
	if not _game_active or _in_cutscene or _in_victory:
		return
	if dialogue_box.is_open():
		return
	if world and world.is_busy():
		return
	pause_menu.open_menu()


func _on_pause_resumed() -> void:
	_set_game_input_mode()


func _on_touch_setting_changed(_enabled: bool) -> void:
	_sync_touch_controls()


func _sync_touch_controls() -> void:
	var active := Settings.touch_controls and _game_active
	if touch_controls:
		touch_controls.set_controls_visible(active)
	if hud:
		hud.refresh_for_touch()
	if world and world.player and is_instance_valid(world.player):
		world.player.touch_controls = touch_controls if active else null
	_set_game_input_mode()


func _set_game_input_mode() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var free_mouse := (not _game_active) or _in_cutscene or _in_victory \
		or title_screen.visible or victory_screen.visible \
		or dialogue_box.is_open() or pause_menu.is_open() or Settings.touch_controls
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free_mouse else Input.MOUSE_MODE_CAPTURED


func _can_use_gameplay_controls() -> bool:
	return _game_active and not _in_cutscene and not _in_victory \
		and not get_tree().paused and world != null and is_instance_valid(world)


func _on_touch_attack() -> void:
	if _can_use_gameplay_controls() and world.player:
		world.player.request_attack()


func _on_touch_dodge() -> void:
	if _can_use_gameplay_controls() and world.player:
		world.player.request_dodge()


func _on_touch_pulse() -> void:
	if _can_use_gameplay_controls() and world.player:
		world.player.try_pulse()


func _on_touch_interact() -> void:
	if _can_use_gameplay_controls():
		world.try_interact()


func _on_touch_look(relative: Vector2) -> void:
	if _can_use_gameplay_controls() and world.camera_rig:
		world.camera_rig.apply_look(relative, Settings.camera_sensitivity * 1.15)


func _on_objective_changed(text: String) -> void:
	if hud:
		hud.set_objective(text)


func _on_notification(text: String) -> void:
	if hud and _game_active:
		hud.notify(text)


func _unhandled_input(event: InputEvent) -> void:
	if not _game_active or _in_cutscene or _in_victory:
		return
	if dialogue_box.is_open():
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if pause_menu.is_open():
			pause_menu.close_menu()
		elif world == null or not world.is_busy():
			_open_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _game_active and GameState.started:
		SaveSystem.save_game(true)
