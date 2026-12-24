class_name SovereignShieldCarouselState
extends SovereignState
## The shields rise and circle while the dome flashes. Stand behind one to live; break one to topple the boss.


enum Step { RAISE, SPIN, LOWER }

const COOLDOWN := 19.0
const RAISE_TIME := 0.9
const LOWER_TIME := 0.5
const CLIP_DEGREES_PER_SECOND := 45.0

var _step: Step = Step.RAISE
var _until_burst: float = 0.0


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"Shield_Carousel", COOLDOWN)
	_step = Step.RAISE
	boss.anim_controller.play(&"Shield_Raise", 0.12, 1.0, true)
	boss.show_callout("TAKE COVER", SovereignGlasshouseBoss.COLOR_AMBER)


func exit() -> void:
	boss.shields_raised = false
	boss.vfx.clear_sunburst()


func _tick(_delta: float) -> void:
	match _step:
		Step.RAISE:
			if elapsed >= RAISE_TIME:
				boss.shields_raised = true
				_step = Step.SPIN
				# The first flash leaves time to reach the shade.
				_until_burst = _interval() + 0.8
				var speed: float = phase_value(data.carousel_degrees_per_second)
				boss.anim_controller.play(&"Shield_Spin_L" if randf() < 0.5 else &"Shield_Spin_R", 0.05, speed / CLIP_DEGREES_PER_SECOND, true)
		Step.SPIN:
			_until_burst -= _delta
			boss.vfx.show_sunburst(clampf(1.0 - _until_burst / _interval(), 0.0, 1.0))
			if _until_burst <= 0.0:
				_burst()
				_until_burst += _interval()
				if elapsed >= RAISE_TIME + data.carousel_duration:
					_step = Step.LOWER
					elapsed = 0.0
					boss.shields_raised = false
					boss.vfx.clear_sunburst()
					boss.anim_controller.play(&"Shield_Lower", 0.15, 1.0, true)
		Step.LOWER:
			if elapsed >= LOWER_TIME:
				boss.finish_attack()


func _burst() -> void:
	boss.vfx.flash_sunburst()
	for player in boss.get_living_players():
		if not boss.is_in_shade(player.global_position):
			boss.hit_player(player, data.sunburst_damage, HitData.HitStrength.MID, 5.0, boss.global_position)


func _interval() -> float:
	return phase_value(data.sunburst_interval)
