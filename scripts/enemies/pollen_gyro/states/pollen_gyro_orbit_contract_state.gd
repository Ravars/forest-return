extends EnemyState
## 0.6s Windup telegraph: orbit tightens inward rapidly and surviving glass pods flash solar gold.

var gyro: PollenGyroEnemy
var _timer: float = 0.0


func enter(_data: Dictionary = {}) -> void:
	gyro = enemy as PollenGyroEnemy
	gyro.movement.halt_immediately()
	gyro.target_orbit_radius = gyro.orbit_data.contract_orbit_radius
	gyro.orbit_spin_multiplier = gyro.orbit_data.contract_spin_multiplier
	gyro.set_pods_telegraph_flash(true)
	_timer = gyro.orbit_data.contract_duration
	gyro.anim_controller.play(&"Orbit_Contract", 0.08)


func exit() -> void:
	if gyro != null:
		gyro.set_pods_telegraph_flash(false)


func physics_update(delta: float) -> void:
	if gyro.sensor.has_valid_target():
		gyro.movement.face_direction(gyro.sensor.get_direction_to_target(), delta)
	_timer -= delta
	if _timer <= 0.0:
		state_machine.transition_to(&"Orbit_BurstRing")
