class_name CameraRig3D
extends Node3D
## Cámara de acción en tercera persona con brazo elástico, colisión y sacudida.

var target: Node3D
var spring: SpringArm3D
var camera: Camera3D
var yaw := 0.0
var pitch := -0.3
var follow_height := 1.45
var trauma := 0.0
var base_fov := 66.0
var _shake_time := 0.0


func _ready() -> void:
	spring = SpringArm3D.new()
	spring.spring_length = 5.6
	spring.margin = 0.22
	spring.collision_mask = 1 | 32 # mundo + vegetación: evita que la cámara se meta en los troncos
	spring.position = Vector3(0, follow_height, 0)
	spring.rotation.x = pitch
	add_child(spring)
	camera = Camera3D.new()
	camera.fov = base_fov
	camera.near = 0.08
	camera.far = 140.0
	camera.current = true
	spring.add_child(camera)


func exclude_body(body: CollisionObject3D) -> void:
	if spring and body:
		spring.add_excluded_object(body.get_rid())


func _process(delta: float) -> void:
	if target and is_instance_valid(target):
		var desired := target.global_position + Vector3(0, follow_height, 0)
		global_position = global_position.lerp(desired, clampf(delta * 16.0, 0.0, 1.0))
	rotation.y = yaw
	if spring:
		spring.rotation.x = pitch
	if camera:
		if trauma > 0.0:
			_shake_time += delta * 38.0
			var strength := trauma * trauma * 0.28
			camera.position = Vector3(
				sin(_shake_time * 1.7) * strength,
				cos(_shake_time * 2.3) * strength * 0.7,
				0.0)
			trauma = maxf(0.0, trauma - delta * 1.8)
		else:
			camera.position = camera.position.lerp(Vector3.ZERO, clampf(delta * 12.0, 0.0, 1.0))


func apply_look(delta: Vector2, sensitivity: float = 1.0) -> void:
	yaw -= delta.x * 0.0028 * sensitivity
	pitch -= delta.y * 0.0022 * sensitivity
	pitch = clampf(pitch, -1.18, -0.04)


func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		apply_look(motion.relative, Settings.camera_sensitivity)


func add_trauma(amount: float) -> void:
	if not Settings.screen_shake:
		return
	trauma = clampf(trauma + amount, 0.0, 1.0)


func snap_to_target() -> void:
	if target and is_instance_valid(target):
		global_position = target.global_position + Vector3(0, follow_height, 0)


func forward_flat() -> Vector3:
	var forward := -global_transform.basis.z
	forward.y = 0.0
	return forward.normalized()


func right_flat() -> Vector3:
	var right := global_transform.basis.x
	right.y = 0.0
	return right.normalized()
