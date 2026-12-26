class_name SaguaroBruiserStrikeState
extends EnemyState
## The blow lands where it was drawn.

const IMPACT := 0.10
const DURATION := 0.35

## Hook, Slam or Clap.
@export var attack: StringName = &"Hook"

var _elapsed: float = 0.0
var _landed: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	_landed = false
	enemy.anim_controller.play_scaled_to_duration(attack, DURATION, 0.02, true)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if not _landed and _elapsed >= IMPACT:
		_landed = true
		(enemy as SaguaroBruiserEnemy).strike(attack)
	if _elapsed >= DURATION:
		state_machine.transition_to(&"Recover")
