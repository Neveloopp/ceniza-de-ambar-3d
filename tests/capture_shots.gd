extends Node
## Capturas de verificación visual (no forman parte del juego).
## Uso:
##   godot --path . --rendering-driver vulkan --rendering-method mobile \
##     --fixed-fps 60 res://tests/CaptureShots.tscn

const SHOTS_DIR := "res://tests/shots"

var main: Node
var _world: Node
var _player: Node


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS_DIR))
	_run.call_deferred()


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(SHOTS_DIR + "/" + shot_name + ".png")
	print("captura: ", shot_name)


func _run() -> void:
	var packed := load("res://scenes/Main.tscn") as PackedScene
	main = packed.instantiate()
	add_child(main)
	await _frames(45)
	await _shot("01_title")

	main._on_new_game()
	await _frames(8)
	await _shot("02_prologue")
	main.story_screen._skip_story()
	await _frames(90)

	_world = main.world
	_player = _world.player
	await _shot("03_village")

	_player.global_position = _world.MAREN_POS + Vector3(0.4, 0, 2.2)
	_world.camera_rig.yaw = 0.25
	await _frames(45)
	await _shot("04_maren")

	_world.try_interact()
	await _frames(8)
	await _shot("05_dialogue")
	main.dialogue_box._finish("accept")
	await _frames(8)

	_player.global_position = Vector3(-14.2, 0.08, -7.8)
	_world.camera_rig.yaw = PI * 0.5
	await _frames(45)
	await _shot("06_shrine_approach")

	_player.global_position = _world.SHRINE_INTERACT + Vector3(-1.2, 0, 0)
	_world.camera_rig.yaw = PI * 0.5
	await _frames(20)
	_world.try_interact()
	await _frames(50)
	await _shot("07_shrine_lit")

	_player.global_position = Vector3(0.0, 0.08, -27.0)
	_world.camera_rig.yaw = 0.0
	await _frames(45)
	await _shot("08_gate")

	_player.global_position = Vector3(0.0, 0.08, -37.2)
	await _frames(45)
	await _shot("09_crypt")

	_player.global_position = Vector3(0.0, 0.08, -44.0)
	await _frames(5)
	if main.story_screen.visible:
		main.story_screen._skip_story()
	await _frames(60)
	if main.story_screen.visible:
		main.story_screen._skip_story()
		await _frames(30)
	await _shot("10_boss")

	_world.boss.take_damage(9999, _player)
	await _frames(200)
	if main.story_screen.visible:
		await _shot("11_ending")
		main.story_screen._skip_story()
		await _frames(30)
		await _shot("12_victory")

	print("capturas completadas")
	get_tree().quit(0)
