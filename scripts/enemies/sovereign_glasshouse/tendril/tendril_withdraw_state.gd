class_name TendrilWithdrawState
extends EnemyState
## Slips back down the pipe when it is worn out or the fight is over.


const DURATION := 0.6

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	enemy.hurtbox.invulnerable = true
	enemy.anim_controller.play(&"Withdraw", 0.08, 1.0, true)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= DURATION:
		enemy.queue_free()
