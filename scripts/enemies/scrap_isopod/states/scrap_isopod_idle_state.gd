class_name ScrapIsopodIdleState
extends EnemyState
## Unarmored Ready / Scan state.


func enter(_context: Dictionary = {}) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	isopod.set_armored_curl(false)
	isopod.movement.stop_horizontal()
	isopod.anim_controller.play(&"Idle", 0.1)


func physics_update(_delta: float) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	if isopod.ai.should_pursue():
		state_machine.transition_to(&"Move_Skitter")
