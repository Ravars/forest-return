class_name HarvesterIntroAwakenState
extends EnemyState
## 2.00s Boss Intro Awaken. Invulnerable ignition roar before combat starts.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as HarvesterBoss
	_elapsed = 0.0
	boss.hurtbox.invulnerable = true
	boss.movement.halt_immediately()
	boss.anim_controller.play_scaled_to_duration(
		&"Intro_Awaken",
		boss.boss_data.intro_duration,
		0.05,
		true
	)
	boss.emit_vfx_event(&"harvester_intro_awaken", {"furnace_color": Color.html("#FF5E00")})


func exit() -> void:
	var boss := enemy as HarvesterBoss
	if not boss.health.is_dead:
		boss.hurtbox.invulnerable = false


func physics_update(delta: float) -> void:
	var boss := enemy as HarvesterBoss
	_elapsed += delta
	if _elapsed >= boss.boss_data.intro_duration:
		state_machine.transition_to(&"Idle")
