extends EnemyState
## Idle state for N3 The Magnet-Wench.

var winch: MagnetWenchEnemy
var _return_left: float = 0.0


func enter(_data: Dictionary = {}) -> void:
	winch = enemy as MagnetWenchEnemy
	winch.is_jammed = false
	winch.clear_telegraph_line()
	winch.clear_active_hook()
	winch.movement.halt_immediately()
	_return_left = 0.0
	if winch.hook_coming_home:
		winch.hook_coming_home = false
		_return_left = winch.anim_controller.get_clip_length(&"Hook_Return")
		winch.anim_controller.play(&"Hook_Return", 0.05)
	else:
		winch.anim_controller.play(&"Idle", 0.1)


func physics_update(delta: float) -> void:
	if _return_left > 0.0:
		_return_left -= delta
		if _return_left <= 0.0:
			winch.anim_controller.play(&"Idle", 0.15)
	if winch.sensor.has_valid_target():
		winch.movement.face_direction(winch.sensor.get_direction_to_target(), delta)
	if winch.ai.should_start_hook():
		state_machine.transition_to(&"Hook_Windup")
