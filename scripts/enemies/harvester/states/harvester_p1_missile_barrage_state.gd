class_name HarvesterP1MissileBarrageState
extends EnemyState
## 1.10s Long-Range Pressure: fires 4 staggered homing scrap-missiles from left shoulder pod.
## Interruptible by Stagger_Overheat (poise break) or Death.

var _elapsed: float = 0.0
var _missiles_fired: int = 0


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as HarvesterBoss
	_elapsed = 0.0
	_missiles_fired = 0
	boss.movement.halt_immediately()
	boss.ai.start_missile_cooldown()
	boss.anim_controller.play_scaled_to_duration(
		&"P1_MissileBarrage",
		boss.boss_data.missile_barrage_duration,
		0.05,
		true
	)
	boss.emit_vfx_event(&"missile_barrage_start", {})


func physics_update(delta: float) -> void:
	var boss := enemy as HarvesterBoss
	var data := boss.boss_data
	_elapsed += delta

	if boss.sensor.has_valid_target():
		boss.movement.face_direction(boss.sensor.get_direction_to_target(), delta, 0.5)

	# Fire 4 staggered missiles evenly across 0.18s .. 0.85s of the 1.10s clip.
	var total := maxi(data.missile_count, 1)
	if _missiles_fired < total:
		var fire_window := maxf(data.missile_barrage_duration - 0.35, 0.2)
		var next_time := 0.18 + (float(_missiles_fired) / float(maxi(total - 1, 1))) * fire_window
		if _elapsed >= next_time:
			boss.spawn_homing_missile(_missiles_fired)
			_missiles_fired += 1

	if _elapsed >= data.missile_barrage_duration:
		if boss.pending_phase2_transition and boss.current_phase < 2:
			state_machine.transition_to(&"P2_Transition_OpenFurnace")
		else:
			state_machine.transition_to(&"Idle")
