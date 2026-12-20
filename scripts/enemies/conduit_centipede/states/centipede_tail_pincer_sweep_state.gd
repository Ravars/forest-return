class_name CentipedeTailPincerSweepState
extends EnemyState

var _elapsed: float = 0.0
var _hitbox_on: bool = false
var _dir: Vector3 = Vector3.FORWARD


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed = 0.0
	_hitbox_on = false
	boss.ai.start_tail_cd()
	boss.movement.halt_immediately()
	_dir = boss.sensor.get_direction_to_target() if boss.sensor.has_valid_target() else boss.movement.get_forward()
	boss.movement.face_direction(_dir, 1.0, 100.0)
	boss.anim_controller.play_scaled_to_duration(&"TailPincer_Sweep", boss.boss_data.tail_duration, 0.05, true)


func exit() -> void:
	(enemy as ConduitCentipedeBoss).tail_sweep_hitbox.deactivate()


func physics_update(delta: float) -> void:
	var boss := enemy as ConduitCentipedeBoss
	var d := boss.boss_data
	_elapsed += delta
	if not _hitbox_on and _elapsed >= d.tail_hitbox_start and _elapsed < d.tail_hitbox_end:
		_hitbox_on = true
		boss.tail_sweep_hitbox.activate(HitData.create(d.tail_damage, HitData.HitStrength.MID, 8.5, _dir, boss))
	elif _hitbox_on and _elapsed >= d.tail_hitbox_end:
		_hitbox_on = false
		boss.tail_sweep_hitbox.deactivate()
	if _elapsed >= d.tail_duration:
		boss.tail_sweep_hitbox.deactivate()
		state_machine.transition_to(&"Idle_CoilBreath")
