class_name VialHaulerSalvoReloadState
extends EnemyState
## 0.50s Recovery / Punish: Reaches back toward wire rack to pull a fresh flask.

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var hauler := enemy as VialHaulerEnemy
	_elapsed = 0.0
	hauler.movement.halt_immediately()
	hauler.start_attack_cooldown(hauler.salvo_data.cooldown)
	hauler.anim_controller.play_scaled_to_duration(
		&"Salvo_Reload",
		hauler.salvo_data.salvo_reload_duration,
		0.05,
		true
	)


func physics_update(delta: float) -> void:
	var hauler := enemy as VialHaulerEnemy
	_elapsed += delta
	if _elapsed >= hauler.salvo_data.salvo_reload_duration:
		hauler.start_state_delay()
		if hauler.is_rack_broken:
			state_machine.transition_to(&"Panic_Run")
		elif hauler.ai.should_retreat():
			state_machine.transition_to(&"Move_Retreat")
		else:
			state_machine.transition_to(&"Move_Strut")
