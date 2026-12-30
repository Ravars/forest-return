class_name OasisRainBreakState
extends OasisState
## Phase 3 begins: its tanks crack, and it rains for the first time in years.

const CLIP_BURST := 1.15
const PUSH_RADIUS := 6.0

var _broken: bool = false


func _begin(_context: Dictionary) -> void:
	_broken = false
	boss.hurtbox.invulnerable = true
	boss.vfx.weather.set_storm(0.0, 1.0)
	boss.anim_controller.play_scaled_to_duration(&"Tank_Crack", data.tank_crack_duration, 0.1, true)


func exit() -> void:
	boss.hurtbox.invulnerable = boss.health.is_dead


func _tick(_delta: float) -> void:
	if not _broken and elapsed >= CLIP_BURST:
		_broken = true
		boss.vfx.crack_tanks()
		boss.start_rain()
		boss.play_sound("p3_tanks_burst", 3.0)
		boss.hit_disc(boss.global_position, PUSH_RADIUS, 0.0, HitData.HitStrength.MID, 9.0)
	if elapsed >= data.tank_crack_duration:
		boss.start_state_delay(0.5)
		state_machine.transition_to(&"Idle")
