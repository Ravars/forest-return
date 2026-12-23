class_name CentipedeDeathLiberationState
extends CentipedeState

var _liberated: bool = false


func _begin(_context: Dictionary) -> void:
	_liberated = false
	boss.set_submerged(false)
	boss.disable_combat_collisions()
	boss.deactivate_all_attack_hitboxes()
	boss.clear_ambush_marker()
	boss.anim_controller.play_scaled_to_duration(&"Death_Liberation", data.death_liberation_duration, 0.06, true)


func _tick(_delta: float) -> void:
	if not _liberated and elapsed >= data.death_liberation_duration:
		_liberated = true
		boss.plant_liberated.emit(boss)
