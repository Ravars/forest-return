class_name VialHaulerDeathState
extends EnemyState
## 0.85s Collapse onto wire rack shattering remaining vials in fizzling lime vapor.

signal death_animation_completed

var _elapsed: float = 0.0
var _finished: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var hauler := enemy as VialHaulerEnemy
	_elapsed = 0.0
	_finished = false

	hauler.clear_salvo_telegraphs()
	hauler.disable_combat_collisions()
	hauler.movement.halt_immediately()

	hauler.anim_controller.play_scaled_to_duration(
		&"Death",
		hauler.stats.death_duration,
		0.05,
		true
	)
	hauler.emit_vfx_event(&"vial_hauler_death", {
		"mist_color": VialHaulerEnemy.COLOR_CHEMICAL_LIME,
	})


func physics_update(delta: float) -> void:
	if _finished:
		return
	var hauler := enemy as VialHaulerEnemy
	_elapsed += delta
	if _elapsed >= hauler.stats.death_duration:
		_finished = true
		death_animation_completed.emit()
		if hauler.free_on_death:
			hauler.queue_free()
