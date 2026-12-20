class_name BarkGolemShieldBashSwipeState
extends EnemyState
## 0.60s Anti-Flank Horizontal Shove with the wooden slab-shield to push crowding players back.

var _elapsed: float = 0.0
var _hitbox_active: bool = false
var _bash_dir: Vector3 = Vector3.FORWARD


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var golem := enemy as BarkGolemEnemy
	_elapsed = 0.0
	_hitbox_active = false
	golem.set_frontal_block_active(true)
	golem.movement.halt_immediately()

	if golem.sensor.has_valid_target():
		_bash_dir = golem.sensor.get_direction_to_target()
		golem.movement.face_direction(_bash_dir, 1.0, 100.0)
	else:
		_bash_dir = golem.movement.get_forward()

	golem.anim_controller.play_scaled_to_duration(
		&"ShieldBash_Swipe",
		golem.combat_data.bash_duration,
		0.05,
		true
	)
	golem.emit_vfx_event(&"bark_golem_shield_bash", {"direction": _bash_dir})


func exit() -> void:
	var golem := enemy as BarkGolemEnemy
	golem.shield_bash_hitbox.deactivate()


func physics_update(delta: float) -> void:
	var golem := enemy as BarkGolemEnemy
	var data := golem.combat_data
	_elapsed += delta

	if not _hitbox_active and _elapsed >= data.bash_hitbox_start and _elapsed < data.bash_hitbox_end:
		_hitbox_active = true
		var hd := HitData.create(data.bash_damage, HitData.HitStrength.MID, data.bash_knockback, _bash_dir, golem)
		golem.shield_bash_hitbox.activate(hd)
	elif _hitbox_active and _elapsed >= data.bash_hitbox_end:
		_hitbox_active = false
		golem.shield_bash_hitbox.deactivate()

	if _elapsed >= data.bash_duration:
		golem.shield_bash_hitbox.deactivate()
		golem.start_bash_cooldown()
		state_machine.transition_to(&"Move_Stomp")
