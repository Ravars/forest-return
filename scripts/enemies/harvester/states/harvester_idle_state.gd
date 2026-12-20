class_name HarvesterIdleState
extends EnemyState
## Boss threat/decision hub between attacks.

var _decision_delay: float = 0.35
var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as HarvesterBoss
	_elapsed = 0.0
	boss.movement.stop_horizontal()
	boss.anim_controller.play(&"Idle", 0.12)


func physics_update(delta: float) -> void:
	var boss := enemy as HarvesterBoss
	if boss.pending_phase2_transition and boss.current_phase < 2:
		state_machine.transition_to(&"P2_Transition_OpenFurnace")
		return

	if not boss.sensor.has_valid_target():
		return

	boss.movement.face_direction(boss.sensor.get_direction_to_target(), delta, 0.9)
	_elapsed += delta
	var wait_time := boss.boss_data.post_attack_idle_delay if boss.boss_data != null else _decision_delay
	if _elapsed < wait_time:
		return

	var next_attack := boss.ai.choose_next_attack()
	if not next_attack.is_empty():
		state_machine.transition_to(next_attack)
	else:
		state_machine.transition_to(&"Move_TreadRoll")
