class_name Boss3D
extends CharacterBody3D
## La Raíz que Sueña. Jefe de tres fases: golpe sísmico, espinas dirigidas y
## llamada de ecos. La barra superior la dibuja el HUD.

signal defeated(boss: Boss3D)
signal health_changed(current: int, maximum: int, phase: int)
signal phase_changed(phase: int)
signal summon_requested(count: int)
signal slam(distance: float)

const GRAVITY := 22.0
const MODEL := "character-orc"
const MODEL_FORWARD_OFFSET := PI

var max_health := 420
var health := 420
var move_speed := 2.25
var attack_damage := 24
var player: Node3D
var active := false
var dead := false
var phase := 1
var arena_center := Vector3(0, 0, -50)
var arena_radius := 9.2
var hit_radius := 1.25

var visual: Node3D
var anim: AnimationPlayer
var state := "dormant"
var _state_timer := 0.0
var _special_timer := 4.5
var _slam_cooldown := 0.0
var _root_target := Vector3.ZERO
var _summoned_66 := false
var _summoned_33 := false
var _bob_time := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 32
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50)
	health = max_health
	_build_collision()
	_build_visual()
	add_to_group("enemies")
	_play_anim("idle")


func _build_collision() -> void:
	var shape_node := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.8
	capsule.height = 2.7
	shape_node.shape = capsule
	shape_node.position.y = 1.35
	add_child(shape_node)


func _build_visual() -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	visual.rotation.y = MODEL_FORWARD_OFFSET
	add_child(visual)
	var packed := LevelKit.model(LevelKit.CHAR + MODEL + ".glb")
	if packed:
		var instance := packed.instantiate() as Node3D
		instance.scale = Vector3.ONE * 3.5
		visual.add_child(instance)
		for node in instance.find_children("*", "AnimationPlayer", true, false):
			anim = node as AnimationPlayer
			break
		for node in instance.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh == null or mesh.mesh == null:
				continue
			for surface in mesh.mesh.get_surface_count():
				var source := mesh.get_active_material(surface)
				if source is StandardMaterial3D:
					var copy := (source as StandardMaterial3D).duplicate() as StandardMaterial3D
					copy.albedo_color = Color(0.56, 0.66, 0.43)
					mesh.set_surface_override_material(surface, copy)
	if anim:
		for anim_name in ["idle", "walk"]:
			if anim.has_animation(anim_name):
				anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
		for anim_name in ["attack-melee-right", "attack-melee-left", "die"]:
			if anim.has_animation(anim_name):
				anim.get_animation(anim_name).loop_mode = Animation.LOOP_NONE
	_build_crown()
	_build_aura()


func _build_crown() -> void:
	var crown := Node3D.new()
	crown.position.y = 2.15
	visual.add_child(crown)
	for index in 5:
		var angle := TAU * float(index) / 5.0
		var branch := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.0
		cylinder.bottom_radius = 0.09
		cylinder.height = 0.9
		cylinder.radial_segments = 6
		cylinder.material = LevelKit.material(Color(0.24, 0.19, 0.10),
			Color(0.03, 0.02, 0.0))
		branch.mesh = cylinder
		branch.position = Vector3(cos(angle) * 0.22, 0.3, sin(angle) * 0.22)
		branch.rotation.z = -cos(angle) * 0.6
		branch.rotation.x = sin(angle) * 0.6
		branch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crown.add_child(branch)
	LevelKit.glow_orb(crown, Vector3(0, 0.62, 0), Color(1.0, 0.55, 0.18), 0.12)


func _build_aura() -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.45
	torus.outer_radius = 1.58
	torus.rings = 32
	torus.ring_segments = 8
	var mat := LevelKit.material(Color(1.0, 0.45, 0.16), Color(0.45, 0.12, 0.02), true)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.45, 0.16, 0.45)
	torus.material = mat
	ring.mesh = torus
	ring.position.y = 0.05
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var tween := ring.create_tween().set_loops()
	tween.tween_property(ring, "scale", Vector3(1.08, 1.0, 1.08), 1.3)
	tween.tween_property(ring, "scale", Vector3.ONE, 1.3)


func activate(target: Node3D) -> void:
	if active or dead:
		return
	player = target
	active = true
	state = "chase"
	_state_timer = 1.4
	_special_timer = 4.5
	_play_anim("idle")
	AudioManager.play_sfx("boss_roar", -1.0)
	Fx3D.ring(get_parent(), global_position, Color(1.0, 0.45, 0.18), 8.0, 0.85, 0.15)
	Fx3D.flash(get_parent(), global_position + Vector3(0, 1.7, 0), Color(1.0, 0.42, 0.12), 4.0, 0.5)
	get_tree().create_timer(0.4).timeout.connect(func() -> void:
		var rig := get_tree().get_first_node_in_group("camera_rig")
		if rig:
			Fx3D.shake(rig, 0.8)
	)


func _physics_process(delta: float) -> void:
	if dead:
		_bob_time += delta
		return
	if not active:
		_apply_gravity(delta)
		move_and_slide()
		return
	if player == null or not is_instance_valid(player) or not bool(player.call("is_alive")):
		state = "idle"
		_apply_gravity(delta)
		move_and_slide()
		return
	_slam_cooldown = maxf(0.0, _slam_cooldown - delta)
	_special_timer = maxf(0.0, _special_timer - delta)
	_bob_time += delta
	visual.position.y = sin(_bob_time * 1.7) * 0.03
	var offset: Vector3 = player.global_position - global_position
	offset.y = 0.0
	var distance := offset.length()

	match state:
		"slam_windup":
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, delta * 25.0)
			velocity.z = move_toward(velocity.z, 0.0, delta * 25.0)
			if _state_timer <= 0.0:
				_resolve_slam(distance)
		"slam_recover":
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = "chase"
		"root_windup":
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, delta * 25.0)
			velocity.z = move_toward(velocity.z, 0.0, delta * 25.0)
			if _state_timer <= 0.0:
				_resolve_root_cast()
		"summon":
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, delta * 20.0)
			velocity.z = move_toward(velocity.z, 0.0, delta * 20.0)
			if _state_timer <= 0.0:
				state = "chase"
		_:
			_face(offset)
			if _special_timer <= 0.0 and distance > 3.4:
				_begin_root_cast()
			elif distance <= 3.7 and _slam_cooldown <= 0.0:
				_begin_slam()
			else:
				var move_direction := offset.normalized()
				var speed := move_speed + (0.35 if phase >= 2 else 0.0)
				velocity.x = move_toward(velocity.x, move_direction.x * speed, delta * 14.0)
				velocity.z = move_toward(velocity.z, move_direction.z * speed, delta * 14.0)
				_play_anim("walk", 0.2, 0.85)
	_apply_gravity(delta)
	move_and_slide()
	_clamp_to_arena()
	_check_phase()


func _clamp_to_arena() -> void:
	var offset := global_position - arena_center
	offset.y = 0.0
	if offset.length() > arena_radius:
		offset = offset.normalized() * arena_radius
		global_position = arena_center + offset


func _check_phase() -> void:
	var ratio := float(health) / float(max_health)
	if ratio <= 0.33 and not _summoned_33:
		_summoned_33 = true
		_enter_phase(3)
	elif ratio <= 0.66 and not _summoned_66:
		_summoned_66 = true
		_enter_phase(2)


func _enter_phase(new_phase: int) -> void:
	phase = new_phase
	state = "summon"
	_state_timer = 1.4
	_play_anim("attack-kick-right", 0.08, 0.85)
	AudioManager.play_sfx("boss_roar", -2.0)
	Fx3D.ring(get_parent(), global_position, Color(1.0, 0.38, 0.12), 5.5, 0.65)
	summon_requested.emit(2 if phase == 2 else 3)
	phase_changed.emit(phase)
	health_changed.emit(health, max_health, phase)


func _begin_slam() -> void:
	state = "slam_windup"
	_state_timer = 0.68
	_slam_cooldown = 3.1
	_play_anim("attack-melee-right", 0.08, 0.82)
	Fx3D.ring(get_parent(), global_position, Color(0.95, 0.32, 0.14), 4.2, 0.6)


func _resolve_slam(distance: float) -> void:
	Fx3D.ring(get_parent(), global_position, Color(1.0, 0.55, 0.2), 4.4, 0.5)
	Fx3D.burst(get_parent(), global_position + Vector3(0, 0.4, 0), Color(1.0, 0.55, 0.2), 26, 0.28)
	var rig := get_tree().get_first_node_in_group("camera_rig")
	if rig:
		Fx3D.shake(rig, 0.55)
	if distance <= 4.0 and player.has_method("take_damage"):
		player.call("take_damage", attack_damage, self, global_position)
	state = "slam_recover"
	_state_timer = 0.9
	_play_anim("idle")


func _begin_root_cast() -> void:
	state = "root_windup"
	_state_timer = 1.1
	_special_timer = 6.5
	_root_target = player.global_position
	_play_anim("attack-kick-right", 0.08, 0.9)
	AudioManager.play_sfx("projectile", -6.0)
	var marker := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 2.15
	cylinder.bottom_radius = 2.15
	cylinder.height = 0.02
	cylinder.radial_segments = 24
	var mat := LevelKit.material(Color(0.95, 0.18, 0.10), Color(0.55, 0.06, 0.02), false)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.95, 0.18, 0.10, 0.35)
	cylinder.material = mat
	marker.mesh = cylinder
	marker.position = _root_target + Vector3(0, 0.03, 0)
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.name = "RootWarning"
	get_parent().add_child(marker)
	var tween := marker.create_tween().set_loops(3)
	tween.tween_property(marker, "scale", Vector3(1.08, 1.0, 1.08), 0.18)
	tween.tween_property(marker, "scale", Vector3.ONE, 0.18)


func _resolve_root_cast() -> void:
	var warning := get_parent().get_node_or_null("RootWarning")
	if warning:
		warning.queue_free()
	_grow_spikes(_root_target)
	var offset: Vector3 = player.global_position - _root_target
	offset.y = 0.0
	if offset.length() <= 2.35 and player.has_method("take_damage"):
		player.call("take_damage", 18, self, _root_target)
	state = "chase"
	_play_anim("idle")


func _grow_spikes(at: Vector3) -> void:
	for index in 7:
		var angle := TAU * float(index) / 7.0 + randf_range(-0.25, 0.25)
		var radius := randf_range(0.2, 1.8)
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = randf_range(0.12, 0.25)
		cone.height = randf_range(1.1, 2.2)
		cone.radial_segments = 6
		cone.material = LevelKit.material(Color(0.24, 0.20, 0.10), Color(0.05, 0.03, 0.0))
		spike.mesh = cone
		spike.position = at + Vector3(cos(angle) * radius, 0.1, sin(angle) * radius)
		spike.rotation.z = randf_range(-0.2, 0.2)
		spike.scale = Vector3(1, 0.05, 1)
		get_parent().add_child(spike)
		var tween := spike.create_tween()
		tween.tween_property(spike, "scale:y", 1.0, 0.18).set_trans(Tween.TRANS_BACK)
		tween.tween_interval(0.65)
		tween.tween_property(spike, "scale:y", 0.0, 0.35)
		tween.tween_callback(spike.queue_free)
	Fx3D.burst(get_parent(), at + Vector3(0, 0.4, 0), Color(0.72, 0.54, 0.22), 24, 0.26)


func _face(direction: Vector3) -> void:
	if direction.length_squared() < 0.001:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 0.08)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.4


func _play_anim(anim_name: String, blend: float = 0.18, speed: float = 1.0) -> void:
	if anim == null or not anim.has_animation(anim_name):
		return
	anim.speed_scale = speed
	if anim.current_animation != anim_name or not anim.is_playing():
		anim.play(anim_name, blend)


func take_damage(amount: int, _source: Node = null) -> void:
	if dead or not active:
		return
	health = maxi(0, health - maxi(0, amount))
	health_changed.emit(health, max_health, phase)
	Fx3D.flash(get_parent(), global_position + Vector3(0, 1.5, 0),
		Color(1.0, 0.65, 0.25), 1.4, 0.14)
	if health <= 0:
		die()


func stun(seconds: float) -> void:
	# El jefe no queda indefenso, pero el pulso sí lo frena un instante.
	if dead:
		return
	_state_timer = maxf(_state_timer, minf(seconds, 0.45))


func die() -> void:
	if dead:
		return
	dead = true
	active = false
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	_play_anim("die", 0.1, 0.85)
	AudioManager.play_sfx("enemy_die", 0.0)
	AudioManager.play_sfx("boss_roar", -4.0)
	Fx3D.ring(get_parent(), global_position, Color(1.0, 0.72, 0.32), 9.0, 1.4, 0.2)
	Fx3D.burst(get_parent(), global_position + Vector3(0, 1.5, 0), Color(1.0, 0.7, 0.3), 40, 0.4)
	GameState.register_kill()
	defeated.emit(self)
	var tween := create_tween()
	tween.tween_interval(2.4)
	tween.tween_property(visual, "scale", Vector3(0.02, 0.02, 0.02), 1.1) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func reset_encounter(center: Vector3) -> void:
	dead = false
	active = false
	phase = 1
	health = max_health
	global_position = center
	rotation.y = 0.0
	velocity = Vector3.ZERO
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 32
	state = "dormant"
	_state_timer = 0.0
	_special_timer = 4.5
	_slam_cooldown = 0.0
	_summoned_66 = false
	_summoned_33 = false
	if visual:
		visual.scale = Vector3.ONE
		visual.position.y = 0.0
	var warning := get_parent().get_node_or_null("RootWarning")
	if warning:
		warning.queue_free()
	_play_anim("idle")
	health_changed.emit(health, max_health, phase)


func is_alive() -> bool:
	return not dead


func get_hit_radius() -> float:
	return hit_radius


func can_be_hit() -> bool:
	return active and not dead
