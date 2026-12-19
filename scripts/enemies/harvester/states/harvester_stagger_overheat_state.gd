class_name HarvesterStaggerOverheatState
extends EnemyState
## 1.20s Stance-Break Overheat Punish Window.
## Arms sag limp, chimneys vent steam, exposed vulnerability damage multiplier active.

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as HarvesterBoss
	_elapsed = 0.0
	boss.deactivate_all_attack_hitboxes()
	boss.movement.halt_immediately()
	boss.health.damage_multiplier = boss.boss_data.overheat_damage_multiplier
	boss.anim_controller.play_scaled_to_duration(
		&"Stagger_Overheat",
		boss.boss_data.overheat_stagger_duration,
		0.06,
		true
	)
	boss.emit_vfx_event(&"harvester_overheat_stagger", {"color": Color.html("#FFE14D")})


func exit() -> void:
	var boss := enemy as HarvesterBoss
	boss.health.damage_multiplier = 1.0


func physics_update(delta: float) -> void:
	var boss := enemy as HarvesterBoss
	_elapsed += delta
	if _elapsed >= boss.boss_data.overheat_stagger_duration:
		if boss.pending_phase2_transition and boss.current_phase < 2:
			state_machine.transition_to(&"P2_Transition_OpenFurnace")
		else:
			state_machine.transition_to(&"Idle")
