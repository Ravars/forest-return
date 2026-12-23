class_name HarvesterVentWindedState
extends HarvesterState
## Out of steam after an attack string: the player's main opening.

var _duration: float = 0.0


func _begin(_context: Dictionary) -> void:
	_duration = phase_value(data.winded_duration)
	if not boss.is_part_intact(HarvesterBoss.PART_BOILER):
		_duration *= data.broken_boiler_vent_scale
	boss.set_damage_bonus(data.winded_damage_multiplier)
	boss.anim_controller.play(&"Vent_Winded", 0.22, 1.0, true)


func exit() -> void:
	boss.set_damage_bonus(1.0)
	boss.ai.reset_string()


func _tick(_delta: float) -> void:
	if elapsed >= _duration:
		state_machine.transition_to(&"Idle")
