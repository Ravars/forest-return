extends EnemyState
## Idle state for N1 The Sprinkler-Spire.

var spire: SprinklerSpireEnemy


func enter(_data: Dictionary = {}) -> void:
	spire = enemy as SprinklerSpireEnemy
	spire.is_overheated = false
	spire.clear_telegraph_lines()
	spire.movement.halt_immediately()
	spire.anim_controller.play(&"Idle", 0.1)


func physics_update(_delta: float) -> void:
	if spire.ai.should_start_spin():
		state_machine.transition_to(&"Spin_Windup")
