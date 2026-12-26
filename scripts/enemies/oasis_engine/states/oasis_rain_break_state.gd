class_name OasisRainBreakState
extends OasisState
## Phase 3 begins: it goes back to the middle, its tanks crack, and it rains for the first time in years.

enum Step { DIVE, EMERGE, CRACK }

const DIVE_TIME := 0.9
const EMERGE_TIME := 0.8
const CLIP_BURST := 1.15
const PUSH_RADIUS := 6.0

var _step: Step = Step.CRACK
var _step_time: float = 0.0
var _broken: bool = false


func _begin(_context: Dictionary) -> void:
	_broken = false
	boss.hurtbox.invulnerable = true
	boss.vfx.weather.set_storm(0.0, 1.0)
	if boss.is_buried:
		_emerge()
	elif not boss.is_home():
		_set_step(Step.DIVE)
		boss.anim_controller.play(&"Dive", 0.1, 1.0, true)
		boss.vfx.dig(0.8)
	else:
		_crack()


func exit() -> void:
	boss.hurtbox.invulnerable = boss.health.is_dead


func _tick(delta: float) -> void:
	_step_time += delta
	match _step:
		Step.DIVE:
			if _step_time >= DIVE_TIME:
				_emerge()
		Step.EMERGE:
			if _step_time >= EMERGE_TIME:
				_crack()
		Step.CRACK:
			if not _broken and _step_time >= CLIP_BURST:
				_broken = true
				boss.vfx.crack_tanks()
				boss.start_rain()
				boss.play_sound("p3_tanks_burst", 3.0)
				boss.hit_disc(boss.global_position, PUSH_RADIUS, 0.0, HitData.HitStrength.MID, 9.0)
			if _step_time >= data.tank_crack_duration:
				boss.start_state_delay(0.5)
				state_machine.transition_to(&"Idle")


func _emerge() -> void:
	_set_step(Step.EMERGE)
	boss.move_to(boss.home)
	boss.set_buried(false)
	boss.anim_controller.play(&"Emerge", 0.0, 1.0, true)
	boss.vfx.dig(1.0)
	boss.hit_disc(boss.global_position, 3.6, 0.0, HitData.HitStrength.MID, 7.0)


func _crack() -> void:
	_set_step(Step.CRACK)
	boss.anim_controller.play_scaled_to_duration(&"Tank_Crack", data.tank_crack_duration, 0.1, true)


func _set_step(step: Step) -> void:
	_step = step
	_step_time = 0.0
