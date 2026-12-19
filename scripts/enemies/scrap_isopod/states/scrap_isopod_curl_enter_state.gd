class_name ScrapIsopodCurlEnterState
extends EnemyState
## 0.45s Armor Lock Prep.
## Tracks player while curling into a sphere; heavy hit before lock interrupts.
## Armor deflection activates once plates finish locking into Roll_ChargeWindup.

var _elapsed: float = 0.0
var _aim_direction: Vector3 = Vector3.FORWARD


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	_elapsed = 0.0
	isopod.set_armored_curl(false)
	isopod.movement.halt_immediately()

	_aim_direction = isopod.sensor.get_direction_to_target()
	if _aim_direction.length_squared() < 0.0001:
		_aim_direction = isopod.movement.get_forward()

	isopod.anim_controller.play_scaled_to_duration(
		&"Curl_Enter",
		isopod.roll_attack.curl_enter_duration,
		0.05,
		true
	)
	isopod.emit_vfx_event(&"curl_seam_flare", {"color": Color.html("#FF6B2B")})


func physics_update(delta: float) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	_elapsed += delta

	if isopod.sensor.has_valid_target():
		var dir := isopod.sensor.get_direction_to_target()
		if dir.length_squared() > 0.0001:
			_aim_direction = dir
			isopod.movement.face_direction(_aim_direction, delta, 1.5)

	if _elapsed >= isopod.roll_attack.curl_enter_duration:
		isopod.reset_roll_session(_aim_direction)
		state_machine.transition_to(&"Roll_ChargeWindup")
