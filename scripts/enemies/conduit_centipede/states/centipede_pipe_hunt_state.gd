class_name CentipedePipeHuntState
extends CentipedeState
## Out of sight under the floor: geysers chase the players, then the crimson marker locks on
## and the boss surfaces there (PipeErupt_Ambush).

const GEYSER_LEAD := 0.45

var _geysers: int = 0
var _spawned: int = 0
var _marker_at: float = 0.0
var _marked: bool = false


func _begin(_context: Dictionary) -> void:
	_spawned = 0
	_marked = false
	_geysers = phase_value(data.geyser_count)
	_marker_at = data.geyser_interval * float(_geysers) + 0.15
	boss.set_submerged(true)
	boss.set_player_body_passthrough(true)


func exit() -> void:
	boss.set_submerged(false)
	boss.set_player_body_passthrough(false)


func _tick(_delta: float) -> void:
	while _spawned < _geysers and elapsed >= data.geyser_interval * float(_spawned):
		# Alternate between the player's spot and where they are heading.
		var lead := GEYSER_LEAD if _spawned % 2 == 1 else 0.0
		PipeGeyserHazard.spawn_at(
			boss.get_parent(), boss.predict_player_position(_spawned, lead),
			data.geyser_radius, data.geyser_delay, data.geyser_damage, boss
		)
		_spawned += 1
	if not _marked and elapsed >= _marker_at:
		_marked = true
		boss.spawn_ambush_marker(boss.predict_player_position(randi() % 2), data.ambush_warning + data.pipe_erupt_hitbox_start)
		boss.global_position = boss.ambush_target_pos
	if elapsed >= _marker_at + data.ambush_warning:
		state_machine.transition_to(&"PipeErupt_Ambush")
