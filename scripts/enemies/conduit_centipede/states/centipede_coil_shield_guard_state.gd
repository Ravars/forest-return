class_name CentipedeCoilShieldGuardState
extends EnemyState

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed = 0.0
	boss.ai.start_coil_cd()
	boss.movement.halt_immediately()
	boss.health.damage_multiplier = boss.boss_data.coil_shield_damage_multiplier
	boss.anim_controller.play(&"CoilShield_Guard", 0.08, true)


func exit() -> void:
	var boss := enemy as ConduitCentipedeBoss
	boss.health.damage_multiplier = boss.get_base_damage_multiplier()


func physics_update(delta: float) -> void:
	var boss := enemy as ConduitCentipedeBoss
	_elapsed += delta
	if _elapsed >= boss.boss_data.coil_shield_duration:
		state_machine.transition_to(&"Idle_CoilBreath")
