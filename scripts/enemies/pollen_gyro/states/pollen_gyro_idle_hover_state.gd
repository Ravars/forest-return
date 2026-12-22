extends EnemyState
## Mid-distance hover & strafe state for N2 The Pollen-Gyro.

var gyro: PollenGyroEnemy


func enter(_data: Dictionary = {}) -> void:
	gyro = enemy as PollenGyroEnemy
	gyro.target_orbit_radius = gyro.orbit_data.idle_orbit_radius
	gyro.orbit_spin_multiplier = 1.0
	gyro.set_pods_telegraph_flash(false)
	gyro.anim_controller.play(&"Idle_Hover", 0.12)


func physics_update(delta: float) -> void:
	var move_dir := gyro.ai.compute_hover_move_direction()
	if move_dir.length_squared() > 0.001:
		gyro.movement.set_move_direction(move_dir)
	else:
		gyro.movement.stop_horizontal()

	if gyro.sensor.has_valid_target():
		gyro.movement.face_direction(gyro.sensor.get_direction_to_target(), delta)

	if gyro.ai.should_start_orbit_burst():
		state_machine.transition_to(&"Orbit_Contract")
