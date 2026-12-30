class_name OasisSteamJetsState
extends OasisState
## Phase 2+: opens its pressure valves. Jets of scalding steam and sand stand out from it like spokes and turn
## slowly round the arena. Lanes show where they will start and an arrow of dust which way they go:
## walk with them, or dash through one.

const COOLDOWN := 9.0
## The jets start this far out; closer in, the machine itself is in the way.
const START := 2.2
const HIT_AGAIN := 0.9
const RECOVERY := 0.7

var _firing: bool = false
var _side: float = 1.0
var _angle: float = 0.0
var _hit_rest: Dictionary = {} # player -> seconds until a jet can hurt them again


func _begin(_context: Dictionary) -> void:
	boss.ai.begin_attack(&"Steam_Jets", COOLDOWN)
	_firing = false
	_hit_rest.clear()
	_side = 1.0 if randf() < 0.5 else -1.0
	# The first jet starts a little ahead of the player and turns away, so nobody starts inside one.
	var aim := aim_direction()
	_angle = Vector3.BACK.signed_angle_to(aim, Vector3.UP) + _side * PI / float(_count())
	boss.vfx.warn_jets(get_directions(), START, data.jet_reach, data.jet_half_width * 2.0, data.jet_warning, _side)
	boss.anim_controller.play_scaled_to_duration(&"Spout", data.jet_warning, 0.12, true)
	boss.play_sound("p2_burst_warning", 0.0)


func exit() -> void:
	boss.vfx.clear_warnings()
	boss.vfx.stop_jets()


func get_directions() -> Array[Vector3]:
	var directions: Array[Vector3] = []
	for i in _count():
		directions.append(Vector3.BACK.rotated(Vector3.UP, _angle + TAU * float(i) / float(_count())))
	return directions


func is_firing() -> bool:
	return _firing


func _tick(delta: float) -> void:
	if elapsed < data.jet_warning:
		return
	if not _firing and elapsed < data.jet_warning + data.jet_time:
		_firing = true
		boss.vfx.clear_warnings()
		boss.vfx.start_jets(_count(), data.jet_reach)
		boss.anim_controller.play_scaled_to_duration(&"Storm_Call", data.jet_time, 0.15, true)
		boss.play_sound("p2_burst")
	if elapsed >= data.jet_warning + data.jet_time:
		if _firing:
			_firing = false
			boss.vfx.stop_jets()
			boss.anim_controller.play(&"Idle", 0.3)
		if elapsed >= data.jet_warning + data.jet_time + RECOVERY:
			boss.finish_attack()
		return
	# It gathers speed, so the first moments are easy to read.
	var speed := deg_to_rad(phase_value(data.jet_degrees_per_second)) * smoothstep(0.0, 0.6, elapsed - data.jet_warning)
	_angle += _side * speed * delta
	var directions := get_directions()
	var reaches := PackedFloat32Array()
	for direction in directions:
		# The towers stop a jet.
		reaches.append(START + GlassLight.get_free_length(boss, boss.global_position + Vector3.UP * 0.95 + direction * START, direction, data.jet_reach - START))
	boss.vfx.aim_jets(directions, START, reaches, data.jet_reach)
	_scald(directions, reaches, delta)


func _scald(directions: Array[Vector3], reaches: PackedFloat32Array, delta: float) -> void:
	for player in boss.get_living_players():
		_hit_rest[player] = maxf(float(_hit_rest.get(player, 0.0)) - delta, 0.0)
		if _hit_rest[player] > 0.0:
			continue
		var offset := player.global_position - boss.global_position
		offset.y = 0.0
		for i in directions.size():
			var direction := directions[i]
			var along := offset.dot(direction)
			if along < START or along > reaches[i] or absf(offset.cross(direction).y) > data.jet_half_width:
				continue
			if boss.hit_player(player, data.jet_damage, HitData.HitStrength.MID, 6.0, player.global_position - direction):
				_hit_rest[player] = HIT_AGAIN
			break


func _count() -> int:
	return phase_value(data.jet_count)
