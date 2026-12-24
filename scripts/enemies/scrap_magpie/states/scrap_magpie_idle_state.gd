class_name ScrapMagpieIdleState
extends EnemyState
## Hovers in place until it sees the player.


func enter(_context: Dictionary = {}) -> void:
	(enemy as ScrapMagpieEnemy).fly()
	enemy.movement.stop_horizontal()
	enemy.anim_controller.play(&"Idle", 0.15)


func physics_update(_delta: float) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	if magpie.ai.should_pursue():
		state_machine.transition_to(&"Carry_Move" if magpie.is_loaded else &"Fly_Move")
