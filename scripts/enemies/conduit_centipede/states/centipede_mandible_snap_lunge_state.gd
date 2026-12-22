class_name CentipedeMandibleSnapLungeState
extends EnemyState

var _elapsed: float = 0.0
var _hitbox_on: bool = false
var _lunge_fired: bool = false
var _dir: Vector3 = Vector3.FORWARD


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed = 0.0
	_hitbox_on = false
	_lunge_fired = false
	boss.ai.start_mandible_cd()
	boss.movement.halt_immediately()
	if boss.sensor.has_valid_target():
		_dir = boss.sensor.get_direction_to_target()
		boss.movement.face_direction(_dir, 1.0, 100.0)
	else:
		_dir = boss.movement.get_forward()
	boss.set_player_body_passthrough(true)
	boss.anim_controller.play_scaled_to_duration(&"Mandible_SnapLunge", boss.boss_data.mandible_duration, 0.05, true)


func exit() -> void:
	var boss := enemy as ConduitCentipedeBoss
	boss.mandible_hitbox.deactivate()
	boss.set_player_body_passthrough(false)


func physics_update(delta: float) -> void:
	var boss := enemy as ConduitCentipedeBoss
	var d := boss.boss_data
	_elapsed += delta
	# Wait for viper coil anticipation before snapping forward!
	if not _lunge_fired and _elapsed >= d.mandible_hitbox_start * 0.85:
		_lunge_fired = true
		boss.movement.apply_impulse(_dir * 12.0, 0.0, 11.0)
	if boss.global_position.y < 0.0:
		boss.global_position.y = 0.0
	if not _hitbox_on and _elapsed >= d.mandible_hitbox_start and _elapsed < d.mandible_hitbox_end:
		_hitbox_on = true
		boss.mandible_hitbox.activate(HitData.create(d.mandible_damage, HitData.HitStrength.HEAVY, 9.0, _dir, boss))
	elif _hitbox_on and _elapsed >= d.mandible_hitbox_end:
		_hitbox_on = false
		boss.mandible_hitbox.deactivate()
	if _elapsed >= d.mandible_duration:
		boss.mandible_hitbox.deactivate()
		state_machine.transition_to(&"Idle_CoilBreath")
