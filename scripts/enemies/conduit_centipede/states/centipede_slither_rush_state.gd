class_name CentipedeSlitherRushState
extends CentipedeState
## Snakes around the arena at full speed along a path shown on the floor, then cuts in with a
## Mandible lunge. From phase 2 it leaves acid behind. A heavy hit derails it into Wall_Crash.

const CLIP := &"Slither_Rush"
const LOOK_AHEAD := 1.5
const REHIT_INTERVAL := 0.7
const TRAIL_SPACING := 3.6
const MAX_TIME := 6.0
const POINT_SPACING_DEGREES := 7.0

var _index: int = 0
var _rehit: float = 0.0
var _trail_distance: float = 0.0
var _last_position: Vector3 = Vector3.ZERO


func _begin(_context: Dictionary) -> void:
	_index = 0
	_rehit = 0.0
	_trail_distance = 0.0
	_last_position = boss.global_position
	boss.ai.begin_attack(name, data.rush_cooldown)
	boss.rush_path = _build_path()
	boss.attack_windup = data.rush_windup
	boss.set_player_body_passthrough(true)
	boss.anim_controller.play(CLIP, 0.15, 0.55, true)


func exit() -> void:
	boss.rush_hitbox.deactivate()
	boss.set_player_body_passthrough(false)


func _tick(delta: float) -> void:
	var path := boss.rush_path
	if elapsed < boss.attack_windup:
		boss.movement.face_direction(path[2] - boss.global_position, delta, 1.6)
		return

	while _index < path.size() and _flat_distance(path[_index]) < LOOK_AHEAD:
		_index += 1
	if _index >= path.size() or elapsed > MAX_TIME:
		state_machine.transition_to(&"Mandible_SnapLunge", {"finisher": true})
		return

	boss.anim_controller.play(CLIP, 0.0, 1.25)
	var dir := path[_index] - boss.global_position
	dir.y = 0.0
	dir = dir.normalized()
	boss.movement.set_move_direction(dir, data.rush_speed / boss.stats.move_speed, 5.0)
	boss.movement.face_direction(dir, delta, 2.4)

	# Re-arm now and then so a long pass can catch the player again.
	_rehit -= delta
	if _rehit <= 0.0:
		_rehit = REHIT_INTERVAL
		boss.rush_hitbox.activate(HitData.create(data.rush_damage, HitData.HitStrength.HEAVY, 10.0, Vector3.ZERO, boss))

	if boss.current_phase >= 2:
		_trail_distance += _flat_distance(_last_position)
		if _trail_distance >= TRAIL_SPACING:
			_trail_distance = 0.0
			boss.spawn_acid_puddle(boss.global_position + boss.global_basis.z * 2.0, 1.15, 3.2, 5.0)
	_last_position = boss.global_position


func on_hit_received(hit_data: HitData) -> bool:
	if not hit_data.is_heavy() or elapsed < boss.attack_windup:
		return false
	boss.show_callout("DERAILED!", ConduitCentipedeBoss.COLOR_MANDIBLE_AMBER)
	state_machine.transition_to(&"Wall_Crash")
	return true


## Spirals from the boss out to the ring, then follows it.
func _build_path() -> PackedVector3Array:
	var center := boss.arena_center
	var offset := boss.global_position - center
	var start_radius := Vector2(offset.x, offset.z).length()
	var start_angle := atan2(offset.z, offset.x)
	var forward := boss.movement.get_forward()
	# Turn whichever way the boss is already facing.
	var spin := 1.0 if Vector3(-sin(start_angle), 0.0, cos(start_angle)).dot(forward) >= 0.0 else -1.0
	var sweep := float(phase_value(data.rush_sweep_degrees))
	var points := PackedVector3Array()
	var steps := ceili(sweep / POINT_SPACING_DEGREES)
	for i in range(steps + 1):
		var degrees := sweep * float(i) / float(steps)
		var radius := lerpf(start_radius, data.rush_ring_radius, smoothstep(0.0, 70.0, degrees))
		var angle := start_angle + spin * deg_to_rad(degrees)
		points.append(Vector3(center.x + cos(angle) * radius, 0.0, center.z + sin(angle) * radius))
	return points


func _flat_distance(point: Vector3) -> float:
	return Vector2(point.x - boss.global_position.x, point.z - boss.global_position.z).length()
