class_name PitcherMortarHitReactState
extends EnemyState
## 0.25s Rubberized vessel wobble while brass tripod stays planted.

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var mortar := enemy as PitcherMortarEnemy
	_elapsed = 0.0
	mortar.movement.halt_immediately()
	mortar.anim_controller.play_scaled_to_duration(
		&"Hit_React",
		mortar.stats.hit_react_duration,
		0.03,
		true
	)
	mortar.emit_vfx_event(&"pitcher_mortar_hit_react", {})


func physics_update(delta: float) -> void:
	var mortar := enemy as PitcherMortarEnemy
	_elapsed += delta
	if _elapsed >= mortar.stats.hit_react_duration:
		state_machine.transition_to(&"Idle")
