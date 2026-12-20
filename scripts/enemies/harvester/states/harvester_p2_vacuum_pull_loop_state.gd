class_name HarvesterP2VacuumPullLoopState
extends EnemyState
## Phase 2 Active Intake Channel.
## Continuously pulls the player toward the open furnace chest; transitions to
## P2_FurnaceSlam_Close when channel ends OR if the player is pulled close.

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as HarvesterBoss
	_elapsed = 0.0
	boss.movement.halt_immediately()
	boss.ai.start_vacuum_cooldown()
	boss.anim_controller.play(&"P2_VacuumPull_Loop", 0.06, 1.0, true)
	if boss.vacuum_vfx != null:
		boss.vacuum_vfx.set_vacuum_active(true)
	boss.emit_vfx_event(&"vacuum_pull_start", {"color": Color.html("#FF4D00")})


func exit() -> void:
	var boss := enemy as HarvesterBoss
	if boss.vacuum_vfx != null:
		boss.vacuum_vfx.set_vacuum_active(false)
	boss.emit_vfx_event(&"vacuum_pull_end", {})


func physics_update(delta: float) -> void:
	var boss := enemy as HarvesterBoss
	var data := boss.boss_data
	_elapsed += delta

	if boss.sensor.has_valid_target():
		boss.movement.face_direction(boss.sensor.get_direction_to_target(), delta, 0.45)
		boss.apply_vacuum_pull_to_target(delta)
		if _elapsed >= 0.45 and boss.sensor.get_distance_to_target() <= data.vacuum_close_trigger_distance:
			state_machine.transition_to(&"P2_FurnaceSlam_Close")
			return

	if _elapsed >= data.vacuum_pull_duration:
		state_machine.transition_to(&"P2_FurnaceSlam_Close")
