class_name Fx3D
extends RefCounted
## Efectos visuales ligeros, compartidos por el jugador, enemigos y el mundo.

const GLOW := "res://assets/effects/glow_amber.png"


static func _glow_material(color: Color, billboard: bool = true) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	if ResourceLoader.exists(GLOW):
		mat.albedo_texture = load(GLOW)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	if billboard:
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	return mat


static func burst(parent: Node, position: Vector3, color: Color = Color(1.0, 0.68, 0.28),
		amount: int = 14, size: float = 0.22) -> void:
	if parent == null:
		return
	var particles := CPUParticles3D.new()
	particles.amount = maxi(4, amount)
	particles.lifetime = 0.55
	particles.one_shot = true
	particles.explosiveness = 0.94
	particles.direction = Vector3.UP
	particles.spread = 70.0
	particles.gravity = Vector3(0, -7.0, 0)
	particles.initial_velocity_min = 1.2
	particles.initial_velocity_max = 3.8
	particles.scale_amount_min = size * 0.5
	particles.scale_amount_max = size * 1.4
	particles.color = color
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.3
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = _glow_material(color)
	particles.mesh = quad
	particles.position = position
	parent.add_child(particles)
	particles.emitting = true
	if parent.is_inside_tree():
		var timer := parent.get_tree().create_timer(1.3)
		timer.timeout.connect(func() -> void:
			if is_instance_valid(particles):
				particles.queue_free()
		)


static func flash(parent: Node, position: Vector3, color: Color = Color(1.0, 0.66, 0.22),
		radius: float = 1.0, duration: float = 0.22) -> void:
	if parent == null:
		return
	var mesh := SphereMesh.new()
	mesh.radius = radius * 0.35
	mesh.height = radius * 0.7
	mesh.radial_segments = 12
	mesh.rings = 6
	var mat := _glow_material(color, false)
	mat.albedo_color = Color(color.r, color.g, color.b, 0.55)
	mesh.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = position
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	var tween := instance.create_tween()
	tween.set_parallel(true)
	tween.tween_property(instance, "scale", Vector3.ONE * 3.2, duration)
	tween.tween_property(instance, "transparency", 1.0, duration)
	tween.chain().tween_callback(instance.queue_free)


static func ring(parent: Node, position: Vector3, color: Color = Color(1.0, 0.65, 0.25),
		radius: float = 4.0, duration: float = 0.45, height: float = 0.06) -> void:
	if parent == null:
		return
	var torus := TorusMesh.new()
	torus.inner_radius = 0.78
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 8
	var mat := _glow_material(color, false)
	mat.albedo_color = Color(color.r, color.g, color.b, 0.8)
	torus.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = torus
	instance.position = position + Vector3(0, height, 0)
	instance.scale = Vector3.ONE * 0.35
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	var tween := instance.create_tween()
	tween.set_parallel(true)
	tween.tween_property(instance, "scale", Vector3.ONE * radius, duration) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(instance, "transparency", 1.0, duration) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(instance.queue_free)


static func damage_number(parent: Node, position: Vector3, amount: int, color: Color = Color(1.0, 0.82, 0.5)) -> void:
	if parent == null:
		return
	var label := Label3D.new()
	label.text = str(amount)
	label.font_size = 64
	label.pixel_size = 0.006
	label.modulate = color
	label.outline_size = 12
	label.outline_modulate = Color(0.12, 0.05, 0.02, 0.9)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = position + Vector3(randf_range(-0.25, 0.25), 1.9, randf_range(-0.25, 0.25))
	parent.add_child(label)
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y + 1.2, 0.8) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.8).set_delay(0.25)
	tween.chain().tween_callback(label.queue_free)


static func shake(rig: Node, amount: float = 0.25) -> void:
	if rig and rig.has_method("add_trauma"):
		rig.add_trauma(amount)
