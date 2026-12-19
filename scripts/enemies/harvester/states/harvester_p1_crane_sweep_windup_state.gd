class_name HarvesterP1CraneSweepWindupState
extends EnemyState
## 0.85s Right-Arm 140-degree Molten Crane Sweep Telegraph.

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as HarvesterBoss
	_elapsed = 0.0
	boss.movement.halt_immediately()
	boss.set_crane_decal_visible(true)
	boss.anim_controller.play_scaled_to_duration(
		&"P1_CraneSweep_Windup",
		boss.boss_data.crane_sweep_windup,
		0.06,
		true
	)
	boss.emit_vfx_event(&"crane_sweep_windup", {"color": Color.html("#FF5E00")})


func exit() -> void:
	var boss := enemy as HarvesterBoss
	boss.set_crane_decal_visible(false)


func physics_update(delta: float) -> void:
	var boss := enemy as HarvesterBoss
	_elapsed += delta
	# Slowly track player during first 60% of windup, then lock aim.
	if _elapsed <= boss.boss_data.crane_sweep_windup * 0.6 and boss.sensor.has_valid_target():
		boss.movement.face_direction(boss.sensor.get_direction_to_target(), delta, 0.8)

	if _elapsed >= boss.boss_data.crane_sweep_windup:
		state_machine.transition_to(&"P1_CraneSweep_Slash")
