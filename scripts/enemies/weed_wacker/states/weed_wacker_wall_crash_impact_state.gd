class_name WeedWackerWallCrashImpactState
extends EnemyState
## 0.30s Wall Collision Entry (Outcome B).
## Slams into wall/pillar, recoils backward, cracks coolant jug (#4AC8D9 splash),
## then WallCrash_StunLoop, or Saw_Wedged when the blade bit into a trash cube or dumpster.

var _elapsed: float = 0.0
var _wedged: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var ww := enemy as WeedWackerEnemy
	var attack := ww.charge_attack
	_elapsed = 0.0
	_wedged = context.get("wedged", false)
	ww.cancel_flinch()

	var charge_dir: Vector3 = context.get("charge_direction", ww.movement.get_forward())
	ww.movement.stop_horizontal()
	if charge_dir.length_squared() > 0.0001 and not _wedged:
		ww.movement.apply_impulse(-charge_dir.normalized() * attack.wall_crash_recoil_speed, 0.0, 14.0)

	ww.anim_controller.play_scaled_to_duration(
		&"WallCrash_Impact",
		attack.wall_crash_impact_duration,
		0.03,
		true
	)
	ww.emit_vfx_event(&"wall_crash_impact", {
		"coolant_color": Color.html("#4AC8D9"),
		"screen_shake": true,
		"direction": charge_dir,
		"wedged": _wedged,
	})


func physics_update(delta: float) -> void:
	var ww := enemy as WeedWackerEnemy
	_elapsed += delta
	if _elapsed >= ww.charge_attack.wall_crash_impact_duration:
		state_machine.transition_to(&"Saw_Wedged" if _wedged else &"WallCrash_StunLoop")
