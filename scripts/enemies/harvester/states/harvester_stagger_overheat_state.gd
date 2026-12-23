class_name HarvesterStaggerOverheatState
extends HarvesterState
## Poise broken or furnace choked: slumped and overheating, taking bonus damage.


func _begin(_context: Dictionary) -> void:
	boss.deactivate_all_attack_hitboxes()
	boss.ai.reset_string()
	boss.set_damage_bonus(data.overheat_damage_multiplier)
	boss.anim_controller.play_scaled_to_duration(&"Stagger_Overheat", data.overheat_stagger_duration, 0.05, true)


func exit() -> void:
	boss.set_damage_bonus(1.0)


func _tick(_delta: float) -> void:
	if elapsed >= data.overheat_stagger_duration:
		state_machine.transition_to(&"Idle")
