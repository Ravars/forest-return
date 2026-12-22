extends EnemyState
## Hit reaction state for N2 The Pollen-Gyro.

var gyro: PollenGyroEnemy
var _timer: float = 0.0


func enter(_data: Dictionary = {}) -> void:
	gyro = enemy as PollenGyroEnemy
	gyro.movement.halt_immediately()
	gyro.set_pods_telegraph_flash(false)
	_timer = gyro.stats.hit_react_duration
	gyro.anim_controller.play(&"Hit_React", 0.05)


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		gyro.start_state_delay(0.35)
		state_machine.transition_to(&"Idle_Hover")
