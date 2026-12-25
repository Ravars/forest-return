class_name WeedWackerSpinAttackState
extends EnemyState
## One full turn with the saw out. Cuts everything on the disc, friends included, then skids to a halt.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var ww := enemy as WeedWackerEnemy
	_elapsed = 0.0
	ww.movement.halt_immediately()
	ww.anim_controller.play_scaled_to_duration(&"Spin_Attack", ww.charge_attack.spin_duration, 0.03, true)
	ww.emit_vfx_event(&"spin_slash", {"radius": ww.charge_attack.spin_radius})
	ww.resolve_spin()


func exit() -> void:
	(enemy as WeedWackerEnemy).model_root.rotation.y = 0.0


func physics_update(delta: float) -> void:
	var ww := enemy as WeedWackerEnemy
	var attack := ww.charge_attack
	_elapsed += delta
	ww.model_root.rotation.y = -TAU * ease(clampf(_elapsed / attack.spin_duration, 0.0, 1.0), 0.6)
	if _elapsed >= attack.spin_duration:
		state_machine.transition_to(&"Charge_Brake", {"cooldown": attack.spin_cooldown, "charge_direction": Vector3.ZERO})
