class_name TumbleDroneRollWindupState
extends EnemyState
## Spins up on the spot over a drawn lane. A heavy hit already sends it off.

func can_be_interrupted_by_light_hit() -> bool:
	return false


var _remaining: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var drone := enemy as TumbleDroneEnemy
	_remaining = drone.drone_data.windup_duration
	drone.movement.stop_horizontal()
	drone.anim_controller.play_scaled_to_duration(&"Roll_Windup", _remaining, 0.05, true)
	drone.aim_roll()
	drone.vfx.show_lane()


func physics_update(delta: float) -> void:
	_remaining -= delta
	enemy.movement.face_direction((enemy as TumbleDroneEnemy).roll_direction, delta, 2.0)
	if _remaining <= 0.0:
		state_machine.transition_to(&"Roll_AttackLoop")
