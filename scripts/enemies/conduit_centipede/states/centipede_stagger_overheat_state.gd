class_name CentipedeStaggerOverheatState
extends EnemyState

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed = 0.0
	boss.deactivate_all_attack_hitboxes()
	boss.movement.halt_immediately()
	boss.health.damage_multiplier = boss.boss_data.stagger_damage_multiplier
	boss.anim_controller.play_scaled_to_duration(&"Stagger_Overheat", boss.boss_data.stagger_overheat_duration, 0.05, true)


func exit() -> void:
	var boss := enemy as ConduitCentipedeBoss
	boss.health.damage_multiplier = boss.get_base_damage_multiplier()


func physics_update(delta: float) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed += delta
	if _elapsed >= boss.boss_data.stagger_overheat_duration:
		state_machine.transition_to(&"Idle_CoilBreath")
