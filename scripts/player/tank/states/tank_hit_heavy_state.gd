class_name TankHitHeavyState
extends PlayerState
## 0.45s Heavy impact skid bracing the Rootbound Maul across chest.

## From this part of the skid on, a dash gets the player out of it.
const DASH_OUT_FRACTION := 0.5

var _elapsed: float = 0.0


func enter(context: Dictionary = {}) -> void:
	_elapsed = 0.0
	player.deactivate_all_hitboxes()
	player.movement.stop_horizontal()

	var hit_data: HitData = context.get("hit_data", null)
	if hit_data != null:
		player.movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force, 16.0)

	player.anim_controller.play_scaled_to_duration(
		&"Hit_Heavy",
		player.stats.hit_heavy_duration,
		0.03,
		true
	)
	player.emit_vfx_event(&"hit_heavy_brace", {})


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= player.stats.hit_heavy_duration * DASH_OUT_FRACTION and player.can_dash() \
			and player.input_controller.consume_buffer(&"dash"):
		state_machine.transition_to(&"Dash_RootStep")
		return
	if _elapsed >= player.stats.hit_heavy_duration:
		if player.input_controller.get_move_direction().length_squared() > 0.001:
			state_machine.transition_to(&"Move_Run")
		else:
			state_machine.transition_to(&"Idle_Combat")
