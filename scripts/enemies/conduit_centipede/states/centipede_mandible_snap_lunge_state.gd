class_name CentipedeMandibleSnapLungeState
extends EnemyState

var _elapsed: float = 0.0
var _hitbox_on: bool = false
var _dir: Vector3 = Vector3.FORWARD


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed = 0.0
	_hitbox_on = false
	boss.ai.start_mandible_cd()
	if boss.sensor.has_valid_target():
		_dir = boss.sensor.get_direction_to_target()
		boss.movement.face_direction(_dir, 1.0, 100.0)
	else:
		_dir = boss.movement.get_forward()
	boss.movement.apply_impulse(_dir * 10.0, 0.0, 10.0)
	boss.anim_controller.play_scaled_to_duration(&"Mandible_SnapLunge", boss.boss_data.mandible_duration, 0.05, true)


func exit() -> void:
	(enemy as ConduitCentipedeBoss).mandible_hitbox.deactivate()


func physics_update(delta: float) -> void:
	var boss := enemy as ConduitCentipedeBoss
	var d := boss.boss_data
	_elapsed += delta
	if not _hitbox_on and _elapsed >= d.mandible_hitbox_start and _elapsed < d.mandible_hitbox_end:
		_hitbox_on = true
		boss.mandible_hitbox.activate(HitData.create(d.mandible_damage, HitData.HitStrength.HEAVY, 9.0, _dir, boss))
	elif _hitbox_on and _elapsed >= d.mandible_hitbox_end:
		_hitbox_on = false
		boss.mandible_hitbox.deactivate()
	if _elapsed >= d.mandible_duration:
		boss.mandible_hitbox.deactivate()
		state_machine.transition_to(&"Idle_CoilBreath")
