class_name ScrapIsopodRollAttackLoopState
extends EnemyState
## High-speed armored pinball roll.
## Active contact Hitbox3D + frontal light-hit deflection (Roll_Deflect).
## Wall hit #1 -> Roll_WallBounce (ricochets). Wall hit #2 -> Uncurl_DizzyLoop.
## Strong/Heavy hit -> Uncurl_DizzyLoop immediately.


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	isopod.set_armored_curl(true)
	isopod.set_player_body_passthrough(true)
	isopod.movement.face_direction(isopod.active_roll_direction, 1.0, 20.0)

	var hit_data := isopod.roll_attack.build_hit_data(isopod.active_roll_direction, isopod)
	isopod.roll_hitbox.activate(hit_data)
	if not isopod.roll_hitbox.hit_landed.is_connected(_on_roll_hit_landed):
		isopod.roll_hitbox.hit_landed.connect(_on_roll_hit_landed)
	isopod.anim_controller.play(&"Roll_AttackLoop", 0.04, 1.0, true)
	isopod.emit_vfx_event(&"roll_sparks_start", {})


func exit() -> void:
	var isopod := enemy as ScrapIsopodEnemy
	if isopod.roll_hitbox.hit_landed.is_connected(_on_roll_hit_landed):
		isopod.roll_hitbox.hit_landed.disconnect(_on_roll_hit_landed)
	isopod.roll_hitbox.deactivate()
	isopod.set_player_body_passthrough(false)


func _on_roll_hit_landed(target_hurtbox: Hurtbox3D, _hit_data: HitData) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	if target_hurtbox == null or target_hurtbox.owner_entity == null:
		return
	var target := target_hurtbox.owner_entity
	if target.has_method(&"apply_external_launch") and target is Node3D:
		var target_3d := target as Node3D
		var offset := target_3d.global_position - isopod.global_position
		offset.y = 0.0
		var roll_dir := isopod.active_roll_direction.normalized()
		var right := Vector3(-roll_dir.z, 0.0, roll_dir.x)
		var lateral_sign := 1.0 if offset.dot(right) >= 0.0 else -1.0
		var throw_dir := (roll_dir * 0.60 + right * lateral_sign * 0.80).normalized()
		target.call(&"apply_external_launch", throw_dir, 8.5, 18.0)


func physics_update(delta: float) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	var attack := isopod.roll_attack
	isopod.roll_elapsed += delta

	# Check wall collision for pinball ricochet!
	var wall_normal := isopod.movement.get_wall_collision_normal(
		isopod.active_roll_direction,
		attack.wall_normal_dot_threshold,
		1
	)
	if wall_normal.length_squared() > 0.0001:
		isopod.current_bounce_count += 1
		var reflected := isopod.active_roll_direction.bounce(wall_normal)
		reflected.y = 0.0
		if reflected.length_squared() < 0.0001:
			reflected = wall_normal
		isopod.active_roll_direction = reflected.normalized()
		isopod.wall_bounced.emit(isopod.current_bounce_count, isopod.active_roll_direction)
		state_machine.transition_to(&"Roll_WallBounce", {"wall_normal": wall_normal}, true)
		return

	# Safety fallback in open arenas with no walls: uncurl dizzy after max_roll_duration.
	if isopod.roll_elapsed >= attack.max_roll_duration:
		state_machine.transition_to(&"Uncurl_DizzyLoop")
		return

	var speed_mult := attack.roll_speed / maxf(isopod.stats.move_speed, 0.1)
	isopod.movement.set_move_direction(isopod.active_roll_direction, speed_mult, 12.0)
	isopod.movement.face_direction(isopod.active_roll_direction, delta, 15.0)
