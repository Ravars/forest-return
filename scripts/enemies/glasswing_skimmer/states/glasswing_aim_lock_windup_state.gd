class_name GlasswingAimLockWindupState
extends EnemyState

var _elapsed: float = 0.0
var _locked: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	_elapsed = 0.0
	_locked = false
	sk.movement.halt_immediately()
	if sk.sensor.has_valid_target():
		var dir := sk.sensor.get_direction_to_target()
		sk.set_locked_aim_direction(dir)
		sk.movement.face_direction(dir, 1.0, 100.0)
	sk.set_laser_sight_visible(true)
	sk.anim_controller.play_scaled_to_duration(&"Aim_LockWindup", sk.combat_data.aim_lock_duration, 0.05, true)


func exit() -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	sk.set_laser_sight_visible(false)


func physics_update(delta: float) -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	var data := sk.combat_data
	_elapsed += delta
	if not _locked and _elapsed < data.aim_tracking_lock_time:
		if sk.sensor.has_valid_target():
			var dir := sk.sensor.get_direction_to_target()
			sk.set_locked_aim_direction(dir)
			sk.movement.face_direction(dir, delta, 1.1)
	elif not _locked:
		_locked = true
	if _elapsed >= data.aim_lock_duration:
		state_machine.transition_to(&"NeedleVolley_Fire")
