class_name PollenGyroAIController
extends Node
## AI decision controller for N2 The Pollen-Gyro.
## Maintains strict mid-distance (backpedals if player is too close, approaches slowly if too far,
## strafes calmly in preferred band) and triggers Orbit_Contract -> Orbit_BurstRing.

var gyro: PollenGyroEnemy
var _strafe_sign: float = 1.0


func setup(p_gyro: PollenGyroEnemy) -> void:
	gyro = p_gyro
	_strafe_sign = 1.0 if randf() > 0.5 else -1.0


func compute_hover_move_direction() -> Vector3:
	if gyro == null or not gyro.sensor.is_aggroed or not gyro.sensor.has_valid_target():
		return Vector3.ZERO
	var dist := gyro.sensor.get_distance_to_target()
	var to_target := gyro.sensor.get_direction_to_target()
	if to_target.length_squared() < 0.001:
		return Vector3.ZERO

	var strafe := Vector3(-to_target.z, 0.0, to_target.x) * _strafe_sign
	if dist < gyro.orbit_data.preferred_min_range:
		# Backpedal smoothly away from player while strafing (never charges!)
		return (-to_target * 0.85 + strafe * 0.45).normalized()
	if dist > gyro.orbit_data.preferred_max_range:
		return (to_target * 0.75 + strafe * 0.45).normalized()
	return strafe.normalized() * 0.6


func should_start_orbit_burst() -> bool:
	if gyro == null or gyro.health.is_dead:
		return false
	if not gyro.is_attack_ready():
		return false
	if gyro.get_active_pod_count() <= 0:
		return false
	if not gyro.sensor.is_aggroed or not gyro.sensor.has_valid_target():
		return false
	return gyro.sensor.get_distance_to_target() <= gyro.orbit_data.fire_range
