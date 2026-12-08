class_name Robledal3D
extends Node3D
## Robledal 3D: aldea, bosque, santuario, Cripta y arena de La Raíz.
## Construye el nivel con los packs de Kenney y conecta la partida con la UI.

signal cutscene_requested(id: String)
signal ending_requested
signal dialogue_requested(id: String)

const SHRINE_POS := Vector3(-22.0, 0.0, -8.0)
const GATE_POS := Vector3(0.0, 0.0, -34.0)
const ARENA_CENTER := Vector3(0.0, 0.0, -50.0)
const MAREN_POS := Vector3(-3.4, 0.0, 4.3)
const TILO_POS := Vector3(7.6, 0.0, -1.0)
const CAMPFIRE_POS := Vector3(5.2, 0.0, 5.2)
const SHRINE_INTERACT := Vector3(-18.6, 0.0, -8.0)
const ECHO_POS := Vector3(-26.6, 0.0, -5.2)
const GATE_INTERACT := Vector3(0.0, 0.0, -31.8)
const CHEST_POS := Vector3(-18.4, 0.0, -13.6)

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 4
const LAYER_VEGETATION := 32

const ROAD := Color("#65523d")
const PLAZA := Color("#57534a")
const STONE := Color("#4a4640")
const STONE_DARK := Color("#312e2b")
const WOOD := Color("#6b4d33")
const MOSS := Color("#2b3223")
const AMBER := Color("#f0c47c")

var hud: HUD3D
var touch_controls: TouchControls3D
var dialogue_box: DialogueBox3D

var player: Player3D
var camera_rig: CameraRig3D
var boss: Boss3D
var enemies: Array[Enemy3D] = []
var summoned: Array[Enemy3D] = []

var interactables: Array[Dictionary] = []
var used_echoes: Dictionary = {}
var chest_opened := false

var gate_visual: Node3D
var gate_body: StaticBody3D
var gate_marker: Node3D
var shrine_marker: Node3D
var echo_marker: Node3D
var chest_model: Node3D
var shrine_fires: Array[Node3D] = []
var shrine_lights: Array[OmniLight3D] = []
var shrine_beam: MeshInstance3D
var shrine_ring: MeshInstance3D

var _busy := false
var _last_zone := ""
var _boss_intro_played := false
var _boss_started := false
var _victory_sequence := false
var _prompt_timer := 0.0
var _zone_timer := 0.0
var _previous_health := 100
var _rng := RandomNumberGenerator.new()
var _house_blockers: Array[Vector3] = []


func configure(hud_ref: HUD3D, touch_ref: TouchControls3D, dialogue_ref: DialogueBox3D) -> void:
	hud = hud_ref
	touch_controls = touch_ref
	dialogue_box = dialogue_ref


func _ready() -> void:
	GameState.in_game = true
	_rng.seed = GameState.run_seed
	_build_environment()
	_build_ground()
	_build_village()
	_build_forest()
	_build_shrine()
	_build_crypt()
	_spawn_player()
	_build_camera()
	_spawn_enemies()
	_spawn_boss()
	_register_interactables()
	_restore_state()
	AudioManager.play_music("valle", 1.0)
	if hud:
		hud.set_fade_alpha(1.0)
		hud.fade_to(0.0, 1.1)


func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.035, 0.05, 0.13)
	sky_material.sky_horizon_color = Color(0.38, 0.24, 0.18)
	sky_material.ground_bottom_color = Color(0.04, 0.045, 0.035)
	sky_material.ground_horizon_color = Color(0.17, 0.14, 0.11)
	sky_material.sun_angle_max = 10.0
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.92
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.20, 0.16, 0.14)
	environment.fog_light_energy = 0.7
	environment.fog_density = 0.009
	environment.fog_sky_affect = 0.45
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.06
	environment.adjustment_saturation = 1.05
	world_env.environment = environment
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -38.0, 0.0)
	sun.light_color = Color(1.0, 0.79, 0.60)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)


func _build_ground() -> void:
	var ground_mesh := LevelKit.ground(self, Vector2(96, 108), MOSS)
	ground_mesh.position = Vector3(0, 0.0, -20)
	LevelKit.box_collider(self, Vector3(0, -0.6, -20), Vector3(120, 1.2, 140))

	_flat_box(Vector3(0, 0.021, -11.5), Vector3(4.0, 0.04, 45.0), ROAD)
	_flat_box(Vector3(-11.5, 0.022, -8.0), Vector3(17.0, 0.04, 3.2), ROAD)

	var plaza_mesh := MeshInstance3D.new()
	var plaza_cylinder := CylinderMesh.new()
	plaza_cylinder.top_radius = 9.0
	plaza_cylinder.bottom_radius = 9.0
	plaza_cylinder.height = 0.03
	plaza_cylinder.radial_segments = 40
	plaza_cylinder.material = LevelKit.material(PLAZA)
	plaza_mesh.mesh = plaza_cylinder
	plaza_mesh.position = Vector3(0, 0.03, 2.0)
	plaza_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plaza_mesh)

	# Muros invisibles del mapa.
	LevelKit.box_collider(self, Vector3(0, 5, 23), Vector3(100, 10, 1))
	LevelKit.box_collider(self, Vector3(0, 5, -62), Vector3(100, 10, 1))
	LevelKit.box_collider(self, Vector3(-45, 5, -20), Vector3(1, 10, 100))
	LevelKit.box_collider(self, Vector3(45, 5, -20), Vector3(1, 10, 100))


func _build_village() -> void:
	_add_house(Vector3(-11, 0, -1), 0.12, 6.0, 5.0, 3.2, Color("#7a6044"), true)
	_add_house(Vector3(11, 0, -4), -0.18, 5.6, 5.0, 3.0, Color("#6f5942"), true)
	_add_house(Vector3(-12, 0, 10), 0.38, 5.2, 4.6, 2.9, Color("#735c40"), true)
	_add_house(Vector3(12, 0, 9), -0.42, 6.0, 5.0, 3.1, Color("#6a533b"), false)
	_add_fountain()
	_add_campfire()

	_add_lantern(Vector3(2.6, 0, 8.0))
	_add_lantern(Vector3(-2.6, 0, 1.0))
	_add_lantern(Vector3(2.6, 0, -7.0))
	_add_lantern(Vector3(-2.6, 0, -16.0))
	_add_lantern(Vector3(2.6, 0, -25.0))
	_add_lantern(Vector3(-5.2, 0, 7.4))
	_add_lantern(Vector3(5.4, 0, 8.2))

	LevelKit.add_town(self, "stall-red", Vector3(-5.8, 0, 4.7), 0.45, 2.4)
	LevelKit.add_town(self, "stall-green", Vector3(5.6, 0, 1.2), -0.35, 2.4)
	LevelKit.add_town(self, "cart", Vector3(6.4, 0, 7.2), 1.1, 2.2)
	LevelKit.add_dungeon(self, "barrel", Vector3(-4.6, 0, 6.2), 0.4, 2.2)
	LevelKit.add_dungeon(self, "pot", Vector3(-5.3, 0, 2.9), 0.0, 2.0)
	LevelKit.add_nature(self, "log", Vector3(7.8, 0, 4.4), 1.2, 2.0)

	for index in 6:
		var angle := TAU * float(index) / 6.0 + 0.2
		LevelKit.add_town(self, "hedge", Vector3(cos(angle) * 12.0, 0, 2.0 + sin(angle) * 11.0),
			-angle + PI * 0.5, 2.4)

	_add_npc("character-female-c", MAREN_POS, "Maren", Color(1.0, 0.93, 0.82), PI * 0.65)
	_add_npc("character-male-a", TILO_POS, "Tilo", Color(0.84, 0.91, 1.0), -PI * 0.75)

	_add_signpost(Vector3(2.8, 0, -7.0), "CRIPTA  ↑", -0.25)
	_add_signpost(Vector3(-2.8, 0, -7.0), "SANTUARIO  ←", 0.2)
	LevelKit.add_nature(self, "statue_ring", Vector3(0, 0, 2.0), 0.0, 2.2)


func _add_house(position_value: Vector3, rotation_value: float, width: float, depth: float,
		height: float, body_color: Color, lit: bool) -> void:
	var root := Node3D.new()
	root.position = position_value
	root.rotation.y = rotation_value
	add_child(root)
	LevelKit.box_mesh(root, Vector3(0, height * 0.5, 0), Vector3(width, height, depth), body_color)
	var roof := LevelKit.add_town(root, "roof-high-gable", Vector3(0, height - 0.06, 0), 0.0,
		Vector3((width + 1.1) / 1.1, 1.35, (depth + 1.1) / 1.13))
	if roof:
		roof.name = "Roof"
	var beam_color := Color("#3d2c20")
	for corner in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		LevelKit.box_mesh(root, Vector3(corner.x * width * 0.5, height * 0.5, corner.z * depth * 0.5),
			Vector3(0.22, height + 0.15, 0.22), beam_color)
	LevelKit.box_mesh(root, Vector3(0, height - 0.12, 0), Vector3(width + 0.2, 0.22, depth + 0.2), beam_color)
	LevelKit.box_mesh(root, Vector3(0, 1.05, depth * 0.5 + 0.02), Vector3(1.15, 2.1, 0.12), beam_color)
	var window_color := Color("#ffcf82") if lit else Color("#5c5a55")
	var window_emission := Color("#d69a4c") if lit else Color.BLACK
	for side in [-1.0, 1.0]:
		var window := _emissive_box(root, Vector3(side * width * 0.27, height * 0.62, depth * 0.5 + 0.03),
			Vector3(0.95, 0.85, 0.08), window_color, window_emission)
		if window:
			pass
	var step := LevelKit.box_mesh(root, Vector3(0, 0.12, depth * 0.5 + 0.35), Vector3(1.7, 0.24, 0.8), STONE)
	if step:
		pass
	LevelKit.box_collider(root, Vector3(0, height * 0.5, 0), Vector3(width, height, depth))
	_house_blockers.append(Vector3(position_value.x, position_value.z, maxf(width, depth) * 0.75 + 2.2))
	if lit and hud:
		pass


func _emissive_box(parent: Node, position_value: Vector3, size_value: Vector3, color: Color,
		emission: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size_value
	box.material = LevelKit.material(color, emission)
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.position = position_value
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh


func _add_fountain() -> void:
	var root := Node3D.new()
	root.position = Vector3(0, 0, 2.0)
	add_child(root)
	LevelKit.add_town(root, "fountain-round", Vector3.ZERO, 0.0, 2.3)
	var water := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.55
	disc.bottom_radius = 1.55
	disc.height = 0.05
	disc.radial_segments = 28
	var water_material := LevelKit.material(Color(0.32, 0.62, 0.66, 0.85), Color(0.16, 0.42, 0.48), false)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc.material = water_material
	water.mesh = disc
	water.position.y = 0.52
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water)
	LevelKit.glow_orb(root, Vector3(0, 0.72, 0), Color(0.55, 0.9, 0.95), 0.14)
	LevelKit.light(root, Vector3(0, 1.6, 0), Color(0.5, 0.8, 0.9), 6.0, 0.8)
	LevelKit.cylinder_collider(root, Vector3.ZERO, 2.25, 0.9)


func _add_campfire() -> void:
	var root := Node3D.new()
	root.position = CAMPFIRE_POS
	add_child(root)
	LevelKit.add_nature(root, "campfire_stones", Vector3.ZERO, 0.0, 2.8)
	LevelKit.add_nature(root, "campfire_logs", Vector3.ZERO, 0.7, 2.6)
	LevelKit.glow_orb(root, Vector3(0, 0.35, 0), Color(1.0, 0.58, 0.2), 0.22)
	var lamp := LevelKit.light(root, Vector3(0, 1.3, 0), Color(1.0, 0.62, 0.28), 7.5, 1.6)
	LevelKit.flicker(lamp, 1.6, 0.3)


func _add_lantern(position_value: Vector3) -> void:
	var root := Node3D.new()
	root.position = position_value
	add_child(root)
	LevelKit.add_town(root, "lantern", Vector3.ZERO, 0.0, 3.0)
	var lamp := LevelKit.light(root, Vector3(0, 2.6, 0), Color(1.0, 0.72, 0.40), 6.5, 1.15)
	LevelKit.flicker(lamp, 1.15, 0.14)


func _add_npc(character: String, position_value: Vector3, display_name: String,
		tint: Color, rotation_value: float) -> Node3D:
	var root := Node3D.new()
	root.position = position_value
	root.rotation.y = rotation_value
	add_child(root)
	var packed := LevelKit.model(LevelKit.CHAR + character + ".glb")
	if packed:
		var instance := packed.instantiate() as Node3D
		instance.scale = Vector3.ONE * 2.1
		root.add_child(instance)
		for node in instance.find_children("*", "AnimationPlayer", true, false):
			var anim := node as AnimationPlayer
			if anim and anim.has_animation("idle"):
				anim.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
				anim.play("idle")
			break
		for node in instance.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh == null or mesh.mesh == null:
				continue
			for surface in mesh.mesh.get_surface_count():
				var source := mesh.get_active_material(surface)
				if source is StandardMaterial3D:
					var copy := (source as StandardMaterial3D).duplicate() as StandardMaterial3D
					copy.albedo_color = tint
					mesh.set_surface_override_material(surface, copy)
	LevelKit.label(root, display_name, Vector3(0, 2.35, 0), AMBER, 48)
	LevelKit.cylinder_collider(root, Vector3.ZERO, 0.42, 1.7)
	return root


func _add_signpost(position_value: Vector3, text: String, rotation_value: float) -> void:
	var root := Node3D.new()
	root.position = position_value
	root.rotation.y = rotation_value
	add_child(root)
	LevelKit.add_nature(root, "sign", Vector3.ZERO, 0.0, 2.2)
	LevelKit.label(root, text, Vector3(0, 1.45, 0), Color(1.0, 0.84, 0.55), 40)


func _flat_box(position_value: Vector3, size_value: Vector3, color: Color) -> MeshInstance3D:
	var mesh := LevelKit.box_mesh(self, position_value, size_value, color)
	if mesh:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func _build_forest() -> void:
	var tree_variants := [
		["tree_default", 2.5, 3.1], ["tree_default_dark", 2.4, 3.2],
		["tree_oak", 2.4, 3.0], ["tree_oak_dark", 2.3, 3.1],
		["tree_cone", 2.3, 3.0], ["tree_cone_dark", 2.2, 3.2],
		["tree_detailed", 2.2, 2.9], ["tree_fat", 2.4, 3.0],
		["tree_tall", 2.6, 3.2], ["tree_thin", 2.5, 3.2],
		["tree_pineTallA", 2.6, 3.3], ["tree_pineRoundA", 2.4, 3.0],
	]
	for attempt in 230:
		var x := _rng.randf_range(-41.0, 41.0)
		var z := _rng.randf_range(-31.0, 18.0)
		if not _tree_allowed(x, z):
			continue
		var variant: Array = tree_variants[_rng.randi_range(0, tree_variants.size() - 1)]
		var scale_value := _rng.randf_range(float(variant[1]), float(variant[2]))
		_spawn_tree(x, z, scale_value, str(variant[0]))
	for index in 26:
		var angle := TAU * float(index) / 26.0 + _rng.randf_range(-0.08, 0.08)
		var radius := _rng.randf_range(18.0, 38.0)
		var x := cos(angle) * radius
		var z := 2.0 + sin(angle) * radius * 0.9
		if _tree_allowed(x, z):
			_spawn_tree(x, z, _rng.randf_range(2.4, 3.3), "tree_default_dark")

	for attempt in 120:
		var x := _rng.randf_range(-40.0, 40.0)
		var z := _rng.randf_range(-30.0, 17.0)
		if not _cover_allowed(x, z):
			continue
		var cover := ["grass", "grass", "grass_large", "plant_bush", "plant_bushSmall",
			"plant_bushLarge", "flower_purpleA", "flower_redA", "flower_yellowA"]
		var model_id: String = cover[_rng.randi_range(0, cover.size() - 1)]
		LevelKit.add_nature(self, model_id, Vector3(x, 0, z), _rng.randf_range(0, TAU),
			_rng.randf_range(1.4, 2.6))
	for attempt in 34:
		var x := _rng.randf_range(-38.0, 38.0)
		var z := _rng.randf_range(-30.0, 16.0)
		if not _cover_allowed(x, z):
			continue
		var rock_id: String = ["rock_largeA", "rock_smallA", "rock_smallC", "rock_tallA"][_rng.randi_range(0, 3)]
		var scale_value := _rng.randf_range(1.8, 3.6)
		LevelKit.add_nature(self, rock_id, Vector3(x, 0, z), _rng.randf_range(0, TAU), scale_value)
		if rock_id != "rock_smallA" and rock_id != "rock_smallC":
			var body := LevelKit.cylinder_collider(self, Vector3(x, 0, z), 0.5 * scale_value * 0.8, 1.2)
			body.collision_layer = LAYER_VEGETATION
	for attempt in 30:
		var x := _rng.randf_range(-36.0, 30.0)
		var z := _rng.randf_range(-28.0, 14.0)
		if not _cover_allowed(x, z):
			continue
		var prop: String = ["log", "stump_round", "mushroom_red", "mushroom_tanGroup", "log_large"][_rng.randi_range(0, 4)]
		LevelKit.add_nature(self, prop, Vector3(x, 0, z), _rng.randf_range(0, TAU),
			_rng.randf_range(1.5, 2.3))

	_add_fireflies(Vector3(-14, 1.3, -7), 12.0, Color(1.0, 0.78, 0.38), 22)
	_add_fireflies(Vector3(-22, 1.4, -8), 7.0, Color(0.72, 0.9, 1.0), 16)
	_add_fireflies(Vector3(0, 1.2, -28), 9.0, Color(1.0, 0.72, 0.32), 14)


func _tree_allowed(x: float, z: float) -> bool:
	if z < -31.0:
		return false
	if _on_path(x, z):
		return false
	if Vector2(x, z - 2.0).length() < 15.5:
		return false
	if Vector2(x + 22.0, z + 8.0).length() < 8.0:
		return false
	if absf(x) < 10.0 and z < -26.0:
		return false
	for blocker in _house_blockers:
		var offset := Vector2(x - blocker.x, z - blocker.y)
		if offset.length() < blocker.z:
			return false
	return true


func _cover_allowed(x: float, z: float) -> bool:
	if z < -32.0:
		return false
	if _on_path(x, z):
		return false
	if Vector2(x, z - 2.0).length() < 9.2:
		return false
	if Vector2(x + 22.0, z + 8.0).length() < 5.2:
		return false
	if absf(x) < 9.0 and z < -27.0:
		return false
	return true


func _on_path(x: float, z: float) -> bool:
	if absf(x) < 3.1 and z > -34.0 and z < 13.0:
		return true
	if z > -10.2 and z < -5.8 and x > -21.0 and x < -2.0:
		return true
	if Vector2(x, z - 2.0).length() < 8.4:
		return true
	if absf(x) < 3.8 and z <= -33.0 and z > -43.0:
		return true
	return false


func _spawn_tree(x: float, z: float, scale_value: float, model_id: String) -> void:
	var tree := LevelKit.add_nature(self, model_id, Vector3(x, 0, z),
		_rng.randf_range(0, TAU), scale_value)
	if tree:
		tree.name = "Tree"
	var trunk := LevelKit.cylinder_collider(self, Vector3(x, 0, z), 0.28 * scale_value, 2.4 * scale_value)
	trunk.collision_layer = LAYER_VEGETATION


func _add_fireflies(position_value: Vector3, radius: float, color: Color, amount: int) -> void:
	var particles := CPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = 7.0
	particles.preprocess = 4.0
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = radius
	particles.direction = Vector3.UP
	particles.spread = 180.0
	particles.gravity = Vector3.ZERO
	particles.initial_velocity_min = 0.08
	particles.initial_velocity_max = 0.38
	particles.scale_amount_min = 0.4
	particles.scale_amount_max = 1.1
	particles.color = color
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(color.r, color.g, color.b, 0.9)
	quad.material = mat
	particles.mesh = quad
	particles.position = position_value
	add_child(particles)
	particles.emitting = true


func _build_shrine() -> void:
	var root := Node3D.new()
	root.position = SHRINE_POS
	add_child(root)
	var platform := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 5.6
	disc.bottom_radius = 5.9
	disc.height = 0.18
	disc.radial_segments = 36
	disc.material = LevelKit.material(Color("#4c4b40"))
	platform.mesh = disc
	platform.position.y = 0.05
	platform.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(platform)
	var inner := MeshInstance3D.new()
	var inner_disc := CylinderMesh.new()
	inner_disc.top_radius = 3.3
	inner_disc.bottom_radius = 3.3
	inner_disc.height = 0.2
	inner_disc.radial_segments = 32
	inner_disc.material = LevelKit.material(Color("#5a5749"))
	inner.mesh = inner_disc
	inner.position.y = 0.09
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(inner)

	for offset in [Vector3(-3.7, 0, -3.7), Vector3(3.7, 0, -3.7),
			Vector3(-3.7, 0, 3.7), Vector3(3.7, 0, 3.7)]:
		LevelKit.add_nature(root, "statue_column", offset, 0.0, 4.2)
		LevelKit.cylinder_collider(root, offset, 0.62, 4.1)
		LevelKit.glow_orb(root, offset + Vector3(0, 4.35, 0), Color(1.0, 0.72, 0.32), 0.12)
	LevelKit.add_nature(root, "statue_obelisk", Vector3.ZERO, 0.0, 3.4)
	LevelKit.cylinder_collider(root, Vector3.ZERO, 0.95, 3.0)
	shrine_marker = LevelKit.floating_marker(root, Vector3(3.8, 1.5, 0), Color(1.0, 0.78, 0.4))

	for offset in [Vector3(-1.4, 0, -4.6), Vector3(4.4, 0, 3.0)]:
		var fire := Node3D.new()
		fire.position = offset
		root.add_child(fire)
		LevelKit.add_nature(fire, "campfire_stones", Vector3.ZERO, 0.0, 1.8)
		LevelKit.add_nature(fire, "campfire_logs", Vector3.ZERO, 0.0, 1.6)
		var orb := LevelKit.glow_orb(fire, Vector3(0, 0.28, 0), Color(1.0, 0.58, 0.2), 0.2)
		orb.visible = false
		shrine_fires.append(orb)
		var lamp := LevelKit.light(fire, Vector3(0, 1.35, 0), Color(1.0, 0.62, 0.28), 8.0, 1.7)
		lamp.visible = false
		LevelKit.flicker(lamp, 1.7, 0.3)
		shrine_lights.append(lamp)

	shrine_beam = MeshInstance3D.new()
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.55
	beam_mesh.bottom_radius = 0.28
	beam_mesh.height = 15.0
	beam_mesh.radial_segments = 12
	var beam_material := LevelKit.material(Color(1.0, 0.72, 0.35, 0.30),
		Color(0.85, 0.45, 0.12), true)
	beam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mesh.material = beam_material
	shrine_beam.mesh = beam_mesh
	shrine_beam.position = Vector3(0, 7.6, 0)
	shrine_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shrine_beam.visible = false
	root.add_child(shrine_beam)

	shrine_ring = MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 3.9
	ring_mesh.outer_radius = 4.05
	ring_mesh.rings = 40
	ring_mesh.ring_segments = 8
	var ring_mat := LevelKit.material(Color(1.0, 0.68, 0.3, 0.7),
		Color(0.6, 0.28, 0.06), true)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mesh.material = ring_mat
	shrine_ring.mesh = ring_mesh
	shrine_ring.position.y = 0.2
	shrine_ring.visible = false
	root.add_child(shrine_ring)

	echo_marker = LevelKit.floating_marker(root, Vector3(-4.6, 1.3, 2.8), Color(0.72, 0.9, 1.0))
	echo_marker.visible = false

	_add_brazier_world(Vector3(-18.2, 0, -12.8))
	_add_brazier_world(Vector3(-25.8, 0, -12.8))
	LevelKit.light(root, Vector3(0, 3.0, 0), Color(0.62, 0.82, 1.0), 9.0, 0.55)

func _build_crypt() -> void:
	_build_crypt_gate()
	_build_corridor()
	_build_arena()


func _build_crypt_gate() -> void:
	var wall_height := 4.6
	for side in [-1.0, 1.0]:
		var center_x: float = side * 22.3
		var wall := LevelKit.box_mesh(self, Vector3(center_x, wall_height * 0.5, GATE_POS.z),
			Vector3(35.8, wall_height, 1.5), STONE_DARK)
		if wall:
			wall.name = "CryptWall"
		LevelKit.box_collider(self, Vector3(center_x, wall_height * 0.5, GATE_POS.z),
			Vector3(35.8, wall_height, 1.7))
	for x in [-36.0, -28.0, -20.0, -12.0, 12.0, 20.0, 28.0, 36.0]:
		LevelKit.add_dungeon(self, "column", Vector3(x, 0, GATE_POS.z - 0.9), 0.0, 3.4)
		LevelKit.add_dungeon(self, "wall", Vector3(x, 0, GATE_POS.z + 0.2), 0.0, 3.2)
	for side in [-1.0, 1.0]:
		LevelKit.box_mesh(self, Vector3(side * 3.35, 2.7, GATE_POS.z), Vector3(2.0, 5.4, 2.6), STONE)
		LevelKit.cylinder_collider(self, Vector3(side * 3.35, 0, GATE_POS.z), 1.2, 5.0)
		LevelKit.add_dungeon(self, "banner", Vector3(side * 3.35, 3.1, GATE_POS.z + 1.35),
			PI, 2.2)
		LevelKit.glow_orb(self, Vector3(side * 3.35, 4.6, GATE_POS.z + 1.2),
			Color(1.0, 0.55, 0.22), 0.16)

	gate_visual = Node3D.new()
	gate_visual.position = Vector3(0, 0, GATE_POS.z)
	add_child(gate_visual)
	var iron := Color("#2d2a2b")
	for index in 7:
		var bar_x := -1.8 + float(index) * 0.6
		LevelKit.box_mesh(gate_visual, Vector3(bar_x, 2.2, 0), Vector3(0.16, 4.2, 0.16), iron)
	for row in 3:
		LevelKit.box_mesh(gate_visual, Vector3(0, 0.6 + row * 1.4, 0), Vector3(4.2, 0.18, 0.2), iron)
	LevelKit.glow_orb(gate_visual, Vector3(0, 2.2, 0.25), Color(1.0, 0.5, 0.2), 0.12)
	gate_body = LevelKit.box_collider(self, Vector3(0, 2.1, GATE_POS.z), Vector3(4.3, 4.2, 0.7))
	gate_marker = LevelKit.floating_marker(self, Vector3(0, 1.5, GATE_POS.z + 2.1),
		Color(1.0, 0.66, 0.3))
	LevelKit.light(self, Vector3(0, 3.1, GATE_POS.z + 1.6), Color(1.0, 0.52, 0.22), 7.0, 0.9)


func _build_corridor() -> void:
	_flat_box(Vector3(0, 0.035, -38.3), Vector3(6.0, 0.06, 9.4), Color("#3b3833"))
	for side in [-1.0, 1.0]:
		var wall := LevelKit.box_mesh(self, Vector3(side * 3.3, 2.2, -38.3),
			Vector3(0.6, 4.4, 9.4), STONE_DARK)
		if wall:
			wall.name = "CorridorWall"
		LevelKit.box_collider(self, Vector3(side * 3.3, 2.2, -38.3), Vector3(0.6, 4.4, 9.4))
		for z in [-36.0, -39.0, -41.0]:
			_add_torch(Vector3(side * 2.95, 2.2, z))
		for z in [-34.9, -36.7, -38.5, -40.3]:
			LevelKit.add_dungeon(self, "wall", Vector3(side * 3.55, 0, z), PI * 0.5, 2.1)
	_flat_box(Vector3(0, 0.038, -35.1), Vector3(6.4, 0.06, 2.4), Color("#3b3833"))


func _build_arena() -> void:
	_flat_box(Vector3(0, 0.04, ARENA_CENTER.z), Vector3(24.0, 0.07, 16.0), Color("#37332f"))
	var ritual := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 5.6
	ring_mesh.outer_radius = 5.85
	ring_mesh.rings = 48
	ring_mesh.ring_segments = 8
	var ring_material := LevelKit.material(Color(0.9, 0.32, 0.12, 0.55),
		Color(0.5, 0.12, 0.02), true)
	ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mesh.material = ring_material
	ritual.mesh = ring_mesh
	ritual.position = Vector3(ARENA_CENTER.x, 0.1, ARENA_CENTER.z)
	ritual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ritual)
	var glow := LevelKit.light(self, Vector3(0, 5.0, ARENA_CENTER.z),
		Color(1.0, 0.42, 0.18), 22.0, 1.1)
	if glow:
		glow.name = "ArenaGlow"

	for side in [-1.0, 1.0]:
		var side_wall := LevelKit.box_mesh(self, Vector3(side * 12.0, 2.6, ARENA_CENTER.z),
			Vector3(0.9, 5.2, 16.4), STONE_DARK)
		if side_wall:
			side_wall.name = "ArenaWall"
		LevelKit.box_collider(self, Vector3(side * 12.0, 2.6, ARENA_CENTER.z),
			Vector3(0.9, 5.2, 16.4))
	for side in [-1.0, 1.0]:
		var south_wall := LevelKit.box_mesh(self, Vector3(side * 7.4, 2.6, -42.0),
			Vector3(9.2, 5.2, 0.9), STONE_DARK)
		if south_wall:
			south_wall.name = "ArenaSouthWall"
		LevelKit.box_collider(self, Vector3(side * 7.4, 2.6, -42.0), Vector3(9.2, 5.2, 0.9))
	var north_wall := LevelKit.box_mesh(self, Vector3(0, 2.6, -58.0), Vector3(24.9, 5.2, 0.9), STONE_DARK)
	if north_wall:
		north_wall.name = "ArenaNorthWall"
	LevelKit.box_collider(self, Vector3(0, 2.6, -58.0), Vector3(24.9, 5.2, 0.9))

	for x in [-10.0, -5.0, 5.0, 10.0]:
		LevelKit.add_dungeon(self, "wall", Vector3(x, 0, -42.35), PI, 3.0)
	for z in [-44.0, -48.0, -52.0, -56.0]:
		for side in [-1.0, 1.0]:
			LevelKit.add_dungeon(self, "wall", Vector3(side * 12.25, 0, z), -PI * 0.5, 3.0)
	for point in [Vector3(-8.4, 0, -44.6), Vector3(8.4, 0, -44.6),
			Vector3(-8.4, 0, -55.4), Vector3(8.4, 0, -55.4)]:
		LevelKit.add_dungeon(self, "column", point, 0.0, 3.8)
		LevelKit.cylinder_collider(self, point, 0.72, 4.0)
		_add_torch(point + Vector3(0, 2.7, 0))
	_add_root_throne(Vector3(0, 0, -57.2))
	for point in [Vector3(-6.0, 0, -45.5), Vector3(6.0, 0, -45.5)]:
		_add_brazier_world(point)
	LevelKit.add_dungeon(self, "rocks", Vector3(9.6, 0, -51.0), 1.2, 3.0)
	LevelKit.add_dungeon(self, "rocks", Vector3(-9.4, 0, -48.2), 2.4, 2.8)
	LevelKit.add_dungeon(self, "rocks", Vector3(8.8, 0, -56.2), 0.4, 2.5)
	LevelKit.add_dungeon(self, "pot", Vector3(-10.2, 0, -43.8), 0.0, 2.2)
	LevelKit.add_dungeon(self, "barrel", Vector3(10.2, 0, -43.5), 0.0, 2.2)
	LevelKit.add_dungeon(self, "floor-detail", Vector3(-2.0, 0.08, -47.0), 0.0, 3.0)
	LevelKit.add_dungeon(self, "floor-detail", Vector3(2.2, 0.08, -53.0), 1.0, 3.0)
	for z in [-44.0, -50.0, -56.0]:
		LevelKit.add_dungeon(self, "banner", Vector3(0, 3.6, z), 0.0, 3.0)


func _add_root_throne(position_value: Vector3) -> void:
	var root := Node3D.new()
	root.position = position_value
	add_child(root)
	var bark := LevelKit.material(Color("#33281c"), Color(0.02, 0.01, 0.0))
	for index in 5:
		var angle := -PI * 0.5 + (float(index) - 2.0) * 0.34
		var trunk := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.35
		cylinder.bottom_radius = 0.7
		cylinder.height = 3.8 + float(index % 3) * 0.7
		cylinder.radial_segments = 7
		cylinder.material = bark
		trunk.mesh = cylinder
		trunk.position = Vector3(cos(angle) * 1.4, cylinder.height * 0.5, 0)
		trunk.rotation.z = (float(index) - 2.0) * 0.16
		trunk.rotation.x = -0.12
		root.add_child(trunk)
	for side in [-1.0, 1.0]:
		var branch := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.45
		cone.height = 2.4
		cone.radial_segments = 6
		cone.material = bark
		branch.mesh = cone
		branch.position = Vector3(side * 1.9, 2.6, 0.3)
		branch.rotation.z = -side * 0.7
		root.add_child(branch)
	LevelKit.glow_orb(root, Vector3(0, 2.2, 0.4), Color(1.0, 0.42, 0.16), 0.3)
	LevelKit.light(root, Vector3(0, 2.4, 0.8), Color(1.0, 0.38, 0.16), 9.0, 1.4)


func _add_torch(position_value: Vector3) -> void:
	var root := Node3D.new()
	root.position = position_value
	add_child(root)
	LevelKit.add_dungeon(root, "wood-structure", Vector3(0, -0.9, 0), 0.0, 1.2)
	LevelKit.glow_orb(root, Vector3(0, 0.15, 0), Color(1.0, 0.58, 0.22), 0.18)
	var lamp := LevelKit.light(root, Vector3(0, 0.3, 0), Color(1.0, 0.58, 0.24), 6.5, 1.5)
	LevelKit.flicker(lamp, 1.5, 0.28)


func _add_brazier_world(position_value: Vector3) -> void:
	var root := Node3D.new()
	root.position = position_value
	add_child(root)
	LevelKit.add_nature(root, "campfire_stones", Vector3.ZERO, 0.0, 2.2)
	LevelKit.add_nature(root, "campfire_logs", Vector3.ZERO, 0.0, 2.0)
	LevelKit.glow_orb(root, Vector3(0, 0.35, 0), Color(1.0, 0.52, 0.18), 0.24)
	var lamp := LevelKit.light(root, Vector3(0, 1.4, 0), Color(1.0, 0.55, 0.22), 8.0, 1.5)
	LevelKit.flicker(lamp, 1.5, 0.32)

func _spawn_player() -> void:
	player = Player3D.new()
	player.position = GameState.checkpoint_position()
	add_child(player)
	player.touch_controls = touch_controls if Settings.touch_controls else null
	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)
	_previous_health = player.health


func _build_camera() -> void:
	camera_rig = CameraRig3D.new()
	camera_rig.name = "CameraRig"
	camera_rig.add_to_group("camera_rig")
	add_child(camera_rig)
	player.set_camera_rig(camera_rig)


func _spawn_enemies() -> void:
	_spawn_enemy("character-raider", "Eco de la Senda", Vector3(-7.5, 0, -13.5),
		52, 2.1, Color(1.0, 0.84, 0.68), 2.8, 10)
	_spawn_enemy("character-zombie", "Eco Devorado", Vector3(-16.5, 0, -3.5),
		46, 2.0, Color(0.72, 0.86, 0.68), 2.4, 9)
	_spawn_enemy("character-knight", "Eco de Piedra", Vector3(-27.5, 0, -14.5),
		68, 2.15, Color(0.72, 0.82, 1.0), 2.3, 13)
	_spawn_enemy("character-zombie", "Eco Errante", Vector3(4.5, 0, -21.0),
		52, 2.05, Color(0.76, 0.88, 0.7), 2.6, 10)
	_spawn_enemy("character-raider", "Eco del Umbral", Vector3(-5.5, 0, -29.0),
		58, 2.1, Color(1.0, 0.8, 0.66), 2.9, 11)
	_spawn_enemy("character-zombie", "Eco de la Noche", Vector3(9.5, 0, -18.0),
		46, 2.0, Color(0.7, 0.84, 0.68), 2.4, 9)


func _spawn_enemy(model: String, title: String, position_value: Vector3, hp: int,
		scale_value: float, tint: Color, speed: float, damage: int) -> Enemy3D:
	var enemy := Enemy3D.new()
	enemy.setup_character(model, title, hp, scale_value, tint)
	enemy.position = position_value
	enemy.move_speed = speed
	enemy.attack_damage = damage
	add_child(enemy)
	enemy.target = player
	enemy.died.connect(_on_enemy_died)
	enemies.append(enemy)
	return enemy


func _spawn_boss() -> void:
	boss = Boss3D.new()
	boss.position = ARENA_CENTER
	boss.rotation.y = PI
	add_child(boss)
	boss.health_changed.connect(_on_boss_health_changed)
	boss.defeated.connect(_on_boss_defeated)
	boss.summon_requested.connect(_on_boss_summon_requested)


func _register_interactables() -> void:
	_add_interactable("maren", "Hablar con Maren", MAREN_POS, 2.9, Callable(self, "_talk_maren"))
	_add_interactable("tilo", "Hablar con Tilo", TILO_POS, 2.7, Callable(self, "_talk_tilo"))
	_add_interactable("campfire", "Descansar junto al fuego", CAMPFIRE_POS, 2.8,
		Callable(self, "_rest_campfire"))
	_add_interactable("shrine", "Despertar la brasa", SHRINE_INTERACT, 3.2,
		Callable(self, "_interact_shrine"), shrine_marker)
	_add_interactable("echo_liria", "Escuchar el eco de Liria", ECHO_POS, 2.4,
		Callable(self, "_talk_echo_liria"), echo_marker)
	_add_interactable("gate", "Abrir la puerta de la Cripta", GATE_INTERACT, 3.1,
		Callable(self, "_interact_gate"), gate_marker)
	var chest_marker := LevelKit.floating_marker(self, CHEST_POS + Vector3(0, 1.1, 0),
		Color(1.0, 0.72, 0.32))
	_add_interactable("chest", "Abrir el cofre del guardián", CHEST_POS, 2.5,
		Callable(self, "_open_chest"), chest_marker)
	_add_interactable("lore_bridge", "Escuchar un eco antiguo", Vector3(-9.5, 0, -6.1), 2.2,
		Callable(self, "_lore_bridge"), _add_echo(Vector3(-9.5, 0, -6.1)))
	_add_interactable("lore_gate", "Escuchar un eco antiguo", Vector3(3.4, 0, -29.8), 2.2,
		Callable(self, "_lore_gate"), _add_echo(Vector3(3.4, 0, -29.8)))
	_build_chest()


func _add_interactable(id: String, label: String, position_value: Vector3, radius: float,
		action: Callable, marker: Node3D = null) -> void:
	interactables.append({
		"id": id,
		"label": label,
		"position": position_value,
		"radius": radius,
		"action": action,
		"marker": marker,
	})


func _add_echo(position_value: Vector3) -> Node3D:
	var marker := LevelKit.floating_marker(self, position_value + Vector3(0, 0.85, 0),
		Color(0.75, 0.92, 1.0))
	return marker


func _build_chest() -> void:
	chest_model = LevelKit.add_dungeon(self, "chest", CHEST_POS, 0.55, 2.8)
	if chest_model:
		LevelKit.glow_orb(chest_model, Vector3(0, 0.5, 0), Color(1.0, 0.7, 0.3), 0.1)
	LevelKit.cylinder_collider(self, CHEST_POS, 0.7, 1.0)

func _talk_maren() -> void:
	_request_dialogue(_maren_dialogue_id())


func _talk_tilo() -> void:
	_request_dialogue("tilo")


func _talk_echo_liria() -> void:
	_request_dialogue("eco_liria")


func _maren_dialogue_id() -> String:
	match GameState.quest:
		GameState.QUEST_VICTORY:
			return "maren_victory"
		GameState.QUEST_CRYPT, GameState.QUEST_BOSS:
			return "maren_gate"
		GameState.QUEST_SHRINE:
			return "maren_hint"
		_:
			return "maren_intro"


func _request_dialogue(id: String) -> void:
	if _busy or player == null or player.dead:
		return
	if dialogue_box == null:
		return
	_busy = true
	player.set_controls_enabled(false)
	player.velocity = Vector3.ZERO
	_set_prompt("")
	if hud:
		hud.set_dialogue_mode(true)
	dialogue_requested.emit(id)


func on_dialogue_finished(id: String, action: String) -> void:
	_busy = false
	if player and is_instance_valid(player):
		player.set_controls_enabled(true)
	if hud:
		hud.set_dialogue_mode(false)
	if id == "maren_intro" and action == "accept":
		GameState.accept_maren_quest()
		AudioManager.play_sfx("quest", -4.0)
		SaveSystem.save_game(true)
	_update_prompt()


func _interact_shrine() -> void:
	if not GameState.shrine_lit:
		GameState.activate_shrine()
		_set_shrine_lit(true, true)
		_open_gate(true)
		if player:
			player.heal_full()
		if hud:
			hud.set_pulse_visible(true)
			hud.notify("La brasa despierta. El Pulso de Eco está disponible.", 4.0)
		if touch_controls:
			touch_controls.set_pulse_unlocked(true)
		AudioManager.play_sfx("shrine", -2.0)
		AudioManager.play_sfx("beacon", -8.0)
		Fx3D.ring(self, SHRINE_POS + Vector3(0, 0.4, 0), Color(1.0, 0.7, 0.3), 9.0, 1.0)
		Fx3D.burst(self, SHRINE_POS + Vector3(0, 1.6, 0), Color(1.0, 0.72, 0.32), 32, 0.3)
		if camera_rig:
			camera_rig.add_trauma(0.45)
		SaveSystem.save_game(true)
	else:
		player.heal_full()
		GameState.checkpoint = "shrine"
		SaveSystem.save_game(true)
		if hud:
			hud.notify("La brasa te reconoce. Descansas y recuperas fuerzas.", 3.2)
		AudioManager.play_sfx("save", -10.0)


func _interact_gate() -> void:
	if GameState.gate_open:
		if hud:
			hud.notify("La puerta ya está abierta.", 2.2)
		return
	if hud:
		hud.notify("La puerta está sellada. Despierta la brasa del santuario.", 3.8)
	AudioManager.play_sfx("error", -10.0)


func _rest_campfire() -> void:
	if player == null:
		return
	player.heal_full()
	SaveSystem.save_game()
	if hud:
		hud.notify("El fuego de Robledal te devuelve el aliento.", 3.0)
	Fx3D.burst(self, CAMPFIRE_POS + Vector3(0, 0.6, 0), Color(1.0, 0.66, 0.28), 16, 0.22)


func _open_chest() -> void:
	if chest_opened:
		return
	chest_opened = true
	if chest_model and is_instance_valid(chest_model):
		chest_model.visible = false
	_hide_interactable_marker("chest")
	if player:
		player.heal(20)
	AudioManager.play_sfx("chest", -3.0)
	Fx3D.burst(self, CHEST_POS + Vector3(0, 0.8, 0), Color(1.0, 0.76, 0.34), 20, 0.22)
	_notify("Dentro hay una página del mapa de Ren y un frasco de ámbar. Recuperas 20 de vida.", 4.2)


func _lore_bridge() -> void:
	if used_echoes.has("lore_bridge"):
		return
	used_echoes["lore_bridge"] = true
	_hide_interactable_marker("lore_bridge")
	AudioManager.play_sfx("echo", -7.0)
	Fx3D.ring(self, Vector3(-9.5, 0.4, -6.1), Color(0.7, 0.9, 1.0), 3.2, 0.7)
	_notify("«El primer faro no se encendió con fuego, sino con una promesa dicha en voz baja.»", 5.0)


func _lore_gate() -> void:
	if used_echoes.has("lore_gate"):
		return
	used_echoes["lore_gate"] = true
	_hide_interactable_marker("lore_gate")
	AudioManager.play_sfx("echo", -7.0)
	Fx3D.ring(self, Vector3(3.4, 0.4, -29.8), Color(0.7, 0.9, 1.0), 3.2, 0.7)
	_notify("«La Raíz no guarda tesoros. Guarda el recuerdo de cuando el valle era solo un bosque.»", 5.0)


func _hide_interactable_marker(id: String) -> void:
	for entry in interactables:
		if str(entry.get("id", "")) == id:
			var marker: Variant = entry.get("marker")
			if marker is Node3D and is_instance_valid(marker):
				(marker as Node3D).visible = false


func _update_prompt() -> void:
	if hud == null or player == null or _busy or player.dead or _victory_sequence:
		_set_prompt("")
		return
	var nearest := _nearest_interactable()
	if nearest.is_empty():
		hud.hide_prompt()
	else:
		_set_prompt(_interactable_label(nearest))


func _nearest_interactable() -> Dictionary:
	var best: Dictionary = {}
	var best_distance := 9999.0
	var player_position := player.global_position
	for entry in interactables:
		if not _interactable_available(entry):
			continue
		var point: Vector3 = entry["position"]
		var offset := point - player_position
		offset.y = 0.0
		var distance := offset.length()
		var radius := float(entry["radius"])
		if distance <= radius and distance < best_distance:
			best = entry
			best_distance = distance
	return best


func _interactable_available(entry: Dictionary) -> bool:
	var id := str(entry.get("id", ""))
	match id:
		"gate":
			return not GameState.gate_open
		"echo_liria":
			return GameState.shrine_lit
		"chest":
			return not chest_opened
		"lore_bridge", "lore_gate":
			return not used_echoes.has(id)
	return true


func _interactable_label(entry: Dictionary) -> String:
	var id := str(entry.get("id", ""))
	match id:
		"shrine":
			return "Despertar la brasa" if not GameState.shrine_lit else "Descansar en la brasa"
		"gate":
			return "Abrir la puerta de la Cripta" if not GameState.gate_open else "Cruzar la puerta"
	return str(entry.get("label", "Interactuar"))


func try_interact() -> bool:
	if _busy or player == null or player.dead or _victory_sequence:
		return false
	if hud and hud.is_visible_in_tree() == false:
		return false
	var entry := _nearest_interactable()
	if entry.is_empty():
		return false
	var action: Callable = entry["action"]
	if action.is_valid():
		action.call()
		return true
	return false


func _set_prompt(text: String) -> void:
	if hud == null:
		return
	if text.is_empty():
		hud.hide_prompt()
	else:
		hud.set_prompt(text)


func _notify(text: String, duration: float = 3.4) -> void:
	if hud:
		hud.notify(text, duration)

func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_prompt_timer -= delta
	if _prompt_timer <= 0.0:
		_prompt_timer = 0.14
		_update_prompt()
	if GameState.pulse_unlocked and hud:
		hud.set_pulse_ratio(player.get_pulse_ratio())
	_zone_timer -= delta
	if _zone_timer <= 0.0:
		_zone_timer = 0.35
		_update_zone()
	if _busy or _victory_sequence or player.dead:
		return
	if GameState.gate_open and not GameState.crypt_entered and player.global_position.z < -35.2:
		GameState.mark_crypt_entered()
		SaveSystem.save_game(true)
		AudioManager.play_sfx("door", -8.0)
		_notify("Has cruzado la puerta. La Cripta reconoce tu pulso.", 3.2)
	if GameState.crypt_entered and not _boss_started and not GameState.boss_defeated:
		if player.global_position.z < -43.2 and boss and not boss.dead:
			if _boss_intro_played:
				begin_boss()
			else:
				_boss_intro_played = true
				_busy = true
				player.set_controls_enabled(false)
				_set_prompt("")
				cutscene_requested.emit("boss_raiz")


func _update_zone() -> void:
	if player == null:
		return
	var position_value := player.global_position
	var zone := "village"
	if position_value.z < -42.5:
		zone = "arena"
	elif position_value.z < -33.5:
		zone = "crypt"
	elif position_value.x < -14.0 and position_value.z > -25.0:
		zone = "shrine"
	if zone == _last_zone:
		return
	_last_zone = zone
	match zone:
		"shrine":
			_show_location("Santuario de la Brasa", "Bajo los robles viejos")
			if not _boss_started:
				AudioManager.play_music("valle", 0.6)
		"crypt":
			_show_location("Cripta de las Raíces", "El sueño tiene hambre")
			if not _boss_started:
				AudioManager.play_music("dungeon", 0.9)
		"arena":
			_show_location("Cámara de la Raíz", "No entregues tu voz")
			if not _boss_started:
				AudioManager.play_music("dungeon", 0.9)
		_:
			_show_location("Robledal", "El último faro")
			if not _boss_started:
				AudioManager.play_music("valle", 0.8)


func _show_location(title: String, subtitle: String) -> void:
	if hud:
		hud.show_location(title, subtitle)


func begin_boss() -> void:
	if boss == null or not is_instance_valid(boss) or boss.dead or GameState.boss_defeated:
		return
	if _boss_started:
		return
	_boss_started = true
	_busy = false
	if player:
		player.set_controls_enabled(true)
	GameState.start_boss()
	if hud:
		hud.show_boss("La Raíz que Sueña", boss.health, boss.max_health)
	AudioManager.play_music("boss", 1.0)
	boss.activate(player)


func _on_boss_health_changed(current: int, maximum: int, phase: int) -> void:
	if hud:
		hud.update_boss(current, maximum, phase)


func _on_boss_summon_requested(count: int) -> void:
	if boss == null or boss.dead:
		return
	for index in count:
		var angle := TAU * (float(index) / float(maxi(1, count))) + _rng.randf_range(-0.3, 0.3)
		var spawn_position := ARENA_CENTER + Vector3(cos(angle) * 6.2, 0, sin(angle) * 5.2)
		var minion := _spawn_enemy("character-zombie", "Eco de la Raíz", spawn_position,
			30, 1.75, Color(0.58, 0.82, 0.42), 3.2, 8)
		minion.attack_range = 1.8
		summoned.append(minion)
		Fx3D.burst(self, spawn_position + Vector3(0, 1.0, 0),
			Color(0.55, 0.8, 0.32), 16, 0.2)


func _on_boss_defeated(_defeated_boss: Boss3D) -> void:
	if _victory_sequence:
		return
	_victory_sequence = true
	_busy = true
	if player:
		player.set_controls_enabled(false)
	if hud:
		hud.hide_boss()
		hud.notify("La Raíz vuelve a soñar sin hambre. El valle recuerda.", 4.5)
	GameState.mark_boss_defeated()
	SaveSystem.save_game(true)
	for node in enemies:
		if is_instance_valid(node):
			node.active = false
			node.target = null
	AudioManager.play_sfx("boss_roar", -6.0)
	await get_tree().create_timer(2.5).timeout
	if not is_inside_tree():
		return
	ending_requested.emit()


func _on_enemy_died(_enemy: Enemy3D) -> void:
	pass


func _on_player_health_changed(current: int, _maximum: int) -> void:
	if current < _previous_health:
		if hud:
			hud.flash_damage()
		Settings.vibrate(45)
		if camera_rig:
			camera_rig.add_trauma(0.2)
	_previous_health = current


func _on_player_died() -> void:
	if _victory_sequence:
		return
	_busy = true
	GameState.register_death()
	if hud:
		hud.fade_to(0.9, 0.65)
		hud.hide_prompt()
	AudioManager.play_sfx("death", -2.0)
	await get_tree().create_timer(1.45).timeout
	if not is_inside_tree():
		return
	if boss and is_instance_valid(boss) and boss.active and not boss.dead and not GameState.boss_defeated:
		boss.reset_encounter(ARENA_CENTER)
		_boss_started = false
		if hud:
			hud.hide_boss()
		for minion in summoned:
			if is_instance_valid(minion):
				minion.queue_free()
		summoned.clear()
	if player == null or not is_instance_valid(player):
		return
	player.revive(GameState.checkpoint_position())
	if camera_rig:
		camera_rig.snap_to_target()
	await get_tree().create_timer(0.25).timeout
	if hud:
		hud.fade_to(0.0, 0.7)
		hud.notify("La brasa te devuelve al último refugio.", 3.2)
	_busy = false


func _set_shrine_lit(lit: bool, animate: bool) -> void:
	for fire in shrine_fires:
		if is_instance_valid(fire):
			fire.visible = lit
	for lamp in shrine_lights:
		if is_instance_valid(lamp):
			lamp.visible = lit
	if shrine_beam:
		shrine_beam.visible = lit
		if lit:
			var beam_tween := shrine_beam.create_tween().set_loops()
			beam_tween.tween_property(shrine_beam, "scale", Vector3(1.08, 1.0, 1.08), 2.6) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			beam_tween.tween_property(shrine_beam, "scale", Vector3.ONE, 2.6) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if shrine_ring:
		shrine_ring.visible = lit
	if echo_marker:
		echo_marker.visible = lit
	if animate and lit:
		AudioManager.play_sfx("shrine", -4.0)


func _open_gate(animate: bool) -> void:
	if gate_marker and is_instance_valid(gate_marker):
		gate_marker.visible = false
	if gate_body and is_instance_valid(gate_body):
		gate_body.collision_layer = 0
		gate_body.collision_mask = 0
		gate_body.queue_free()
		gate_body = null
	if gate_visual == null or not is_instance_valid(gate_visual):
		return
	if animate:
		AudioManager.play_sfx("door", -2.0)
		Fx3D.burst(self, GATE_POS + Vector3(0, 0.5, 0), Color(0.7, 0.55, 0.3), 18, 0.22)
		var tween := gate_visual.create_tween()
		tween.tween_property(gate_visual, "position:y", 4.7, 1.5) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	else:
		gate_visual.visible = false


func _restore_state() -> void:
	if GameState.shrine_lit:
		_set_shrine_lit(true, false)
	if GameState.gate_open:
		_open_gate(false)
	if hud:
		hud.set_objective(GameState.objective_text())
		hud.set_pulse_visible(GameState.pulse_unlocked)
		hud.hide_boss()
		hud.set_dialogue_mode(false)
	if touch_controls:
		touch_controls.set_pulse_unlocked(GameState.pulse_unlocked)
	if gate_marker and is_instance_valid(gate_marker):
		gate_marker.visible = not GameState.gate_open
	if echo_marker:
		echo_marker.visible = GameState.shrine_lit
	if GameState.checkpoint == "crypt":
		AudioManager.play_music("dungeon", 0.8)
	_update_zone()


func is_busy() -> bool:
	return _busy or _victory_sequence or (player != null and player.dead)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event.is_action_pressed("interact"):
		if try_interact():
			get_viewport().set_input_as_handled()

