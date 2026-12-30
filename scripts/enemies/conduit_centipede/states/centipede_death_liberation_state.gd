class_name CentipedeDeathLiberationState
extends CentipedeState

var _liberated: bool = false
var _duration: float = 0.0


func _begin(_context: Dictionary) -> void:
	_liberated = false
	boss.set_submerged(false)
	boss.disable_combat_collisions()
	boss.deactivate_all_attack_hitboxes()
	boss.clear_ambush_marker()
	boss.frees_plant = BossShutdown.is_first_victory(boss)
	_duration = data.death_liberation_duration if boss.frees_plant else BossShutdown.DURATION
	if not boss.frees_plant:
		BossShutdown.play(boss, &"Stagger_Overheat", 0.45, 2.0)
		return
	boss.anim_controller.play_scaled_to_duration(&"Death_Liberation", data.death_liberation_duration, 0.06, true)


func _tick(_delta: float) -> void:
	if not _liberated and elapsed >= _duration:
		_liberated = true
		boss.plant_liberated.emit(boss)
