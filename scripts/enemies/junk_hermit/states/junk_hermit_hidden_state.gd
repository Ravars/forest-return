class_name JunkHermitHiddenState
extends EnemyState
## Plays dead under the shell, eyes still lit, until the player is close or it is time to creep on.

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_elapsed = randf_range(-0.3, 0.3)
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Hidden", 0.12)


func physics_update(delta: float) -> void:
	var hermit := enemy as JunkHermitEnemy
	if hermit.shell == JunkHermitEnemy.Shell.NONE:
		state_machine.transition_to(&"Naked_Run")
		return
	if not hermit.ai.is_engaged():
		return
	# Shuffles round so its lamps face the player.
	hermit.movement.face_direction(hermit.sensor.get_direction_to_target(), delta, 0.35)
	_elapsed += delta
	if hermit.ai.should_slam():
		state_machine.transition_to(&"Slam_Windup")
	elif _elapsed >= hermit.hermit_data.hide_time and hermit.sensor.get_distance_to_target() > hermit.hermit_data.trigger_range:
		state_machine.transition_to(&"Peek")
