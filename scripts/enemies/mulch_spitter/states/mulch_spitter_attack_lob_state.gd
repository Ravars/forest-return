class_name MulchSpitterAttackLobState
extends EnemyState
## 0.35s Active Projectile Throw.
## Spawns arcing SludgeGlobProjectile at peak arm extension (lob_release_time ~0.15s).
## Interruptible by DomeBreak_Stagger or Death.

var _elapsed: float = 0.0
var _target_pos: Vector3 = Vector3.ZERO
var _projectile_spawned: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var spitter := enemy as MulchSpitterEnemy
	_elapsed = 0.0
	_projectile_spawned = false
	_target_pos = context.get("target_pos", spitter.ai.predict_target_landing_position())

	spitter.movement.stop_horizontal()
	spitter.show_landing_reticle(_target_pos)
	spitter.anim_controller.play_scaled_to_duration(
		&"Attack_Lob",
		spitter.lob_attack.active_duration,
		0.03,
		true
	)


func exit() -> void:
	var spitter := enemy as MulchSpitterEnemy
	spitter.hide_landing_reticle()


func physics_update(delta: float) -> void:
	var spitter := enemy as MulchSpitterEnemy
	var attack := spitter.lob_attack
	_elapsed += delta

	if not _projectile_spawned and _elapsed >= attack.lob_release_time:
		_projectile_spawned = true
		spitter.hide_landing_reticle() # The glob draws its own from here on.
		spitter.spawn_sludge_projectile(_target_pos)
		spitter.emit_vfx_event(&"sludge_lob_released", {"target": _target_pos})

	if _elapsed >= attack.active_duration:
		state_machine.transition_to(&"Attack_Reload")
