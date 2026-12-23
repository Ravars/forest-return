class_name CrateDropperDropTelegraphState
extends EnemyState
## Glides over the player while the landing disc follows them; the disc locks before the load falls.

var _elapsed: float = 0.0
var _landing: Vector3 = Vector3.ZERO
var _locked: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var dropper := enemy as CrateDropperEnemy
	_elapsed = 0.0
	_locked = false
	_landing = dropper.sensor.target.global_position if dropper.sensor.has_valid_target() else dropper.global_position
	dropper.ai.note_drop_started()
	dropper.set_flight_height(dropper.drop_data.drop_height)
	dropper.anim_controller.play_scaled_to_duration(&"Drop_Telegraph", dropper.drop_data.telegraph_duration, 0.08, true)
	_show()


func exit() -> void:
	var dropper := enemy as CrateDropperEnemy
	# Still there while the load falls; gone at once if the drop was broken off.
	dropper.vfx.clear_disc(dropper.drop_data.fall_duration if _elapsed >= dropper.drop_data.telegraph_duration else 0.0)


func physics_update(delta: float) -> void:
	var dropper := enemy as CrateDropperEnemy
	var data := dropper.drop_data
	_elapsed += delta
	if not _locked:
		if dropper.sensor.has_valid_target():
			_landing = dropper.sensor.target.global_position
		if _elapsed >= data.lock_time:
			_locked = true
			dropper.emit_vfx_event(&"drop_locked", {})
	_show()
	var to_spot := _landing - dropper.global_position
	to_spot.y = 0.0
	var speed := minf(to_spot.length() * 6.0, data.glide_speed)
	dropper.movement.set_move_direction(to_spot, speed / maxf(dropper.stats.move_speed, 0.1), 3.5)
	dropper.movement.face_direction(to_spot, delta)
	if _elapsed >= data.telegraph_duration:
		state_machine.transition_to(&"Drop_Release", {"landing": _landing})


func _show() -> void:
	var dropper := enemy as CrateDropperEnemy
	dropper.vfx.show_disc(Vector3(_landing.x, dropper.global_position.y, _landing.z), _locked)
