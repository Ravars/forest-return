class_name OasisStormHuntState
extends OasisState
## Phase 2: hidden in the storm and under the sand, it goes after the player. The glow of its water gives it
## away. It stops, warns, bursts out with both leaves, and lies still for a moment.

enum Step { DIVE, CHASE, WARN, REST }

const DIVE_TIME := 0.9
const CHASE_LIMIT := 3.2
const CLOSE := 1.3

var _step: Step = Step.DIVE
var _step_time: float = 0.0
var _hunted: int = 0


func _begin(_context: Dictionary) -> void:
	_set_step(Step.DIVE)
	boss.hurtbox.invulnerable = true
	boss.vfx.weather.set_storm(1.0, DIVE_TIME)
	boss.anim_controller.play(&"Dive", 0.1, 1.0, true)
	boss.vfx.dig(0.8)
	boss.play_sound("p2_dive")


func exit() -> void:
	boss.hurtbox.invulnerable = boss.health.is_dead
	boss.vfx.clear_warnings()
	boss.vfx.weather.glow = 0.0


func _tick(delta: float) -> void:
	_step_time += delta
	match _step:
		Step.DIVE:
			if _step_time >= DIVE_TIME:
				boss.set_buried(true)
				boss.hurtbox.invulnerable = false
				_chase()
		Step.CHASE:
			_follow(delta)
			var target := boss.predict_player_position(_hunted, 0.0)
			if target.distance_to(boss.global_position) <= CLOSE or _step_time >= CHASE_LIMIT:
				_set_step(Step.WARN)
				boss.vfx.warn_disc(boss.global_position, data.burst_radius, data.burst_warning)
				boss.play_sound("p2_burst_warning", 0.0)
		Step.WARN:
			if _step_time >= data.burst_warning:
				_burst()
		Step.REST:
			if _step_time >= data.burst_rest:
				_hunted += 1
				_chase()
	if boss.is_buried:
		boss.vfx.weather.glow_at = boss.global_position
		boss.vfx.weather.glow = 1.35 if _step == Step.WARN or _step == Step.REST else 1.0


func _follow(delta: float) -> void:
	var offset := boss.predict_player_position(_hunted, 0.0) - boss.global_position
	offset.y = 0.0
	var next := boss.global_position + offset.limit_length(data.hunt_speed * delta)
	var out := (next - boss.home).limit_length(data.hunt_range)
	next = boss.home + Vector3(out.x, 0.0, out.z)
	# Round the towers, not through them.
	for cover in get_tree().get_nodes_in_group(ShadeCover.GROUP):
		var from := next - (cover as Node3D).global_position
		from.y = 0.0
		var keep := (cover as ShadeCover).radius + 1.2
		if from.length() < keep:
			next = (cover as Node3D).global_position + from.normalized() * keep
	boss.move_to(next)


func _burst() -> void:
	_set_step(Step.REST)
	boss.vfx.clear_warnings()
	boss.vfx.erupt(data.burst_radius)
	boss.play_sound("p2_burst")
	boss.hit_disc(boss.global_position, data.burst_radius, data.burst_damage, HitData.HitStrength.HEAVY, 9.0)
	ShockRingHazard.spawn_at(boss.get_parent(), boss.global_position, data.ring_damage, boss)


func _chase() -> void:
	_set_step(Step.CHASE)


func _set_step(step: Step) -> void:
	_step = step
	_step_time = 0.0
