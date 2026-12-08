class_name Enemy3D
extends CharacterBody3D
## Eco devorado: patrulla inmóvil hasta detectar a Iria, persigue y golpea.
## Sin NavigationAgent para mantener el prototipo ligero; los escenarios de
## combate son abiertos y evitables.

signal died(enemy: Enemy3D)

const GRAVITY := 22.0
const MODEL_FORWARD_OFFSET := PI

var model_id := "character-zombie"
var display_name := "Eco devorado"
var scale_value := 2.1
var tint := Color(0.72, 0.82, 0.68)
var max_health := 52
var health := 52
var move_speed := 2.7
var attack_damage := 11
var aggro_range := 9.0
var attack_range := 2.0
var hit_radius := 0.55
var target: Node3D
var active := true
var dead := false

var visual: Node3D
var anim: AnimationPlayer
var spawn_point := Vector3.ZERO
var state := "idle"
var _state_timer := 0.0
var _attack_cooldown := 0.0
var _stun_timer := 0.0
var _model_instance: Node3D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 32
	floor_snap_length = 0.25
	floor_max_angle = deg_to_rad(50)
	hit_radius = 0.55
	spawn_point = global_position
	health = max_health
	_build_collision()
	_build_visual()
	add_to_group("enemies")
	_play_anim("idle")


func setup_character(character_model: String, title: String, hp: int,
		body_scale: float, body_tint: Color) -> void:
	model_id = character_model
	display_name = title
	max_health = hp
	health = hp
	scale_value = body_scale
	tint = body_tint


func _build_collision() -> void:
	var shape_node := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.55
	shape_node.shape = capsule
	shape_node.position.y = 0.8
	add_child(shape_node)


func _build_visual() -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	visual.rotation.y = MODEL_FORWARD_OFFSET
	add_child(visual)
	var packed := LevelKit.model(LevelKit.CHAR + model_id + ".glb")
	if packed == null:
		return
	_model_instance = packed.instantiate() as Node3D
	_model_instance.scale = Vector3.ONE * scale_value
	visual.add_child(_model_instance)
	for node in _model_instance.find_children("*", "AnimationPlayer", true, false):
		anim = node as AnimationPlayer
		break
	_tint_meshes(_model_instance, tint)
	if anim:
		for anim_name in ["idle", "walk"]:
			if anim.has_animation(anim_name):
				anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
		for anim_name in ["attack-melee-right", "attack-melee-left", "die"]:
			if anim.has_animation(anim_name):
				anim.get_animation(anim_name).loop_mode = Animation.LOOP_NONE


func _tint_meshes(root: Node, color: Color) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(surface)
			if source is StandardMaterial3D:
				var copy := (source as StandardMaterial3D).duplicate() as StandardMaterial3D
				copy.albedo_color = color
				mesh.set_surface_override_material(surface, copy)


func _play_anim(anim_name: String, blend: float = 0.16, speed: float = 1.0) -> void:
	if anim == null or not anim.has_animation(anim_name):
		return
	anim.speed_scale = speed
	if anim.current_animation != anim_name or not anim.is_playing():
		anim.play(anim_name, blend)


func _physics_process(delta: float) -> void:
	if dead:
		return
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if _stun_timer > 0.0:
		_stun_timer = maxf(0.0, _stun_timer - delta)
		velocity.x = move_toward(velocity.x, 0.0, delta * 18.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 18.0)
		_apply_gravity(delta)
		move_and_slide()
		return
	if not active:
		_apply_gravity(delta)
		move_and_slide()
		return
	if target == null or not is_instance_valid(target):
		_apply_gravity(delta)
		move_and_slide()
		return
	if target.has_method("is_alive") and not bool(target.call("is_alive")):
		target = null
		return
	var offset: Vector3 = target.global_position - global_position
	offset.y = 0.0
	var distance := offset.length()

	match state:
		"windup":
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, delta * 24.0)
			velocity.z = move_toward(velocity.z, 0.0, delta * 24.0)
			if _state_timer <= 0.0:
				_strike()
		"recover":
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, delta * 18.0)
			velocity.z = move_toward(velocity.z, 0.0, delta * 18.0)
			if _state_timer <= 0.0:
				state = "chase"
		_:
			if distance <= aggro_range:
				state = "chase"
			if state == "chase" and distance > 0.05:
				_face(offset)
				if distance <= attack_range and _attack_cooldown <= 0.0:
					_begin_windup()
				elif distance > attack_range * 0.9:
					var move_direction := offset.normalized()
					velocity.x = move_toward(velocity.x, move_direction.x * move_speed, delta * 18.0)
					velocity.z = move_toward(velocity.z, move_direction.z * move_speed, delta * 18.0)
					_play_anim("walk", 0.16, 1.15)
				else:
					velocity.x = move_toward(velocity.x, 0.0, delta * 20.0)
					velocity.z = move_toward(velocity.z, 0.0, delta * 20.0)
			else:
				velocity.x = move_toward(velocity.x, 0.0, delta * 14.0)
				velocity.z = move_toward(velocity.z, 0.0, delta * 14.0)
				_play_anim("idle")
	_apply_gravity(delta)
	move_and_slide()


func _begin_windup() -> void:
	state = "windup"
	_state_timer = 0.48
	_attack_cooldown = 1.35
	_play_anim("attack-melee-right", 0.06, 0.9)
	Fx3D.ring(get_parent(), global_position, Color(0.85, 0.3, 0.22), 1.4, 0.4)


func _strike() -> void:
	var offset: Vector3 = target.global_position - global_position
	offset.y = 0.0
	if offset.length() <= attack_range + 0.45 and target.has_method("take_damage"):
		target.call("take_damage", attack_damage, self, global_position)
		Fx3D.burst(get_parent(), target.global_position + Vector3(0, 1.0, 0),
			Color(0.9, 0.35, 0.22), 9, 0.16)
	state = "recover"
	_state_timer = 0.8


func _face(direction: Vector3) -> void:
	if direction.length_squared() < 0.001:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 0.18)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.4


func take_damage(amount: int, source: Node = null) -> void:
	if dead:
		return
	health = maxi(0, health - maxi(0, amount))
	_stun_timer = maxf(_stun_timer, 0.22)
	if source and source is Node3D:
		var away: Vector3 = global_position - (source as Node3D).global_position
		away.y = 0.0
		if away.length_squared() > 0.001:
			velocity += away.normalized() * 3.2
	if health <= 0:
		die()
		return
	_play_anim("attack-melee-left", 0.05, 1.25)
	Fx3D.flash(get_parent(), global_position + Vector3(0, 1.0, 0),
		Color(1.0, 0.55, 0.25), 0.8, 0.16)


func stun(seconds: float) -> void:
	if dead:
		return
	_stun_timer = maxf(_stun_timer, seconds)
	state = "recover"
	_state_timer = 0.0
	_play_anim("idle")


func die() -> void:
	if dead:
		return
	dead = true
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	_play_anim("die", 0.06, 1.0)
	AudioManager.play_sfx("enemy_die", -3.0)
	GameState.register_kill()
	died.emit(self)
	var tween := create_tween()
	tween.tween_interval(1.0)
	tween.tween_property(visual, "scale", Vector3(0.05, 0.05, 0.05), 0.45) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


func is_alive() -> bool:
	return not dead


func get_hit_radius() -> float:
	return hit_radius


func can_be_hit() -> bool:
	return not dead
