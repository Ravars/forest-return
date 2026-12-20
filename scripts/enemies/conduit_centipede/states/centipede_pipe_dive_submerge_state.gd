class_name CentipedePipeDiveSubmergeState
extends EnemyState

var _elapsed: float = 0.0
var _marker_placed: bool = false


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed = 0.0
	_marker_placed = false
	boss.ai.start_pipe_cd()
	boss.deactivate_all_attack_hitboxes()
	boss.hurtbox.invulnerable = true
	boss.movement.halt_immediately()
	boss.anim_controller.play_scaled_to_duration(&"PipeDive_Submerge", boss.boss_data.pipe_dive_duration, 0.05, true)


func exit() -> void:
	var boss := enemy as ConduitCentipedeBoss
	if not boss.health.is_dead:
		boss.hurtbox.invulnerable = false


func physics_update(delta: float) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed += delta
	if not _marker_placed and _elapsed >= boss.boss_data.pipe_dive_duration * 0.45:
		_marker_placed = true
		var pos := boss.sensor.target.global_position if boss.sensor.has_valid_target() else boss.global_position
		boss.spawn_ambush_marker(pos)
	if _elapsed >= boss.boss_data.pipe_dive_duration:
		state_machine.transition_to(&"PipeErupt_Ambush")
