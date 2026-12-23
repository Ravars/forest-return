extends EnemyState
## Fires the rail-thorn, then vents while a new thorn grows: the punish window.

const VENT_START := 0.30
const VENT_END := 0.85
const VENT_PUFF_INTERVAL := 0.16

var rifleman: ThornRiflemanEnemy
var _elapsed: float = 0.0
var _next_puff: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	rifleman = enemy as ThornRiflemanEnemy
	_elapsed = 0.0
	_next_puff = VENT_START
	rifleman.anim_controller.play_scaled_to_duration(&"Rail_FireRecoil", rifleman.rail_data.recoil_duration, 0.02, true)
	rifleman.fire_rail()
	rifleman.set_vented(true)
	rifleman.start_attack_cooldown(rifleman.rail_data.recoil_duration + rifleman.rail_data.cooldown)


func exit() -> void:
	rifleman.set_vented(false)


func physics_update(delta: float) -> void:
	_elapsed += delta
	rifleman.movement.stop_horizontal()
	if _elapsed >= _next_puff and _elapsed <= VENT_END:
		_next_puff += VENT_PUFF_INTERVAL
		rifleman.spawn_vent_vfx()
	if _elapsed >= rifleman.rail_data.recoil_duration:
		state_machine.transition_to(&"Idle")


## Committed to the vent: hits land in full without cutting the window short.
func on_hit_received(_hit_data: HitData) -> bool:
	return true
