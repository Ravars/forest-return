class_name WeedWackerChargeRunState
extends EnemyState
## Active unstoppable ram charge with continuous front sawblade Hitbox3D and hyper-armor.
## Throws other enemies aside and shreds scrap. Player hits bend it; bent past `takeover_degrees`
## it stops hurting the player and can be driven into walls, enemies or a crusher pit.
## Outcome A: Reaches max_charge_distance (or stalls against a blocking player / max time) -> Charge_Brake.
## Outcome B: Collides with a wall/pillar -> WallCrash_Impact.

var _charge_direction: Vector3 = Vector3.FORWARD
var _distance_traveled: float = 0.0
var _last_position: Vector3 = Vector3.ZERO
var _elapsed: float = 0.0
var _max_charge_time: float = 1.6
var _hit_player: bool = false
var _stall_timer: float = 0.0
var _bent_degrees: float = 0.0
var _steered_by: Node = null
var _mowed: Array[EnemyBase] = []


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var ww := enemy as WeedWackerEnemy
	var attack := ww.charge_attack
	_distance_traveled = 0.0
	_elapsed = 0.0
	_hit_player = false
	_stall_timer = 0.0
	_bent_degrees = 0.0
	_steered_by = null
	_mowed.clear()
	_max_charge_time = maxf((attack.max_charge_distance / maxf(attack.charge_speed, 1.0)) * 1.4, 0.9)
	_last_position = ww.global_position
	ww.cancel_flinch()

	_charge_direction = context.get("charge_direction", ww.movement.get_forward())
	if _charge_direction.length_squared() < 0.0001:
		_charge_direction = ww.movement.get_forward()
	_charge_direction = _charge_direction.normalized()

	ww.set_player_body_passthrough(true)
	ww.set_ally_body_passthrough(true)
	ww.movement.face_direction(_charge_direction, 1.0, 20.0)
	var hit_data := attack.build_hit_data(_charge_direction, ww)
	ww.saw_hitbox.activate(hit_data)
	if not ww.saw_hitbox.hit_landed.is_connected(_on_saw_hit_landed):
		ww.saw_hitbox.hit_landed.connect(_on_saw_hit_landed)
	ww.anim_controller.play(&"Charge_Run", 0.04, 1.0, true)
	ww.emit_vfx_event(&"charge_run_start", {"direction": _charge_direction})


func exit() -> void:
	var ww := enemy as WeedWackerEnemy
	if ww.saw_hitbox.hit_landed.is_connected(_on_saw_hit_landed):
		ww.saw_hitbox.hit_landed.disconnect(_on_saw_hit_landed)
	ww.saw_hitbox.deactivate()
	ww.is_out_of_control = false
	ww.set_ally_body_passthrough(false)
	ww.set_player_body_passthrough(false)


## Bends the charge towards where the player's hit pushes it.
func on_hit_received(hit_data: HitData) -> bool:
	if not is_instance_valid(hit_data.source) or not hit_data.source.is_in_group(&"player"):
		return true
	var ww := enemy as WeedWackerEnemy
	var attack := ww.charge_attack
	var push := Vector3(hit_data.knockback_direction.x, 0.0, hit_data.knockback_direction.z)
	if push.length_squared() < 0.0001:
		return true
	var limit := attack.steer_light
	if hit_data.is_heavy():
		limit = attack.steer_heavy
	elif hit_data.hit_strength == HitData.HitStrength.MID:
		limit = attack.steer_mid
	var bend := clampf(rad_to_deg(_charge_direction.signed_angle_to(push.normalized(), Vector3.UP)), -limit, limit)
	if absf(bend) < 1.0:
		return true
	_charge_direction = _charge_direction.rotated(Vector3.UP, deg_to_rad(bend)).normalized()
	_bent_degrees += absf(bend)
	ww.movement.face_direction(_charge_direction, 1.0, 20.0)
	if _steered_by == null and _bent_degrees >= attack.takeover_degrees:
		_steered_by = hit_data.source
		_distance_traveled -= attack.steered_extra_distance
		_max_charge_time += attack.steered_extra_distance / attack.charge_speed
		ww.is_out_of_control = true
		ww.saw_hitbox.deactivate()
		_mowed.clear()
		ww.charge_taken_over.emit(_charge_direction)
	ww.emit_vfx_event(&"charge_bent", {"direction": _charge_direction, "steered": _steered_by != null})
	return true


func _on_saw_hit_landed(target_hurtbox: Hurtbox3D, _hit_data: HitData) -> void:
	_hit_player = true
	if target_hurtbox != null and target_hurtbox.owner_entity != null and target_hurtbox.owner_entity.has_method(&"apply_external_launch"):
		var target_3d := target_hurtbox.owner_entity as Node3D
		var offset := (target_3d.global_position - enemy.global_position) if target_3d != null else Vector3.ZERO
		offset.y = 0.0
		var right := Vector3(-_charge_direction.z, 0.0, _charge_direction.x)
		var lateral_sign := 1.0 if offset.dot(right) >= 0.0 else -1.0
		var shove_dir := (_charge_direction * 0.50 + right * lateral_sign * 0.86).normalized()
		target_hurtbox.owner_entity.call(&"apply_external_launch", shove_dir, 7.0, 18.0)


func physics_update(delta: float) -> void:
	var ww := enemy as WeedWackerEnemy
	var attack := ww.charge_attack
	_elapsed += delta

	# Measure distance moved since previous physics frame.
	var step := ww.global_position - _last_position
	step.y = 0.0
	var step_dist := step.length()
	_distance_traveled += step_dist
	_last_position = ww.global_position

	var steered := is_instance_valid(_steered_by)
	var credit: Node = _steered_by if steered else ww
	ww.shred_scrap(credit)
	for ally in ww.find_allies_within(attack.mow_radius, _charge_direction):
		if not _mowed.has(ally):
			_mowed.append(ally)
			ww.mow_ally(ally, _charge_direction, attack.steered_mow_damage if steered else attack.mow_damage, credit)

	# Outcome B: Wall or pillar collision triggers WallCrash_Impact!
	if ww.movement.has_hit_wall_along(_charge_direction, attack.wall_normal_dot_threshold, 1):
		if steered:
			ww.health.apply_damage(HitData.create(attack.steered_crash_damage, HitData.HitStrength.MID, 0.0, -_charge_direction, _steered_by))
			if ww.health.is_dead:
				return
		state_machine.transition_to(&"WallCrash_Impact", {"charge_direction": _charge_direction, "wedged": ww.hit_scrap_metal()})
		return

	# If blocked/stalled pushing into a stationary player after landing the hit, brake cleanly instead of grinding forever.
	if _hit_player and _elapsed > 0.12 and step_dist < 0.04:
		_stall_timer += delta
		if _stall_timer >= 0.15:
			state_machine.transition_to(&"Charge_Brake", {"charge_direction": _charge_direction})
			return
	else:
		_stall_timer = 0.0

	# Outcome A: Reached max charge distance or max time failsafe -> Charge_Brake.
	if _distance_traveled >= attack.max_charge_distance or _elapsed >= _max_charge_time:
		state_machine.transition_to(&"Charge_Brake", {"charge_direction": _charge_direction})
		return

	var speed_mult := attack.charge_speed / maxf(ww.stats.move_speed, 0.1)
	ww.movement.set_move_direction(_charge_direction, speed_mult, 12.0)
