class_name WeedWackerSpinWindupState
extends EnemyState
## Saw Spin warning: revs on the spot while the danger disc fills. A heavy hit breaks it into a short stun.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var ww := enemy as WeedWackerEnemy
	_elapsed = 0.0
	ww.just_spun = true
	ww.cancel_flinch()
	ww.movement.halt_immediately()
	ww.anim_controller.play_scaled_to_duration(&"Charge_Windup", ww.charge_attack.spin_windup, 0.05, true)
	ww.emit_vfx_event(&"spin_telegraph", {"radius": ww.charge_attack.spin_radius, "duration": ww.charge_attack.spin_windup})


func on_hit_received(hit_data: HitData) -> bool:
	if hit_data.is_heavy():
		var ww := enemy as WeedWackerEnemy
		ww.emit_vfx_event(&"spin_broken", {})
		state_machine.transition_to(&"WallCrash_StunLoop", {"duration": ww.charge_attack.spin_broken_stun}, true)
	return true


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= (enemy as WeedWackerEnemy).charge_attack.spin_windup:
		state_machine.transition_to(&"Spin_Attack")
