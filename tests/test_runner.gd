extends Node
## Prueba headless de la demo 3D: flujo completo, guardado y sistemas.
## Se ejecuta con:
##   godot --headless --fixed-fps 60 --path . res://tests/TestRunner.tscn

const TEST_SAVE := "user://ceniza_ambar_3d_test_save.json"
const TEST_SETTINGS := "user://ceniza_ambar_3d_test_settings.cfg"

var failures: Array[String] = []
var checks := 0
var main: Node

var _world: Node
var _player: Node


func _ready() -> void:
	SaveSystem.save_path = TEST_SAVE
	SaveSystem.delete_save()
	Settings.settings_path = TEST_SETTINGS
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS))
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("  ok  | ", label)
	else:
		failures.append(label)
		print("FAIL  | ", label)


func _nearly(a: float, b: float, epsilon: float = 0.01) -> bool:
	return absf(a - b) <= epsilon


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


func _seconds(value: float) -> void:
	await get_tree().create_timer(value, true, false, true).timeout


func _teleport(position_value: Vector3) -> void:
	_player.global_position = position_value
	_player.velocity = Vector3.ZERO
	await _frames(2)


func _run() -> void:
	print("\n=== CENIZA DE ÁMBAR 3D · PRUEBA HEADLESS ===\n")
	await _test_boot()
	await _test_prologue_and_world()
	await _test_maren_dialogue()
	await _test_shrine_and_world_objects()
	await _test_combat_and_pulse()
	await _test_pause_and_settings()
	await _test_death_and_checkpoint()
	await _test_boss_and_ending()
	await _test_save_continue()
	_test_data_files()
	_test_new_game_reset()
	await _finish()


func _test_boot() -> void:
	print("[arranque]")
	var packed := load("res://scenes/Main.tscn") as PackedScene
	_check(packed != null, "Main.tscn carga")
	main = packed.instantiate()
	add_child(main)
	await _frames(4)
	_check(main.title_screen.visible, "el título está visible")
	_check(not GameState.in_game, "in_game es falso en el título")
	_check(main.game_root != null, "la capa de juego existe")
	_check(main.hud != null and main.touch_controls != null, "HUD y controles táctiles creados")


func _test_prologue_and_world() -> void:
	print("\n[prólogo y mundo]")
	main._on_new_game()
	await _frames(3)
	_check(main.story_screen.visible, "el prólogo se muestra")
	_check(main.story_screen.pages.size() >= 3, "el prólogo tiene páginas")
	_check(GameState.started, "la partida queda iniciada")
	_check(GameState.quest == GameState.QUEST_TALK, "objetivo inicial: hablar con Maren")

	main.story_screen._skip_story()
	await _frames(6)
	_world = main.world
	_check(_world != null and is_instance_valid(_world), "el mundo 3D se instancia")
	_check(main.game_root.visible, "la UI de juego se muestra")
	_player = _world.player if _world else null
	_check(_player != null and is_instance_valid(_player), "Iria existe")
	_check(GameState.prologue_seen, "el prólogo queda marcado como visto")
	_check(_world.camera_rig != null, "la cámara de acción existe")
	_check(_world.enemies.size() >= 6, "hay enemigos comunes en el mapa")
	_check(_world.boss != null and not _world.boss.active, "el jefe espera inactivo")
	_check(SaveSystem.has_save(), "el prólogo genera guardado")
	_check(_nearly(_player.global_position.z, 10.5, 0.6), "Iria aparece en el punto de inicio")


func _test_maren_dialogue() -> void:
	print("\n[Maren y primera misión]")
	await _teleport(_world.MAREN_POS + Vector3(0, 0, 1.6))
	var opened: bool = _world.try_interact()
	await _frames(2)
	_check(opened, "la interacción con Maren responde")
	_check(main.dialogue_box.is_open(), "el diálogo de Maren se abre")
	_check(get_tree().paused, "el mundo se pausa durante el diálogo")
	main.dialogue_box._finish("accept")
	await _frames(3)
	_check(not main.dialogue_box.is_open(), "el diálogo se cierra")
	_check(not get_tree().paused, "el mundo se reanuda")
	_check(GameState.quest == GameState.QUEST_SHRINE, "la misión avanza al santuario")
	_check(main.hud._objective.text.contains("santuario"), "el HUD muestra el nuevo objetivo")
	_check(_player.controls_enabled, "Iria recupera el control")
	_check(SaveSystem.save_info().get("quest", "") == GameState.QUEST_SHRINE, "el guardado registra la misión")


func _test_shrine_and_world_objects() -> void:
	print("\n[santuario, puerta, cofre y ecos]")
	await _teleport(_world.SHRINE_INTERACT + Vector3(-1.6, 0, 0))
	var opened: bool = _world.try_interact()
	await _frames(3)
	_check(opened, "la brasa se puede despertar")
	_check(GameState.shrine_lit, "la brasa queda encendida")
	_check(GameState.gate_open, "la puerta de la Cripta se abre")
	_check(GameState.pulse_unlocked, "el Pulso de Eco se desbloquea")
	_check(GameState.quest == GameState.QUEST_CRYPT, "la misión avanza a la Cripta")
	_check(_world.gate_body == null, "la colisión de la puerta desaparece")
	_check(_world.shrine_beam != null and _world.shrine_beam.visible, "el haz del santuario se enciende")

	await _teleport(_world.ECHO_POS + Vector3(0, 0, 1.6))
	_check(_world.try_interact(), "el eco de Liria responde")
	await _frames(2)
	_check(main.dialogue_box.is_open(), "el diálogo del eco se abre")
	main.dialogue_box._finish("close")
	await _frames(2)
	_check(not main.dialogue_box.is_open(), "el eco se cierra")

	_player.health = 40
	_player.heal_full()
	_player.take_damage(30, null, _player.global_position + Vector3(1, 0, 0))
	await _teleport(_world.CHEST_POS + Vector3(0, 0, 1.4))
	var hp_before: int = _player.health
	_check(_world.try_interact(), "el cofre se abre")
	await _frames(2)
	_check(_world.chest_opened, "el cofre queda marcado como abierto")
	_check(_player.health == hp_before + 20, "el cofre cura 20 de vida")
	_check(not _world.try_interact(), "el cofre no se puede abrir dos veces")


func _test_combat_and_pulse() -> void:
	print("\n[combate y pulso]")
	var enemy: Node = _world.enemies[0]
	_check(enemy != null and is_instance_valid(enemy), "el primer eco existe")
	var enemy_health: int = enemy.health
	await _teleport(enemy.global_position + Vector3(0, 0, 1.2))
	_player.rotation.y = 0.0
	_player.request_attack()
	await _seconds(0.7)
	_check(enemy.health < enemy_health, "el ataque cuerpo a cuerpo hace daño")

	var pulse_target: Node = _world.enemies[1]
	await _teleport(pulse_target.global_position + Vector3(0, 0, 1.5))
	var pulse_health: int = pulse_target.health
	var pulsed: bool = _player.try_pulse()
	await _frames(3)
	_check(pulsed, "el Pulso de Eco se activa")
	_check(pulse_target.health < pulse_health, "el pulso daña a los ecos cercanos")
	_check(_player.get_pulse_cooldown() > 0.0, "el pulso entra en recarga")
	_check(not _player.try_pulse(), "el pulso no se puede repetir en recarga")

	var kills_before: int = GameState.kills
	enemy.take_damage(9999, _player)
	await _frames(2)
	_check(enemy.dead, "el eco muere al recibir daño letal")
	_check(GameState.kills == kills_before + 1, "la muerte cuenta como eco derrotado")


func _test_pause_and_settings() -> void:
	print("\n[pausa y ajustes]")
	main._open_pause()
	await _frames(2)
	_check(main.pause_menu.is_open(), "el menú de pausa se abre")
	_check(get_tree().paused, "la partida se pausa")
	main.pause_menu.close_menu()
	await _frames(2)
	_check(not main.pause_menu.is_open(), "el menú de pausa se cierra")
	_check(not get_tree().paused, "la partida se reanuda")

	Settings.set_touch_controls(false)
	await _frames(2)
	_check(not main.touch_controls.visible, "los controles táctiles se ocultan")
	_check(not bool(Settings.touch_controls), "el ajuste táctil se guarda en memoria")
	Settings.set_touch_controls(true)
	await _frames(2)
	_check(main.touch_controls.visible, "los controles táctiles se muestran")
	Settings.set_touch_controls(false)
	await _frames(2)

	Settings.set_camera_sensitivity(9.0)
	_check(_nearly(Settings.camera_sensitivity, 2.0), "la sensibilidad se limita al máximo")
	Settings.set_camera_sensitivity(0.1)
	_check(_nearly(Settings.camera_sensitivity, 0.35), "la sensibilidad se limita al mínimo")
	Settings.set_camera_sensitivity(1.0)
	Settings.set_master(0.5)
	Settings.save_settings()
	_check(FileAccess.file_exists(TEST_SETTINGS), "los ajustes se guardan")
	Settings.master = 0.1
	Settings.load_settings()
	_check(_nearly(Settings.master, 0.5), "los ajustes se cargan")
	Settings.set_master(0.9)


func _test_death_and_checkpoint() -> void:
	print("\n[muerte y punto de control]")
	var deaths_before: int = GameState.deaths
	_player.take_damage(9999, null, _player.global_position + Vector3(1, 0, 0))
	await _frames(2)
	_check(_player.dead, "Iria cae al quedarse sin vida")
	_check(GameState.deaths == deaths_before + 1, "la caída se registra")
	await _seconds(2.6)
	_check(not _player.dead, "Iria revive automáticamente")
	_check(_player.health == _player.max_health, "revive con la vida completa")
	_check(_nearly(_player.global_position.x, -21.0, 0.8), "revive en el santuario")
	_check(not _world.is_busy(), "el mundo vuelve a estar disponible")


func _test_boss_and_ending() -> void:
	print("\n[Cripta, jefe y final]")
	await _teleport(Vector3(0, 0.1, -36.0))
	await _seconds(0.6)
	_check(GameState.crypt_entered, "entrar en la Cripta avanza el punto de control")
	_check(GameState.checkpoint == "crypt", "el punto de control es la Cripta")

	await _teleport(Vector3(0, 0.1, -44.0))
	await _frames(4)
	_check(main.story_screen.visible, "la intro del jefe se muestra")
	main.story_screen._skip_story()
	await _frames(4)
	_check(_world._boss_started, "el combate contra La Raíz comienza")
	_check(_world.boss.active, "el jefe se activa")
	_check(main.hud._boss_panel.visible, "la barra del jefe aparece")
	_check(GameState.quest == GameState.QUEST_BOSS, "la misión entra en fase de jefe")

	_world.boss.take_damage(9999, _player)
	await _frames(3)
	_check(_world.boss.dead, "La Raíz cae")
	_check(GameState.boss_defeated, "la victoria queda registrada")
	await _seconds(3.2)
	_check(main.story_screen.visible, "el epílogo se muestra")
	_check(main.story_screen.pages.size() >= 2, "el epílogo tiene páginas")
	main.story_screen._skip_story()
	await _frames(4)
	_check(main.victory_screen.visible, "la pantalla de victoria aparece")
	_check(main.victory_screen._kills_value.text == str(GameState.kills), "las estadísticas de ecos son correctas")
	_check(main.victory_screen._deaths_value.text == str(GameState.deaths), "las estadísticas de caídas son correctas")
	_check(GameState.quest == GameState.QUEST_VICTORY, "la misión termina en victoria")


func _test_save_continue() -> void:
	print("\n[guardado y continuar]")
	var info: Dictionary = SaveSystem.save_info()
	_check(bool(info.get("exists", false)), "el guardado existe")
	_check(not bool(info.get("corrupt", false)), "el checksum del guardado es válido")
	_check(bool(info.get("victory", false)), "el guardado refleja la victoria")
	_check(SaveSystem.load_game(), "el guardado se puede cargar")
	_check(GameState.boss_defeated and GameState.quest == GameState.QUEST_VICTORY, "el estado cargado conserva la victoria")

	main._return_to_title()
	await _frames(3)
	_check(main.title_screen.visible, "se vuelve al título")
	_check(not main.title_screen._continue_button.disabled, "el botón Continuar se habilita")
	main._on_continue()
	await _frames(4)
	_check(main.victory_screen.visible, "Continuar tras la victoria muestra el cierre")

	var backup_path := SaveSystem.save_path + ".bak"
	var save_text := FileAccess.get_file_as_string(SaveSystem.save_path)
	var backup := FileAccess.open(backup_path, FileAccess.WRITE)
	if backup:
		backup.store_string(save_text)
		backup.close()
	var corrupt := FileAccess.open(SaveSystem.save_path, FileAccess.WRITE)
	if corrupt:
		corrupt.store_string("{archivo roto")
		corrupt.close()
	_check(SaveSystem.load_game(), "el respaldo recupera un guardado corrupto")
	SaveSystem.delete_save()


func _test_data_files() -> void:
	print("\n[datos y assets]")
	var dialogues: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogues.json"))
	_check(typeof(dialogues) == TYPE_DICTIONARY, "dialogues.json es válido")
	if typeof(dialogues) == TYPE_DICTIONARY:
		for id in ["maren_intro", "maren_hint", "maren_gate", "maren_victory", "tilo", "eco_liria"]:
			_check((dialogues as Dictionary).has(id), "diálogo presente: " + id)
		for id in (dialogues as Dictionary).keys():
			var entry: Variant = (dialogues as Dictionary)[id]
			if typeof(entry) != TYPE_DICTIONARY:
				_check(false, "diálogo con formato válido: " + str(id))
				continue
			var portrait := str((entry as Dictionary).get("portrait", ""))
			if portrait != "":
				_check(ResourceLoader.exists("res://assets/portraits/%s.png" % portrait),
					"retrato del diálogo: " + portrait)

	var cutscenes: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/cutscenes.json"))
	_check(typeof(cutscenes) == TYPE_DICTIONARY, "cutscenes.json es válido")
	if typeof(cutscenes) == TYPE_DICTIONARY:
		for id in ["prologue", "boss_raiz", "ending_canto"]:
			_check((cutscenes as Dictionary).has(id), "cutscene presente: " + id)
		var page_total := 0
		var voice_total := 0
		for id in (cutscenes as Dictionary).keys():
			var scene: Variant = (cutscenes as Dictionary)[id]
			if typeof(scene) != TYPE_DICTIONARY:
				_check(false, "cutscene con formato válido: " + str(id))
				continue
			var image_path := str((scene as Dictionary).get("image", ""))
			_check(image_path == "" or ResourceLoader.exists(image_path), "arte de la cutscene: " + str(id))
			var music := str((scene as Dictionary).get("music", ""))
			_check(music == "" or ResourceLoader.exists("res://assets/audio/music/%s.wav" % music),
				"música de la cutscene: " + str(id))
			var pages: Variant = (scene as Dictionary).get("pages", [])
			if typeof(pages) != TYPE_ARRAY:
				_check(false, "páginas de la cutscene: " + str(id))
				continue
			for page_value in (pages as Array):
				page_total += 1
				if typeof(page_value) != TYPE_DICTIONARY:
					continue
				var page := page_value as Dictionary
				var portrait := str(page.get("portrait", ""))
				if portrait != "":
					_check(ResourceLoader.exists("res://assets/portraits/%s.png" % portrait),
						"retrato de página: " + portrait)
				var voice := str(page.get("voice", ""))
				if voice != "":
					voice_total += 1
					_check(ResourceLoader.exists(voice), "voz de página: " + voice.get_file())
		_check(page_total >= 9, "las cutscenes suman páginas suficientes")
		_check(voice_total >= 4, "las cutscenes incluyen narración grabada")

	for path in [
		"res://assets/models/characters/character-female-a.glb",
		"res://assets/models/characters/character-orc.glb",
		"res://assets/models/nature/tree_default.glb",
		"res://assets/models/town/roof-high-gable.glb",
		"res://assets/models/dungeon/chest.glb",
		"res://assets/illustrations/prologue.png",
		"res://assets/illustrations/ending_canto.png",
		"res://assets/audio/music/valle.wav",
		"res://assets/audio/music/boss.wav",
		"res://assets/audio/sfx/echo.wav",
		"res://assets/audio/sfx/beacon.wav",
		"res://assets/portraits/maren.png",
	]:
		_check(ResourceLoader.exists(path), "recurso presente: " + path.get_file())
	for sfx in ["attack_1", "attack_2", "hit", "hurt", "death", "dodge", "pulse", "chest",
			"door", "shrine", "save", "quest", "page", "error", "echo", "beacon",
			"boss_roar", "enemy_die", "heal", "projectile"]:
		_check(ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % sfx), "SFX presente: " + sfx)
	for track in ["title", "valle", "dungeon", "boss", "ending"]:
		_check(ResourceLoader.exists("res://assets/audio/music/%s.wav" % track), "música presente: " + track)


func _test_new_game_reset() -> void:
	print("\n[nueva partida]")
	GameState.new_game(12345)
	_check(GameState.quest == GameState.QUEST_TALK, "nueva partida reinicia la misión")
	_check(not GameState.shrine_lit and not GameState.gate_open, "nueva partida reinicia el santuario")
	_check(GameState.kills == 0 and GameState.deaths == 0, "nueva partida reinicia estadísticas")
	_check(GameState.run_seed == 12345, "la semilla se aplica")


func _finish() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS))
	print("\n=== RESULTADO ===")
	print("Comprobaciones: %d · Fallos: %d" % [checks, failures.size()])
	if not failures.is_empty():
		for failure in failures:
			print("  - ", failure)
	if main and is_instance_valid(main):
		main.queue_free()
	await _frames(2)
	LevelKit.clear_cache()
	UIFactory.clear_cache()
	AudioManager.clear_cache()
	await _frames(2)
	if failures.is_empty():
		print("TODO OK\n")
		get_tree().quit(0)
	else:
		print("PRUEBA FALLIDA\n")
		get_tree().quit(1)
