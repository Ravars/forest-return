class_name PrismScarabStaggerExposedState
extends EnemyState
## Knocked open: the shell goes dull and every hit reaches the soft core.

const FLIP := 0.7

var _elapsed: float = 0.0
var _settled: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	_settled = false
	enemy.movement.halt_immediately()
	enemy.anim_controller.play_scaled_to_duration(&"Stagger_FlipExposed", FLIP, 0.03, true)
	enemy.emit_vfx_event(&"flipped")


func physics_update(delta: float) -> void:
	_elapsed += delta
	enemy.movement.stop_horizontal()
	if not _settled and _elapsed >= FLIP:
		_settled = true
		enemy.anim_controller.play(&"Exposed_Loop", 0.1)
	if _elapsed >= (enemy as PrismScarabEnemy).scarab_data.exposed_duration:
		enemy.start_attack_cooldown(1.0)
		state_machine.transition_to(&"Prism_Close")
