class_name WeedWackerWallCrashStunLoopState
extends EnemyState
## 2.50s Major Punish Window.
## Locked in place, cracked coolant applies bonus vulnerability damage multiplier,
## interruptible by Death only.

var _elapsed: float = 0.0
var _duration: float = 2.5


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var ww := enemy as WeedWackerEnemy
	_elapsed = 0.0
	_duration = context.get("duration", ww.charge_attack.wall_crash_stun_duration)
	ww.movement.halt_immediately()
	ww.health.damage_multiplier = ww.charge_attack.stunned_damage_multiplier
	ww.anim_controller.play(&"WallCrash_StunLoop", 0.06, 1.0, true)
	ww.emit_vfx_event(&"wall_crash_stun_start", {"arc_color": Color.html("#40C4FF")})


func exit() -> void:
	var ww := enemy as WeedWackerEnemy
	ww.health.damage_multiplier = 1.0


func physics_update(delta: float) -> void:
	var ww := enemy as WeedWackerEnemy
	_elapsed += delta
	if _elapsed >= _duration:
		state_machine.transition_to(&"WallCrash_Recover")
