extends EnemyState
## Direction frozen, beam blinding white-crimson: the 0.3 s dodge window.

var rifleman: ThornRiflemanEnemy
var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	rifleman = enemy as ThornRiflemanEnemy
	_elapsed = 0.0
	rifleman.movement.halt_immediately()
	rifleman.anim_controller.play_scaled_to_duration(&"Rail_LockFlash", rifleman.rail_data.lock_duration, 0.03)
	rifleman.update_sight(1.0, 1.0)
	rifleman.spawn_lock_vfx()


func exit() -> void:
	rifleman.sight.hide_line()


func physics_update(delta: float) -> void:
	_elapsed += delta
	rifleman.movement.stop_horizontal()
	rifleman.update_sight(1.0, 1.0)
	if _elapsed >= rifleman.rail_data.lock_duration:
		state_machine.transition_to(&"Rail_FireRecoil")


func on_hit_received(hit_data: HitData) -> bool:
	if rifleman.absorb_aim_poise(hit_data):
		state_machine.transition_to(&"Aim_BreakStagger", {"hit_data": hit_data})
	return true
