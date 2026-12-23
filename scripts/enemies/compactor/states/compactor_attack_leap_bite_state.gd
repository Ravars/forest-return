class_name CompactorAttackLeapBiteState
extends EnemyState
## 0.35s Active Lunge Bite.
## Launches forward with an impulse arc, enables jaw Hitbox3D only during the mid-air clamp
## window (0.08s - 0.22s), and has hyper-armor (uninterruptible unless lethal).

var _elapsed: float = 0.0
var _lunge_direction: Vector3 = Vector3.FORWARD
var _hitbox_triggered: bool = false
var _connected: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var compactor := enemy as CompactorEnemy
	var attack := compactor.leap_bite_attack
	_elapsed = 0.0
	_hitbox_triggered = false
	_connected = false
	if not compactor.jaw_hitbox.hit_landed.is_connected(_on_bite_landed):
		compactor.jaw_hitbox.hit_landed.connect(_on_bite_landed)

	_lunge_direction = context.get("lunge_direction", compactor.movement.get_forward())
	if _lunge_direction.length_squared() < 0.0001:
		_lunge_direction = compactor.movement.get_forward()
	_lunge_direction = _lunge_direction.normalized()

	compactor.set_player_body_passthrough(true)
	compactor.movement.face_direction(_lunge_direction, 1.0, 20.0)
	compactor.movement.apply_impulse(
		_lunge_direction * attack.lunge_speed,
		attack.lunge_vertical_impulse,
		6.5
	)
	compactor.anim_controller.play_scaled_to_duration(
		&"Attack_LeapBite",
		attack.active_duration,
		0.03,
		true
	)
	compactor.emit_vfx_event(&"leap_bite_launch", {"direction": _lunge_direction})


func exit() -> void:
	var compactor := enemy as CompactorEnemy
	if compactor.jaw_hitbox.hit_landed.is_connected(_on_bite_landed):
		compactor.jaw_hitbox.hit_landed.disconnect(_on_bite_landed)
	compactor.jaw_hitbox.deactivate()
	compactor.set_player_body_passthrough(false)


func _on_bite_landed(target_hurtbox: Hurtbox3D, _hit_data: HitData) -> void:
	_connected = true
	enemy.emit_vfx_event(&"bite_landed", {"position": target_hurtbox.global_position + Vector3(0.0, 0.7, 0.0)})


func physics_update(delta: float) -> void:
	var compactor := enemy as CompactorEnemy
	var attack := compactor.leap_bite_attack
	_elapsed += delta

	if not _hitbox_triggered and _elapsed >= attack.hitbox_start_time and _elapsed < attack.hitbox_end_time:
		_hitbox_triggered = true
		var hit_data := attack.build_hit_data(_lunge_direction, compactor)
		compactor.jaw_hitbox.activate(hit_data)
		compactor.emit_vfx_event(&"jaw_clamp", {})

	if compactor.jaw_hitbox.is_active() and _elapsed >= attack.hitbox_end_time:
		compactor.jaw_hitbox.deactivate()

	if _elapsed >= attack.active_duration:
		state_machine.transition_to(&"Attack_Recovery", {"missed": not _connected})
