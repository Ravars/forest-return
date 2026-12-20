class_name CentipedeAcidVentBarrageState
extends EnemyState

var _elapsed: float = 0.0
var _vented: bool = false


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed = 0.0
	_vented = false
	boss.ai.start_acid_cd()
	boss.movement.halt_immediately()
	boss.anim_controller.play_scaled_to_duration(&"AcidVent_Barrage", boss.boss_data.acid_vent_duration, 0.06, true)


func physics_update(delta: float) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed += delta
	if not _vented and _elapsed >= 0.45:
		_vented = true
		boss.spawn_acid_vent_clouds()
	if _elapsed >= boss.boss_data.acid_vent_duration:
		state_machine.transition_to(&"Idle_CoilBreath")
