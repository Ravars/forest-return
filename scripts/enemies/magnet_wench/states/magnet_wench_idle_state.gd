extends EnemyState
## Idle state for N3 The Magnet-Wench.

var winch: MagnetWenchEnemy


func enter(_data: Dictionary = {}) -> void:
	winch = enemy as MagnetWenchEnemy
	winch.is_jammed = false
	winch.clear_telegraph_line()
	winch.clear_active_hook()
	winch.movement.halt_immediately()
	winch.anim_controller.play(&"Idle", 0.1)


func physics_update(delta: float) -> void:
	if winch.sensor.has_valid_target():
		winch.movement.face_direction(winch.sensor.get_direction_to_target(), delta)
	if winch.ai.should_start_hook():
		state_machine.transition_to(&"Hook_Windup")
