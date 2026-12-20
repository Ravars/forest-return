class_name SapSiphonIdleHoverState
extends EnemyState
## Hovering ready stance with downward Bio-Mint floor spotlight.


func enter(_context: Dictionary = {}) -> void:
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle_Hover", 0.12)


func physics_update(delta: float) -> void:
	var siphon := enemy as SapSiphonEnemy
	if not siphon.ai.is_active_combat():
		return

	if siphon.ai.should_flee_from_player():
		state_machine.transition_to(&"Move_Flee")
		return

	var ally := siphon.ai.find_best_ally_to_tether()
	if ally != null:
		if siphon.ai.can_start_tether_on(ally):
			state_machine.transition_to(&"Tether_Windup", {"ally": ally})
			return
		state_machine.transition_to(&"Move_Glide")
		return

	if siphon.sensor.has_valid_target():
		siphon.movement.face_direction(siphon.sensor.get_direction_to_target(), delta)
