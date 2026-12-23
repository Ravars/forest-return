class_name CentipedeIntroEmergeState
extends CentipedeState
## Fight opener: the floor hatch boils, then the boss bursts out of it.

const RUMBLE_TIME := 1.1


func _begin(_context: Dictionary) -> void:
	boss.set_submerged(true)
	boss.spawn_ambush_marker(boss.global_position, RUMBLE_TIME + data.pipe_erupt_hitbox_start)


func exit() -> void:
	boss.set_submerged(false)


func _tick(_delta: float) -> void:
	if elapsed >= RUMBLE_TIME:
		boss.start_state_delay(2.0)
		state_machine.transition_to(&"PipeErupt_Ambush")
