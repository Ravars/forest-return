class_name HarvesterP2VacuumPullLoopState
extends HarvesterState
## Drags the players towards the open furnace, then slams it shut.
## The open furnace is also the weak spot: a heavy hit chokes it.


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"P2_VacuumPull_Loop", data.vacuum_cooldown)
	boss.anim_controller.play(&"P2_VacuumPull_Loop", 0.15, 1.0, true)


func on_hit_received(hit_data: HitData) -> bool:
	if not hit_data.is_heavy() or elapsed < data.furnace_choke_delay:
		return false
	boss.show_callout("FURNACE CHOKED", HarvesterBoss.COLOR_COOLANT)
	boss.furnace_choked.emit()
	boss.ai.break_poise()
	return true


func _tick(delta: float) -> void:
	boss.movement.face_direction(aim_direction(), delta, 0.45)
	boss.apply_vacuum_pull(delta)
	var caught := elapsed >= 0.6 and boss.sensor.has_valid_target() and boss.sensor.get_distance_to_target() <= data.vacuum_close_trigger_distance
	if caught or elapsed >= data.vacuum_pull_duration:
		state_machine.transition_to(&"P2_FurnaceSlam_Close")
