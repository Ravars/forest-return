class_name CrateDropperDropReleaseState
extends EnemyState
## Lets go and bounces up, suddenly light. Then it has to reload.

var _elapsed: float = 0.0


func enter(context: Dictionary = {}) -> void:
	var dropper := enemy as CrateDropperEnemy
	_elapsed = 0.0
	dropper.movement.stop_horizontal()
	dropper.anim_controller.play_scaled_to_duration(&"Drop_Release", dropper.drop_data.release_duration, 0.04, true)
	dropper.set_flight_height(dropper.drop_data.drop_height + 0.3)
	dropper.emit_vfx_event(&"load_released", {})
	dropper.release_load(context.get("landing", dropper.global_position))


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= (enemy as CrateDropperEnemy).drop_data.release_duration:
		state_machine.transition_to(&"Reload")
