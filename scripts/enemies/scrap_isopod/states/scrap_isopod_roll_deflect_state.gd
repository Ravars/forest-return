class_name ScrapIsopodRollDeflectState
extends EnemyState
## 0.20s Light-Hit Clang stutter-jolt while curled.
## Negates light frontal damage; the ball hangs for a beat, then resumes Roll_AttackLoop the way it was knocked.
## Still crackable by Strong/Heavy hits.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	_elapsed = 0.0
	isopod.set_armored_curl(true)
	isopod.movement.face_direction(isopod.active_roll_direction, 1.0, 20.0)
	# Brief stutter slowdown while preserving roll momentum direction.
	isopod.movement.apply_impulse(isopod.active_roll_direction * (isopod.roll_attack.roll_speed * 0.3), 0.0, 14.0)
	isopod.anim_controller.play_scaled_to_duration(
		&"Roll_Deflect",
		isopod.roll_attack.deflect_duration,
		0.02,
		true
	)


func physics_update(delta: float) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	_elapsed += delta
	if _elapsed >= isopod.roll_attack.deflect_duration:
		state_machine.transition_to(&"Roll_AttackLoop")
