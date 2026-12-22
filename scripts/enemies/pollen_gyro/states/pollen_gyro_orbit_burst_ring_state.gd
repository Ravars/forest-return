extends EnemyState
## Flings expanding radial seed-orb rings outward from every surviving pod.

var gyro: PollenGyroEnemy
var _timer: float = 0.0
var _waves_remaining: int = 0
var _wave_interval: float = 0.25
var _next_wave_timer: float = 0.0


func enter(_data: Dictionary = {}) -> void:
	gyro = enemy as PollenGyroEnemy
	gyro.movement.halt_immediately()
	gyro.target_orbit_radius = gyro.orbit_data.idle_orbit_radius * 1.15
	gyro.orbit_spin_multiplier = 1.4
	_timer = gyro.orbit_data.burst_duration
	_waves_remaining = maxi(gyro.orbit_data.shots_per_active_pod, 1)
	_wave_interval = gyro.orbit_data.burst_duration / float(_waves_remaining + 1)
	_next_wave_timer = 0.0
	gyro.anim_controller.play(&"Orbit_BurstRing", 0.06)


func physics_update(delta: float) -> void:
	if _waves_remaining > 0:
		_next_wave_timer -= delta
		if _next_wave_timer <= 0.0:
			gyro.fire_radial_ring_wave()
			_waves_remaining -= 1
			_next_wave_timer = _wave_interval

	_timer -= delta
	if _timer <= 0.0:
		gyro.start_attack_cooldown(gyro.orbit_data.attack_cooldown)
		state_machine.transition_to(&"Idle_Hover")
