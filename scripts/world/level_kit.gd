class_name LevelKit
extends RefCounted
## Utilidades para montar el nivel con los packs modulares de Kenney.

const ROOT := "res://assets/models/"
const CHAR := ROOT + "characters/"
const NATURE := ROOT + "nature/"
const DUNGEON := ROOT + "dungeon/"
const TOWN := ROOT + "town/"

static var _cache: Dictionary = {}


static func model_path(kind: String, id: String) -> String:
	match kind:
		"characters":
			return CHAR + id + ".glb"
		"nature":
			return NATURE + id + ".glb"
		"dungeon":
			return DUNGEON + id + ".glb"
		"town":
			return TOWN + id + ".glb"
	return ""


static func model(path: String) -> PackedScene:
	if _cache.has(path):
		return _cache[path]
	if not ResourceLoader.exists(path):
		push_warning("[LevelKit] Modelo no encontrado: %s" % path)
		return null
	var scene: PackedScene = load(path)
	_cache[path] = scene
	return scene


static func add_model(parent: Node, path: String, position: Vector3,
		rotation_y: float = 0.0, scale_value: Variant = 1.0) -> Node3D:
	var packed := model(path)
	if packed == null:
		return null
	var instance := packed.instantiate() as Node3D
	if instance == null:
		return null
	instance.position = position
	instance.rotation.y = rotation_y
	if scale_value is Vector3:
		instance.scale = scale_value as Vector3
	else:
		instance.scale = Vector3.ONE * float(scale_value)
	parent.add_child(instance)
	return instance


static func add_nature(parent: Node, id: String, position: Vector3,
		rotation_y: float = 0.0, scale_value: Variant = 1.0) -> Node3D:
	return add_model(parent, NATURE + id + ".glb", position, rotation_y, scale_value)


static func add_town(parent: Node, id: String, position: Vector3,
		rotation_y: float = 0.0, scale_value: Variant = 1.0) -> Node3D:
	return add_model(parent, TOWN + id + ".glb", position, rotation_y, scale_value)


static func add_dungeon(parent: Node, id: String, position: Vector3,
		rotation_y: float = 0.0, scale_value: Variant = 1.0) -> Node3D:
	return add_model(parent, DUNGEON + id + ".glb", position, rotation_y, scale_value)


static func box_collider(parent: Node, position: Vector3, size: Vector3,
		rotation_y: float = 0.0, one_way: bool = false) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = position
	body.rotation.y = rotation_y
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	if one_way:
		shape.one_way_collision = true
	body.add_child(shape)
	parent.add_child(body)
	return body


static func cylinder_collider(parent: Node, position: Vector3, radius: float,
		height: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = position + Vector3(0, height * 0.5, 0)
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = height
	shape.shape = cylinder
	body.add_child(shape)
	parent.add_child(body)
	return body


static func ground(parent: Node, size: Vector2, color: Color, y: float = 0.0) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size
	plane.subdivide_width = 4
	plane.subdivide_depth = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.metallic = 0.0
	plane.material = mat
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	mesh.position.y = y
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh


static func material(color: Color, emission: Color = Color.BLACK, unshaded: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if emission != Color.BLACK:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = 1.2
	return mat


static func box_mesh(parent: Node, position: Vector3, size: Vector3, color: Color,
		rotation_y: float = 0.0, unshaded: bool = false) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	box.material = material(color, Color.BLACK, unshaded)
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.position = position
	mesh.rotation.y = rotation_y
	parent.add_child(mesh)
	return mesh


static func glow_orb(parent: Node, position: Vector3, color: Color, radius: float = 0.18) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	var mat := material(color, color, true)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.9)
	sphere.material = mat
	var mesh := MeshInstance3D.new()
	mesh.mesh = sphere
	mesh.position = position
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh


static func light(parent: Node, position: Vector3, color: Color, range_value: float = 7.0,
		energy: float = 1.4) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = position
	lamp.light_color = color
	lamp.omni_range = range_value
	lamp.light_energy = energy
	lamp.shadow_enabled = false
	parent.add_child(lamp)
	return lamp


static func flicker(lamp: Light3D, base_energy: float = 1.4, amount: float = 0.18) -> void:
	if lamp == null:
		return
	var tween := lamp.create_tween().set_loops()
	var low := maxf(0.05, base_energy - amount)
	tween.tween_property(lamp, "light_energy", low, randf_range(0.22, 0.48))
	tween.tween_property(lamp, "light_energy", base_energy + amount * 0.4, randf_range(0.18, 0.4))


static func label(parent: Node, text: String, position: Vector3, color: Color = Color(0.96, 0.82, 0.55),
		size: int = 44) -> Label3D:
	var node := Label3D.new()
	node.text = text
	node.position = position
	node.font_size = size
	node.pixel_size = 0.0045
	node.modulate = color
	node.outline_size = 10
	node.outline_modulate = Color(0.06, 0.04, 0.08, 0.9)
	node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	node.no_depth_test = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ResourceLoader.exists("res://assets/fonts/Cinzel.ttf"):
		node.font = load("res://assets/fonts/Cinzel.ttf")
	parent.add_child(node)
	return node


static func clear_cache() -> void:
	_cache.clear()


static func floating_marker(parent: Node, position: Vector3, color: Color = Color(1.0, 0.7, 0.3)) -> Node3D:
	var root := Node3D.new()
	root.position = position
	parent.add_child(root)
	var orb := glow_orb(root, Vector3.ZERO, color, 0.12)
	var tween := root.create_tween().set_loops()
	tween.tween_property(root, "position:y", position.y + 0.28, 0.9) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(root, "position:y", position.y, 0.9) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var pulse := root.create_tween().set_loops()
	pulse.tween_property(orb, "scale", Vector3.ONE * 1.35, 0.75)
	pulse.tween_property(orb, "scale", Vector3.ONE, 0.75)
	return root
