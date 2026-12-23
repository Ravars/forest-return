class_name HarvesterPartBreakRecoilState
extends HarvesterState
## Reels from losing a piece of armour. Interrupts whatever it was doing.


func _begin(_context: Dictionary) -> void:
	boss.deactivate_all_attack_hitboxes()
	boss.anim_controller.play_scaled_to_duration(&"PartBreak_Recoil", data.part_break_recoil_duration, 0.04, true)


func _tick(_delta: float) -> void:
	if elapsed >= data.part_break_recoil_duration:
		boss.finish_attack()
