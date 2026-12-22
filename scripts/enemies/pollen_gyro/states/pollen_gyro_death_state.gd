extends EnemyState
## Death state for N2 The Pollen-Gyro.

var gyro: PollenGyroEnemy
var _timer: float = 0.0


func enter(_data: Dictionary = {}) -> void:
	gyro = enemy as PollenGyroEnemy
	gyro.movement.halt_immediately()
	gyro.disable_all_pods()
	_timer = gyro.stats.death_duration
	gyro.anim_controller.play(&"Death", 0.05)


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0 and gyro.free_on_death:
		gyro.queue_free()
