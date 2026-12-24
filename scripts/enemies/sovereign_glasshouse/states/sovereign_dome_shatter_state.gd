class_name SovereignDomeShatterState
extends SovereignState
## Phase 3 begins: the dome bursts and the plant takes the throne over.


const CLIP_SHATTER := 1.10

var _shattered: bool = false


func _begin(_context: Dictionary) -> void:
	_shattered = false
	boss.hurtbox.invulnerable = true
	boss.anim_controller.play_scaled_to_duration(&"Dome_Shatter", data.dome_shatter_duration, 0.05, true)


func exit() -> void:
	boss.hurtbox.invulnerable = boss.health.is_dead


func _tick(_delta: float) -> void:
	if not _shattered and elapsed >= CLIP_SHATTER:
		_shattered = true
		boss.vfx.shatter_dome()
		for player in boss.get_living_players():
			if player.global_position.distance_to(boss.global_position) < 5.0:
				boss.hit_player(player, 0.0, HitData.HitStrength.MID, 9.0, boss.global_position)
	if elapsed >= data.dome_shatter_duration:
		boss.start_state_delay(0.5)
		state_machine.transition_to(&"Idle")
