class_name OasisFlushedOutState
extends OasisState
## Its water ran out: it is thrown out of the sand and the storm drops until it can go under again.

const EMERGE_TIME := 0.8
## Its leaves need room, so it never surfaces nearer to the walls than this.
const SURFACE_RANGE := 4.0
const PUSH_RADIUS := 3.6

var _up: bool = false


func _begin(_context: Dictionary) -> void:
	_up = false
	boss.vfx.splash(1.6)
	boss.vfx.weather.set_storm(0.0, 0.6)
	var out := (boss.global_position - boss.home).limit_length(SURFACE_RANGE)
	boss.move_to(boss.home + Vector3(out.x, 0.0, out.z))
	boss.set_buried(false)
	boss.set_damage_override(data.opening_damage_multiplier)
	boss.anim_controller.play(&"Emerge", 0.0, 1.0, true)
	boss.vfx.dig(1.0)
	boss.hit_disc(boss.global_position, PUSH_RADIUS, 0.0, HitData.HitStrength.MID, 7.0)


func exit() -> void:
	boss.set_damage_override(1.0)


func _tick(_delta: float) -> void:
	if not _up and elapsed >= EMERGE_TIME:
		_up = true
		boss.anim_controller.play(&"Vent_Loop", 0.12)
	if elapsed >= data.storm_clear_time:
		state_machine.transition_to(&"Storm_Hunt")
