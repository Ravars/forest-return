class_name IsometricFollowCamera
extends Camera3D
## Smooth isometric follow camera with trauma-based shake, directional punch,
## and micro-FOV kicks for heavy melee & dash game feel (Forest Return).

@export var target_path: NodePath
@export var offset: Vector3 = Vector3(0.0, 12.5, 11.5)
@export_range(-180.0, 180.0, 1.0) var yaw_degrees: float = 0.0
@export_range(1.0, 20.0, 0.5) var follow_smoothness: float = 8.0

## Session-wide live overrides set by DevConsole `cam` command (NAN = use scene export).
static var dev_yaw_override: float = NAN
static var dev_height_override: float = NAN
static var dev_dist_override: float = NAN

@export_group("Co-op Framing")
@export var enable_coop_framing: bool = true
@export var coop_zoom_start_distance: float = 4.5
@export var coop_zoom_max_distance: float = 22.0
@export var coop_max_zoom_multiplier: float = 1.85
@export var coop_zoom_smoothness: float = 5.0

@export_group("Game Juice / Shake")
@export var shake_decay: float = 2.4
@export var max_shake_offset: Vector3 = Vector3(0.65, 0.45, 0.65)
@export var max_shake_roll_deg: float = 1.6
@export var punch_return_speed: float = 16.0
@export var fov_return_speed: float = 14.0

## Something big worth keeping in view, such as a rooted boss: the focus leans towards it by `anchor_pull`.
var anchor: Node3D = null
var anchor_pull: float = 0.3

var _target: Node3D = null
var _trauma: float = 0.0
var _noise := FastNoiseLite.new()
var _noise_time: float = 0.0
var _punch_offset: Vector3 = Vector3.ZERO
var _base_fov: float = 44.0
var _fov_offset: float = 0.0
var _smoothed_focus: Vector3 = Vector3.ZERO
var _has_focus: bool = false
var _current_zoom_mult: float = 1.0


func _ready() -> void:
	add_to_group(&"main_camera")
	_base_fov = fov
	_noise.seed = randi()
	_noise.frequency = 0.22
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node3D
		if _target is PlayerSpawnMarker:
			var marker := _target as PlayerSpawnMarker
			if marker.spawned_player != null and is_instance_valid(marker.spawned_player):
				_target = marker.spawned_player
	if _target != null:
		_smoothed_focus = _target.global_position
		_has_focus = true
		global_position = _smoothed_focus + get_effective_offset()
		look_at(_smoothed_focus, Vector3.UP)


func get_effective_offset() -> Vector3:
	var base := offset
	if not is_nan(dev_height_override):
		base.y = dev_height_override
	if not is_nan(dev_dist_override):
		var horiz := Vector2(base.x, base.z)
		var dir := horiz.normalized() if horiz.length_squared() > 0.0001 else Vector2(0.0, 1.0)
		base.x = dir.x * dev_dist_override
		base.z = dir.y * dev_dist_override
	var active_yaw := yaw_degrees if is_nan(dev_yaw_override) else dev_yaw_override
	if absf(active_yaw) > 0.001:
		return base.rotated(Vector3.UP, deg_to_rad(active_yaw))
	return base


static func reset_dev_overrides() -> void:
	dev_yaw_override = NAN
	dev_height_override = NAN
	dev_dist_override = NAN


func set_target(target: Node3D) -> void:
	_target = target


func get_current_zoom_multiplier() -> float:
	return _current_zoom_mult


func get_focus_point() -> Vector3:
	return _smoothed_focus


func _physics_process(delta: float) -> void:
	var focus_and_zoom := _compute_focus_and_zoom()
	if not bool(focus_and_zoom["valid"]):
		return

	var target_focus: Vector3 = focus_and_zoom["focus"] as Vector3
	if is_instance_valid(anchor):
		target_focus = target_focus.lerp(anchor.global_position, anchor_pull)
	var target_zoom: float = float(focus_and_zoom["zoom"])

	if not _has_focus:
		_smoothed_focus = target_focus
		_current_zoom_mult = target_zoom
		_has_focus = true
	else:
		_smoothed_focus = _smoothed_focus.lerp(target_focus, clampf(follow_smoothness * delta, 0.0, 1.0))
		_current_zoom_mult = lerpf(_current_zoom_mult, target_zoom, clampf(coop_zoom_smoothness * delta, 0.0, 1.0))

	var desired := _smoothed_focus + get_effective_offset() * _current_zoom_mult
	global_position = global_position.lerp(desired, clampf(follow_smoothness * delta, 0.0, 1.0))


func _process(delta: float) -> void:
	# Compensate for Engine.time_scale so shake & punches remain crisp during hit-stop!
	var real_delta := delta / maxf(Engine.time_scale, 0.01) if Engine.time_scale < 0.99 else delta

	_punch_offset = _punch_offset.lerp(Vector3.ZERO, clampf(punch_return_speed * real_delta, 0.0, 1.0))
	_fov_offset = lerpf(_fov_offset, 0.0, clampf(fov_return_speed * real_delta, 0.0, 1.0))
	fov = _base_fov + _fov_offset

	if _has_focus:
		look_at(_smoothed_focus + _punch_offset * 0.35, Vector3.UP)

	var shake_local := Vector3.ZERO
	var roll_rad := 0.0
	if _trauma > 0.0:
		_trauma = maxf(_trauma - shake_decay * real_delta, 0.0)
		_noise_time += real_delta * 65.0
		var mag := _trauma * _trauma # Squared curve: heavy slams hit way harder than light taps.
		shake_local = Vector3(
			_noise.get_noise_2d(17.0, _noise_time) * max_shake_offset.x * mag,
			_noise.get_noise_2d(53.0, _noise_time) * max_shake_offset.y * mag,
			_noise.get_noise_2d(91.0, _noise_time) * max_shake_offset.z * mag
		)
		roll_rad = deg_to_rad(_noise.get_noise_2d(131.0, _noise_time) * max_shake_roll_deg * mag)

	h_offset = shake_local.x + _punch_offset.x
	v_offset = shake_local.y + _punch_offset.y
	if absf(roll_rad) > 0.0001:
		rotation.z = roll_rad


func add_trauma(amount: float) -> void:
	if not GameSettings.screen_shake:
		return
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func punch(direction: Vector3, strength: float = 0.35) -> void:
	if direction.length_squared() < 0.0001:
		return
	var dir := direction.normalized()
	_punch_offset += Vector3(dir.x, dir.y * 0.35, dir.z) * strength


func fov_kick(delta_fov: float) -> void:
	_fov_offset = clampf(_fov_offset + delta_fov, -6.0, 6.0)


func _compute_focus_and_zoom() -> Dictionary:
	if _target is PlayerSpawnMarker:
		var marker := _target as PlayerSpawnMarker
		if marker.spawned_player != null and is_instance_valid(marker.spawned_player):
			_target = marker.spawned_player
		elif get_tree() != null:
			var fallback_player := CoopPlayerSpawner.find_player_by_index(self, marker.player_index)
			if fallback_player == null:
				fallback_player = get_tree().get_first_node_in_group(&"player") as PlayerBase
			if fallback_player != null and is_instance_valid(fallback_player):
				_target = fallback_player

	var tracked: Array[Node3D] = []
	if enable_coop_framing and get_tree() != null:
		var living: Array[Node3D] = []
		var all_players: Array[Node3D] = []
		for node in get_tree().get_nodes_in_group(&"player"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			var n3 := node as Node3D
			all_players.append(n3)
			var is_dead := false
			if n3 is PlayerBase and (n3 as PlayerBase).health != null:
				is_dead = (n3 as PlayerBase).health.is_dead
			if not is_dead:
				living.append(n3)
		tracked = living if not living.is_empty() else all_players

	if tracked.is_empty():
		if _target != null and is_instance_valid(_target) and _target.is_inside_tree():
			return {"valid": true, "focus": _target.global_position, "zoom": 1.0}
		return {"valid": false, "focus": Vector3.ZERO, "zoom": 1.0}

	if tracked.size() == 1:
		return {"valid": true, "focus": tracked[0].global_position, "zoom": 1.0}

	var sum := Vector3.ZERO
	for p in tracked:
		sum += p.global_position
	var midpoint := sum / float(tracked.size())

	var max_sep := 0.0
	for i in range(tracked.size()):
		for j in range(i + 1, tracked.size()):
			var a := tracked[i].global_position
			var b := tracked[j].global_position
			var d := Vector2(a.x - b.x, a.z - b.z).length()
			if d > max_sep:
				max_sep = d

	var span := maxf(coop_zoom_max_distance - coop_zoom_start_distance, 0.1)
	var t := clampf((max_sep - coop_zoom_start_distance) / span, 0.0, 1.0)
	var zoom_mult := lerpf(1.0, coop_max_zoom_multiplier, t)
	return {"valid": true, "focus": midpoint, "zoom": zoom_mult}
