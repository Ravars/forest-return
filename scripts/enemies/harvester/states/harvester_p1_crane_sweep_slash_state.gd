class_name HarvesterP1CraneSweepSlashState
extends EnemyState
## 0.55s Active 140-degree Crane Claw Sweep.

var _elapsed: float = 0.0
var _hitbox_triggered: bool = false


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as HarvesterBoss
	_elapsed = 0.0
	_hitbox_triggered = false
	boss.movement.halt_immediately()
	boss.ai.start_crane_cooldown()
	boss.anim_controller.play_scaled_to_duration(
		&"P1_CraneSweep_Slash",
		boss.boss_data.crane_sweep_slash,
		0.03,
		true
	)
	boss.emit_vfx_event(&"crane_sweep_slash", {"color": Color.html("#FF5E00")})


func exit() -> void:
	var boss := enemy as HarvesterBoss
	boss.crane_sweep_hitbox.deactivate()


func physics_update(delta: float) -> void:
	var boss := enemy as HarvesterBoss
	var data := boss.boss_data
	_elapsed += delta

	if not _hitbox_triggered and _elapsed >= data.crane_sweep_hitbox_start and _elapsed < data.crane_sweep_hitbox_end:
		_hitbox_triggered = true
		var hit_data := HitData.create(data.crane_sweep_damage, HitData.HitStrength.HEAVY, data.crane_sweep_knockback, boss.movement.get_forward(), boss)
		boss.crane_sweep_hitbox.activate(hit_data)

	if boss.crane_sweep_hitbox.is_active() and _elapsed >= data.crane_sweep_hitbox_end:
		boss.crane_sweep_hitbox.deactivate()

	if _elapsed >= data.crane_sweep_slash:
		if boss.pending_phase2_transition and boss.current_phase < 2:
			state_machine.transition_to(&"P2_Transition_OpenFurnace")
		else:
			state_machine.transition_to(&"Idle")
