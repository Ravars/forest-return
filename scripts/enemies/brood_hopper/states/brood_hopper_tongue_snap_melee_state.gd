class_name BroodHopperTongueSnapMeleeState
extends EnemyState

var _elapsed: float = 0.0
var _hitbox_active: bool = false
var _dir: Vector3 = Vector3.FORWARD


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var hopper := enemy as BroodHopperEnemy
	_elapsed = 0.0
	_hitbox_active = false
	hopper.movement.halt_immediately()
	if hopper.sensor.has_valid_target():
		_dir = hopper.sensor.get_direction_to_target()
		hopper.movement.face_direction(_dir, 1.0, 100.0)
	else:
		_dir = hopper.movement.get_forward()
	hopper.anim_controller.play_scaled_to_duration(&"TongueSnap_Melee", hopper.spawn_data.tongue_duration, 0.04, true)


func exit() -> void:
	var hopper := enemy as BroodHopperEnemy
	hopper.tongue_hitbox.deactivate()


func physics_update(delta: float) -> void:
	var hopper := enemy as BroodHopperEnemy
	var data := hopper.spawn_data
	_elapsed += delta

	if not _hitbox_active and _elapsed >= data.tongue_hitbox_start and _elapsed < data.tongue_hitbox_end:
		_hitbox_active = true
		hopper.tongue_hitbox.activate(HitData.create(data.tongue_damage, HitData.HitStrength.LIGHT, 5.0, _dir, hopper))
	elif _hitbox_active and _elapsed >= data.tongue_hitbox_end:
		_hitbox_active = false
		hopper.tongue_hitbox.deactivate()

	if _elapsed >= data.tongue_duration:
		hopper.tongue_hitbox.deactivate()
		hopper.start_tongue_cooldown()
		state_machine.transition_to(&"Move_SmallHop")
