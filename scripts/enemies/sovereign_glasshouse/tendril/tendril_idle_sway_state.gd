class_name TendrilIdleSwayState
extends EnemyState
## Sways, turns after the player and bites once they come into reach.


func enter(_context: Dictionary = {}) -> void:
	enemy.anim_controller.play(&"Idle_Sway", 0.15)


func physics_update(delta: float) -> void:
	var tendril := enemy as SovereignTendril
	tendril.movement.stop_horizontal()
	if tendril.is_worn_out():
		state_machine.transition_to(&"Withdraw")
		return
	if not tendril.sensor.has_valid_target():
		return
	tendril.movement.face_direction(tendril.sensor.get_direction_to_target(), delta)
	if tendril.is_attack_ready() and tendril.sensor.get_distance_to_target() <= tendril.boss_data.tendril_reach + 0.4:
		state_machine.transition_to(&"Snap")
