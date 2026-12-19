class_name TankRebirthState
extends PlayerState
## 1.40s Run-start rise out of tangled roots at the base of the Last Tree.

var _elapsed: float = 0.0


func has_super_armor() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	player.hurtbox.invulnerable = true
	player.movement.halt_immediately()
	player.anim_controller.play_scaled_to_duration(
		&"Rebirth_Rise",
		player.stats.rebirth_duration,
		0.05,
		true
	)
	player.emit_vfx_event(&"player_rebirth_rise", {"eye_color": Color.html("#D9FF26")})


func exit() -> void:
	player.hurtbox.invulnerable = false


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= player.stats.rebirth_duration:
		state_machine.transition_to(&"Idle_Combat")
