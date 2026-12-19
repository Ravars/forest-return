class_name TankDeathState
extends PlayerState
## 0.95s Terminal collapse dissolving back into roots/leaves for the Last Tree.

signal death_collapse_completed

var _elapsed: float = 0.0
var _finished: bool = false


func enter(_context: Dictionary = {}) -> void:
	_elapsed = 0.0
	_finished = false
	player.deactivate_all_hitboxes()
	player.movement.halt_immediately()
	player.anim_controller.play_scaled_to_duration(
		&"Death_Collapse",
		player.stats.death_duration,
		0.05,
		true
	)
	player.emit_vfx_event(&"player_death_collapse", {"color": Color.html("#66FFF0")})


func physics_update(delta: float) -> void:
	if _finished:
		return
	_elapsed += delta
	if _elapsed >= player.stats.death_duration:
		_finished = true
		death_collapse_completed.emit()
