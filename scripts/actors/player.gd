class_name Player3D
extends CharacterBody3D
## Iria: movimiento relativo a la cámara, combo de tres golpes, esquiva con
## invulnerabilidad y Pulso de Eco desbloqueable.

signal health_changed(current: int, maximum: int)
signal died
signal pulse_used
signal attack_started(combo: int)

const MODEL := "res://assets/models/characters/character-female-a.glb"
const VISUAL_SCALE := 2.2
const MODEL_FORWARD_OFFSET := PI
const GRAVITY := 22.0
const MOVE_SPEED := 4.5
const ATTACK_DURATION := 0.46
const ATTACK_HIT_AT := 0.17
const ATTACK_DAMAGE := [10, 12, 20]
const PULSE_COOLDOWN := 6.0
const PULSE_RADIUS := 4.6
const PULSE_DAMAGE := 34

var max_health := 100
var health := 100
var camera_rig: CameraRig3D
var touch_controls: Node
var controls_enabled := true
var dead := false

var visual: Node3D
var anim: AnimationPlayer
var _collision: CollisionShape3D
var _attack_active := false
var _attack_elapsed := 0.0
var _attack_hit_done := false
var _combo_index := 0
var _combo_queued := false
var _combo_reset := 0.0
var _dodge_timer := 0.0
var _dodge_cooldown := 0.0
var _dodge_direction := Vector3.ZERO
var _invuln := 0.0
var _pulse_cooldown := 0.0
var _last_move_anim := ""
var _air_time := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4 | 32
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50)
	_build_collision()
	_build_visual()
	add_to_group("player")
	health = GameState.player_hp if GameState.player_hp > 0 else max_health
	health_changed.emit(health, max_health)
	set_physics_process(true)


func _build_collision() -> void:
	_collision = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.65
	_collision.shape = capsule
	_collision.position.y = 0.84
	add_child(_collision)
	# Sombra de contacto barata, muy útil con iluminación suave.
	var shadow := CylinderMesh.new()
	shadow.top_radius = 0.44
	shadow.bottom_radius = 0.44
	shadow.height = 0.015
	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.albedo_color = Color(0.02, 0.015, 0.03, 0.42)
	shadow.material = shadow_mat
	var shadow_mesh := MeshInstance3D.new()
	shadow_mesh.mesh = shadow
	shadow_mesh.position.y = 0.02
	shadow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow_mesh)


func _build_visual() -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	visual.rotation.y = MODEL_FORWARD_OFFSET
	add_child(visual)
	var packed := LevelKit.model(MODEL)
	if packed:
		var instance := packed.instantiate() as Node3D
		instance.scale = Vector3.ONE * VISUAL_SCALE
		visual.add_child(instance)
		for node in instance.find_children("*", "AnimationPlayer", true, false):
			anim = node as AnimationPlayer
			break
	if anim:
		_configure_animations()
		_play_anim("idle")


func _configure_animations() -> void:
	for anim_name in ["idle", "walk", "sprint"]:
		if anim.has_animation(anim_name):
			anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	for anim_name in ["attack-melee-right", "attack-melee-left", "die", "interact-right"]:
		if anim.has_animation(anim_name):
			anim.get_animation(anim_name).loop_mode = Animation.LOOP_NONE


func _play_anim(anim_name: String, blend: float = 0.14, speed: float = 1.0) -> void:
	if anim == null or not anim.has_animation(anim_name):
		return
	anim.speed_scale = speed
	if anim.current_animation != anim_name or not anim.is_playing():
		anim.play(anim_name, blend)


func _physics_process(delta: float) -> void:
	if dead:
		_apply_gravity(delta)
		move_and_slide()
		return
	if _invuln > 0.0:
		_invuln = maxf(0.0, _invuln - delta)
	if _dodge_cooldown > 0.0:
		_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	if _pulse_cooldown > 0.0:
		_pulse_cooldown = maxf(0.0, _pulse_cooldown - delta)
	if _combo_reset > 0.0:
		_combo_reset = maxf(0.0, _combo_reset - delta)
		if _combo_reset <= 0.0 and not _attack_active:
			_combo_index = 0

	var input_vector := _input_vector()
	if not controls_enabled:
		input_vector = Vector2.ZERO
	if _dodge_timer > 0.0:
		_dodge_timer = maxf(0.0, _dodge_timer - delta)
		velocity.x = _dodge_direction.x * 10.5
		velocity.z = _dodge_direction.z * 10.5
		_apply_gravity(delta)
		move_and_slide()
		if _dodge_timer <= 0.0:
			velocity.x *= 0.35
			velocity.z *= 0.35
		return

	if controls_enabled:
		_handle_actions()
	var direction := _camera_direction(input_vector)
	var speed := MOVE_SPEED
	if _attack_active:
		speed *= 0.34
	velocity.x = move_toward(velocity.x, direction.x * speed, delta * 34.0)
	velocity.z = move_toward(velocity.z, direction.z * speed, delta * 34.0)
	if direction.length_squared() > 0.02:
		_face(direction)
	_apply_gravity(delta)
	move_and_slide()
	if is_on_floor():
		_air_time = 0.0
	else:
		_air_time += delta

	if _attack_active:
		_attack_elapsed += delta
		if not _attack_hit_done and _attack_elapsed >= ATTACK_HIT_AT:
			_attack_hit_done = true
			_deal_attack_damage()
		if _attack_elapsed >= ATTACK_DURATION:
			_end_attack()
	else:
		_update_locomotion_anim(Vector2(velocity.x, velocity.z).length())


func _handle_actions() -> void:
	if Input.is_action_just_pressed("attack"):
		_request_attack()
	if Input.is_action_just_pressed("dodge"):
		_try_dodge()
	if Input.is_action_just_pressed("pulse"):
		try_pulse()


func _input_vector() -> Vector2:
	var vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if touch_controls and touch_controls.has_method("get_move_vector"):
		var touch_vector: Vector2 = touch_controls.get_move_vector()
		if touch_vector.length_squared() > 0.01:
			vector = touch_vector
	return vector.limit_length(1.0)


func _camera_direction(input_vector: Vector2) -> Vector3:
	if camera_rig == null or input_vector.length_squared() < 0.01:
		return Vector3.ZERO
	var forward := camera_rig.forward_flat()
	var right := camera_rig.right_flat()
	return (right * input_vector.x + forward * -input_vector.y).normalized()


func _face(direction: Vector3) -> void:
	if direction.length_squared() < 0.001:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 0.22)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.4


func _update_locomotion_anim(speed: float) -> void:
	var desired := "idle"
	if speed > 0.3:
		desired = "walk"
		if anim and anim.has_animation("walk"):
			anim.speed_scale = clampf(speed / MOVE_SPEED, 0.65, 1.45) * 1.1
	if desired != _last_move_anim:
		_last_move_anim = desired
		_play_anim(desired)


func _request_attack() -> void:
	if _attack_active:
		if _attack_elapsed > 0.08:
			_combo_queued = true
		return
	_begin_attack(0)


func _begin_attack(index: int) -> void:
	_attack_active = true
	_attack_elapsed = 0.0
	_attack_hit_done = false
	_combo_index = index
	_combo_queued = false
	_combo_reset = 1.15
	_face_nearest_enemy()
	var anim_name := "attack-melee-right" if index % 2 == 0 else "attack-melee-left"
	_play_anim(anim_name, 0.06, 1.45)
	AudioManager.play_sfx("attack_1" if index != 2 else "attack_2", -5.0)
	attack_started.emit(index + 1)


func _end_attack() -> void:
	_attack_active = false
	_attack_elapsed = 0.0
	if _combo_queued and _combo_index < 2:
		_begin_attack(_combo_index + 1)
	else:
		_combo_queued = false
		_combo_reset = 0.9
		_play_anim("idle")


func _face_nearest_enemy() -> void:
	var nearest: Node3D = null
	var nearest_distance := 5.0
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_alive") and not bool(enemy.call("is_alive")):
			continue
		var offset := enemy.global_position - global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance < nearest_distance and distance > 0.01:
			var forward := -global_transform.basis.z
			forward.y = 0.0
			if forward.normalized().dot(offset.normalized()) > -0.15:
				nearest = enemy
				nearest_distance = distance
	if nearest:
		var offset := nearest.global_position - global_position
		_face(Vector3(offset.x, 0.0, offset.z).normalized())


func _deal_attack_damage() -> void:
	var forward := -global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var damage: int = ATTACK_DAMAGE[clampi(_combo_index, 0, ATTACK_DAMAGE.size() - 1)]
	var landed := false
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node3D
		if enemy == null or not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		if enemy.has_method("is_alive") and not bool(enemy.call("is_alive")):
			continue
		var offset: Vector3 = enemy.global_position - global_position
		offset.y = 0.0
		var distance := offset.length()
		var hit_radius := 0.0
		if enemy.has_method("get_hit_radius"):
			hit_radius = float(enemy.call("get_hit_radius"))
		if distance > 1.55 + hit_radius or distance < 0.001:
			continue
		if forward.dot(offset.normalized()) < 0.15:
			continue
		enemy.take_damage(damage, self)
		Fx3D.burst(get_parent(), enemy.global_position + Vector3(0, 1.1, 0),
			Color(1.0, 0.72, 0.35), 12, 0.2)
		Fx3D.damage_number(get_parent(), enemy.global_position, damage)
		landed = true
	AudioManager.play_sfx("hit", -3.0)
	if landed and camera_rig:
		camera_rig.add_trauma(0.22)


func _try_dodge() -> void:
	if _dodge_cooldown > 0.0 or _dodge_timer > 0.0:
		return
	var input_vector := _input_vector()
	var direction := _camera_direction(input_vector)
	if direction.length_squared() < 0.01:
		direction = -global_transform.basis.z
		direction.y = 0.0
		direction = direction.normalized()
	_dodge_direction = direction
	_dodge_timer = 0.22
	_dodge_cooldown = 0.58
	_invuln = maxf(_invuln, 0.28)
	_play_anim("sprint", 0.05, 1.8)
	AudioManager.play_sfx("dodge", -6.0)
	Fx3D.ring(get_parent(), global_position, Color(0.88, 0.72, 0.98), 1.3, 0.32)
	if camera_rig:
		camera_rig.add_trauma(0.08)


func try_pulse() -> bool:
	if dead or not GameState.pulse_unlocked or _pulse_cooldown > 0.0:
		if _pulse_cooldown > 0.0:
			AudioManager.play_sfx("error", -12.0)
		return false
	_pulse_cooldown = PULSE_COOLDOWN
	_play_anim("interact-right", 0.06, 1.4)
	AudioManager.play_sfx("pulse", -1.0)
	Fx3D.ring(get_parent(), global_position, Color(1.0, 0.68, 0.26), PULSE_RADIUS, 0.6, 0.35)
	Fx3D.flash(get_parent(), global_position + Vector3(0, 1.2, 0), Color(1.0, 0.72, 0.3), 2.2, 0.28)
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node3D
		if enemy == null or not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		if enemy.has_method("is_alive") and not bool(enemy.call("is_alive")):
			continue
		var offset: Vector3 = enemy.global_position - global_position
		offset.y = 0.0
		if offset.length() <= PULSE_RADIUS:
			enemy.take_damage(PULSE_DAMAGE, self)
			if enemy.has_method("stun"):
				enemy.stun(1.4)
			Fx3D.damage_number(get_parent(), enemy.global_position, PULSE_DAMAGE,
				Color(0.78, 0.95, 1.0))
	if camera_rig:
		camera_rig.add_trauma(0.55)
	pulse_used.emit()
	return true


func take_damage(amount: int, _source: Node = null, from_position: Vector3 = Vector3.ZERO) -> void:
	if dead or _invuln > 0.0 or _dodge_timer > 0.0:
		return
	health = maxi(0, health - maxi(0, amount))
	_invuln = 0.72
	GameState.set_player_hp(health)
	health_changed.emit(health, max_health)
	AudioManager.play_sfx("hurt", -2.0)
	Fx3D.burst(get_parent(), global_position + Vector3(0, 1.1, 0), Color(0.95, 0.35, 0.25), 10, 0.16)
	var away := global_position - from_position
	away.y = 0.0
	if away.length_squared() > 0.01:
		velocity += away.normalized() * 4.0
	if camera_rig:
		camera_rig.add_trauma(0.45)
	if health <= 0:
		die()


func heal(value: int) -> void:
	if dead:
		return
	health = mini(max_health, health + maxi(0, value))
	GameState.set_player_hp(health)
	health_changed.emit(health, max_health)
	AudioManager.play_sfx("heal", -4.0)
	Fx3D.burst(get_parent(), global_position + Vector3(0, 1.1, 0), Color(0.55, 0.95, 0.55), 10, 0.16)


func heal_full() -> void:
	if dead:
		return
	health = max_health
	GameState.set_player_hp(health)
	health_changed.emit(health, max_health)


func die() -> void:
	if dead:
		return
	dead = true
	controls_enabled = false
	health = 0
	GameState.set_player_hp(0)
	health_changed.emit(0, max_health)
	_play_anim("die", 0.08, 1.0)
	AudioManager.play_sfx("death", -1.0)
	died.emit()


func revive(at_position: Vector3) -> void:
	dead = false
	health = max_health
	controls_enabled = true
	global_position = at_position
	velocity = Vector3.ZERO
	_invuln = 1.3
	GameState.set_player_hp(health)
	health_changed.emit(health, max_health)
	_play_anim("idle", 0.1)
	EventBus.stats_changed.emit()
	EventBus.player_respawned.emit()


func set_controls_enabled(enabled: bool) -> void:
	controls_enabled = enabled
	if not enabled:
		velocity.x = 0.0
		velocity.z = 0.0


func request_attack() -> void:
	if controls_enabled and not dead:
		_request_attack()


func request_dodge() -> void:
	if controls_enabled and not dead:
		_try_dodge()


func is_alive() -> bool:
	return not dead


func set_camera_rig(rig: CameraRig3D) -> void:
	camera_rig = rig
	if camera_rig:
		camera_rig.target = self
		camera_rig.exclude_body(self)
		camera_rig.snap_to_target()


func get_pulse_cooldown() -> float:
	return _pulse_cooldown


func get_pulse_ratio() -> float:
	return clampf(1.0 - _pulse_cooldown / PULSE_COOLDOWN, 0.0, 1.0)


func is_attacking() -> bool:
	return _attack_active


func get_combo_index() -> int:
	return _combo_index
