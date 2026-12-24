extends EnemyState
## Braces the tripod, then follows the player with a thin laser that slows to a crawl.

var rifleman: ThornRiflemanEnemy
var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	rifleman = enemy as ThornRiflemanEnemy
	_elapsed = 0.0
	rifleman.aim_progress = 0.0
	rifleman.reset_aim_poise()
	rifleman.movement.halt_immediately()
	var data := rifleman.rail_data
	rifleman.anim_controller.play_scaled_to_duration(&"Aim_LaserTrack", data.deploy_duration + data.track_duration, 0.10)


func exit() -> void:
	rifleman.sight.hide_line()


func physics_update(delta: float) -> void:
	_elapsed += delta
	var data := rifleman.rail_data
	rifleman.movement.stop_horizontal()
	var track := clampf((_elapsed - data.deploy_duration) / data.track_duration, 0.0, 1.0)
	var rate := lerpf(data.track_turn_rate_start, data.track_turn_rate_end, sqrt(track))
	rifleman.turn_towards(rifleman.get_aim_direction(), rate * delta)
	if _elapsed >= data.deploy_duration:
		rifleman.update_sight(track, 0.0)
	if _elapsed >= data.deploy_duration + data.track_duration:
		state_machine.transition_to(&"Rail_LockFlash")


## Light chip damage does not disturb the shot; real impacts knock the rifle away.
func on_hit_received(hit_data: HitData) -> bool:
	if rifleman.absorb_aim_poise(hit_data):
		state_machine.transition_to(&"Aim_BreakStagger", {"hit_data": hit_data})
	return true
