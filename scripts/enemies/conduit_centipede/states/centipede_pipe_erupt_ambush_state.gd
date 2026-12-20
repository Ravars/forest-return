class_name CentipedePipeEruptAmbushState
extends EnemyState

var _elapsed: float = 0.0
var _hitbox_on: bool = false


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed = 0.0
	_hitbox_on = false
	boss.global_position = boss.ambush_target_pos
	boss.clear_ambush_marker()
	boss.movement.halt_immediately()
	boss.anim_controller.play_scaled_to_duration(&"PipeErupt_Ambush", boss.boss_data.pipe_erupt_duration, 0.04, true)


func exit() -> void:
	(enemy as ConduitCentipedeBoss).erupt_hitbox.deactivate()


func physics_update(delta: float) -> void:
	var boss := enemy as ConduitCentipedeBoss
	var d := boss.boss_data
	_elapsed += delta
	if not _hitbox_on and _elapsed >= d.pipe_erupt_hitbox_start and _elapsed < d.pipe_erupt_hitbox_end:
		_hitbox_on = true
		boss.erupt_hitbox.activate(HitData.create(d.pipe_erupt_damage, HitData.HitStrength.HEAVY, 11.0, Vector3.ZERO, boss))
		boss.spawn_erupt_shockwave_vfx()
	elif _hitbox_on and _elapsed >= d.pipe_erupt_hitbox_end:
		_hitbox_on = false
		boss.erupt_hitbox.deactivate()
	if _elapsed >= d.pipe_erupt_duration:
		boss.erupt_hitbox.deactivate()
		state_machine.transition_to(&"Idle_CoilBreath")
