class_name SaguaroBruiserWindupState
extends EnemyState
## Draws the shape of the blow and raises the arm. It does not turn any more: step out of the shape.

## Hook, Slam or Clap.
@export var attack: StringName = &"Hook"

var _remaining: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var bruiser := enemy as SaguaroBruiserEnemy
	_remaining = bruiser.windup_time(attack)
	bruiser.movement.halt_immediately()
	if bruiser.sensor.has_valid_target():
		bruiser.movement.face_direction(bruiser.sensor.get_direction_to_target(), 1.0, 20.0)
	bruiser.vfx.show_attack(attack)
	bruiser.anim_controller.play_scaled_to_duration(StringName(attack + "_Windup"), _remaining, 0.08, true)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(attack)
