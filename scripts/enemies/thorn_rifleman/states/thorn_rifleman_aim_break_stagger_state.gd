extends EnemyState
## The shot was knocked out: dazed and exposed.

var rifleman: ThornRiflemanEnemy
var _remaining: float = 0.0


func enter(context: Dictionary = {}) -> void:
	rifleman = enemy as ThornRiflemanEnemy
	_remaining = rifleman.rail_data.aim_break_duration
	rifleman.set_vented(true)
	rifleman.start_attack_cooldown(_remaining + rifleman.rail_data.cooldown * 0.6)
	rifleman.anim_controller.play_scaled_to_duration(&"Aim_BreakStagger", _remaining, 0.03, true)
	rifleman.movement.stop_horizontal()
	var hit := context.get("hit_data") as HitData
	if hit != null:
		rifleman.movement.apply_knockback(hit.knockback_direction, hit.knockback_force * rifleman.stats.heavy_stagger_knockback_scale)
	rifleman.spawn_aim_break_vfx()


func exit() -> void:
	rifleman.set_vented(false)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Idle")


func on_hit_received(_hit_data: HitData) -> bool:
	return true
