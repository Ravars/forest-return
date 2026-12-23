class_name WeedWackerChargeBrakeState
extends EnemyState
## 0.45s Open-Floor Recovery Skid (Outcome A when player did not bait a wall crash).
## Allows additive Hit_React flinch.

var _elapsed: float = 0.0


func enter(context: Dictionary = {}) -> void:
	var ww := enemy as WeedWackerEnemy
	var attack := ww.charge_attack
	_elapsed = 0.0

	var dir: Vector3 = context.get("charge_direction", ww.movement.get_forward())
	ww.movement.stop_horizontal()
	if dir.length_squared() > 0.0001:
		ww.movement.apply_impulse(dir.normalized() * (attack.charge_speed * 0.45), 0.0, attack.brake_friction)

	ww.start_attack_cooldown(context.get("cooldown", attack.cooldown))
	ww.anim_controller.play_scaled_to_duration(&"Charge_Brake", attack.brake_duration, 0.05, true)
	ww.emit_vfx_event(&"charge_brake_sparks", {})


func physics_update(delta: float) -> void:
	var ww := enemy as WeedWackerEnemy
	_elapsed += delta
	if _elapsed >= ww.charge_attack.brake_duration:
		if ww.ai.should_pursue():
			state_machine.transition_to(&"Move_Walk")
		else:
			state_machine.transition_to(&"Idle")
