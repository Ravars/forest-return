class_name VialHaulerSalvoWindupState
extends EnemyState
## 0.60s Anticipation: Headlights flare warm yellow, spawns 3 staggered circular #AEE81E splash decals.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var hauler := enemy as VialHaulerEnemy
	_elapsed = 0.0
	hauler.movement.halt_immediately()
	if hauler.sensor.has_valid_target():
		hauler.movement.face_direction(hauler.sensor.get_direction_to_target(), 1.0, 100.0)

	hauler.compute_salvo_targets()
	hauler.spawn_salvo_telegraphs()
	hauler.anim_controller.play_scaled_to_duration(
		&"Salvo_Windup",
		hauler.salvo_data.salvo_windup_duration,
		0.05,
		true
	)
	hauler.emit_vfx_event(&"vial_hauler_salvo_windup", {
		"color": VialHaulerEnemy.COLOR_CHEMICAL_LIME,
	})


func physics_update(delta: float) -> void:
	var hauler := enemy as VialHaulerEnemy
	_elapsed += delta
	if _elapsed >= hauler.salvo_data.salvo_windup_duration:
		state_machine.transition_to(&"Salvo_Throw3")
