extends EnemyState
## Stagger recoil triggered when 2 glass seed-pods are shattered, breaking ring symmetry.

var gyro: PollenGyroEnemy
var _timer: float = 0.0


func enter(_data: Dictionary = {}) -> void:
	gyro = enemy as PollenGyroEnemy
	gyro.movement.halt_immediately()
	gyro.set_pods_telegraph_flash(false)
	gyro.target_orbit_radius = gyro.orbit_data.idle_orbit_radius
	gyro.orbit_spin_multiplier = 0.35
	_timer = gyro.orbit_data.recoil_duration
	gyro.anim_controller.play(&"PodBreak_Recoil", 0.06)


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		gyro.start_state_delay(0.45)
		state_machine.transition_to(&"Idle_Hover")
