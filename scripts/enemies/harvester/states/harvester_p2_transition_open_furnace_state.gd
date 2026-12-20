class_name HarvesterP2TransitionOpenFurnaceState
extends EnemyState
## 1.40s 50% HP Phase Shift.
## Invulnerable transition, pushes player back to mid-range, emits phase2_started
## (activating arena heated floor grates), and chains directly into P2_VacuumPull_Loop.

var _elapsed: float = 0.0
var _push_applied: bool = false


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as HarvesterBoss
	_elapsed = 0.0
	_push_applied = false
	boss.current_phase = 2
	boss.pending_phase2_transition = false
	boss.hurtbox.invulnerable = true
	boss.deactivate_all_attack_hitboxes()
	boss.movement.halt_immediately()

	boss.anim_controller.play_scaled_to_duration(
		&"P2_Transition_OpenFurnace",
		boss.boss_data.phase2_transition_duration,
		0.06,
		true
	)
	boss.phase2_started.emit()
	if boss.vacuum_vfx != null:
		boss.vacuum_vfx.play_open_furnace_blast()
	boss.emit_vfx_event(&"phase2_open_furnace", {
		"blast_color": Color.html("#FFF08A"),
		"vent_color": Color.html("#FF4D00"),
	})


func exit() -> void:
	var boss := enemy as HarvesterBoss
	if not boss.health.is_dead:
		boss.hurtbox.invulnerable = false


func physics_update(delta: float) -> void:
	var boss := enemy as HarvesterBoss
	_elapsed += delta

	if not _push_applied and _elapsed >= 0.35:
		_push_applied = true
		boss.push_target_away(boss.boss_data.phase2_pushback_force, boss.boss_data.phase2_pushback_radius)

	if _elapsed >= boss.boss_data.phase2_transition_duration:
		state_machine.transition_to(&"P2_VacuumPull_Loop")
