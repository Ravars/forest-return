class_name GlasswingDiveStingMeleeState
extends EnemyState

var _elapsed: float = 0.0
var _hitbox_active: bool = false
var _dir: Vector3 = Vector3.FORWARD


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	_elapsed = 0.0
	_hitbox_active = false
	if sk.sensor.has_valid_target():
		_dir = sk.sensor.get_direction_to_target()
		sk.movement.face_direction(_dir, 1.0, 100.0)
	else:
		_dir = sk.movement.get_forward()
	sk.set_player_body_passthrough(true)
	sk.movement.apply_impulse(_dir * 7.5, 0.0, 10.0)
	sk.anim_controller.play_scaled_to_duration(&"DiveSting_Melee", sk.combat_data.dive_duration, 0.04, true)
	sk.emit_vfx_event(&"skimmer_dive_start", {"direction": _dir})


func exit() -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	sk.dive_hitbox.deactivate()
	sk.set_player_body_passthrough(false)


func physics_update(delta: float) -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	var data := sk.combat_data
	_elapsed += delta
	if not _hitbox_active and _elapsed >= data.dive_hitbox_start and _elapsed < data.dive_hitbox_end:
		_hitbox_active = true
		sk.dive_hitbox.activate(HitData.create(data.dive_damage, HitData.HitStrength.MID, 6.0, _dir, sk))
		sk.emit_vfx_event(&"skimmer_dive_sting", {"direction": _dir})
	elif _hitbox_active and _elapsed >= data.dive_hitbox_end:
		_hitbox_active = false
		sk.dive_hitbox.deactivate()
	if _elapsed >= data.dive_duration:
		sk.dive_hitbox.deactivate()
		sk.start_dive_cooldown()
		state_machine.transition_to(&"StrafeDash_Burst")
