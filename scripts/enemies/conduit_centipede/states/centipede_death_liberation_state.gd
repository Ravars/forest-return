class_name CentipedeDeathLiberationState
extends EnemyState

var _elapsed: float = 0.0
var _liberated: bool = false


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed = 0.0
	_liberated = false
	boss.disable_combat_collisions()
	boss.deactivate_all_attack_hitboxes()
	boss.clear_ambush_marker()
	boss.movement.halt_immediately()
	boss.anim_controller.play_scaled_to_duration(&"Death_Liberation", boss.boss_data.death_liberation_duration, 0.06, true)


func physics_update(delta: float) -> void:
	if _liberated:
		return
	var boss := enemy as ConduitCentipedeBoss
	_elapsed += delta
	if _elapsed >= boss.boss_data.death_liberation_duration:
		_liberated = true
		boss.plant_liberated.emit(boss)
