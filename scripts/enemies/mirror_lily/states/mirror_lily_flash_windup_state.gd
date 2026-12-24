class_name MirrorLilyFlashWindupState
extends EnemyState
## Gathers light along a drawn line. A hit now turns the line on its friends.

## However late the hit comes, the player gets to see where the light will go.
const MIN_TURNED_TIME := 0.35

var _left: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var lily := enemy as MirrorLilyEnemy
	_left = lily.lily_data.glare_windup
	lily.ai.note_glare_started()
	lily.movement.halt_immediately()
	lily.anim_controller.play_scaled_to_duration(&"Flash_Windup", _left, 0.1, true)
	lily.turned.connect(_on_turned)


func exit() -> void:
	var lily := enemy as MirrorLilyEnemy
	lily.vfx.hide_glare()
	lily.turned.disconnect(_on_turned)
	if state_machine.get_current_state_name() != &"Flash_Fire":
		lily.start_attack_cooldown(lily.lily_data.glare_cooldown)


func physics_update(delta: float) -> void:
	var lily := enemy as MirrorLilyEnemy
	var data := lily.lily_data
	_left -= delta
	lily.movement.stop_horizontal()
	var locked := _left <= data.glare_lock_time
	if not locked and not lily.is_turned and lily.sensor.has_valid_target():
		lily.turn_towards(lily.sensor.get_direction_to_target(), data.glare_turn_rate * delta)
	lily.vfx.show_glare(clampf(1.0 - _left / data.glare_windup, 0.0, 1.0), locked)
	if _left <= 0.0:
		state_machine.transition_to(&"Flash_Fire")


func _on_turned() -> void:
	_left = maxf(_left, MIN_TURNED_TIME)
