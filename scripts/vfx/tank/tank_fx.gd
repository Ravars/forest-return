class_name TankFx
extends RefCounted
## One-shot effects for the Tank, built on the shared CentipedeFx sprites and shaders.
## Player palette only: gold = normal swings, cyan + emerald = charged and special moves.

const GOLD := Color("#E8A848")
const AMBER := Color("#FF9E2C")
const CYAN := Color("#66FFF0")
const EMERALD := Color("#4DFF33")
const LEAF := Color("#5E9E38")
const LEAF_DARK := Color("#2F6A2A")
const BARK := Color("#7A4C2A")
const DUST := Color(0.60, 0.55, 0.44, 0.80)
const STONE := Color("#8C8A82")

const CRACKS_SHADER := preload("res://assets/vfx/tank/shaders/fx_ground_cracks.gdshader")
const ROOT_SCENE := preload("res://assets/vfx/tank/root_spikes.glb")
const FLOOR_OFFSET := 0.03

static var _root_meshes: Array[Mesh] = []


## Horizontal crescent that follows the player. Angles: 0 = forward, + = the Tank's right.
static func swing(player: Node3D, height: float, from_deg: float, sweep_deg: float, roll_deg: float, color: Color, duration: float, outer: float = 2.35) -> void:
	var local := Transform3D(Basis(Vector3.FORWARD, deg_to_rad(roll_deg)), Vector3(0.0, height, 0.0))
	CentipedeFx.slash(player, player.global_transform * local, outer * 0.42, outer, from_deg, sweep_deg, color, duration)


## Crescent in the vertical plane. Angles: 0 = forward, 90 = straight up.
static func overhead(player: Node3D, height: float, from_deg: float, sweep_deg: float, color: Color, duration: float, outer: float = 2.35, side: float = 0.0) -> void:
	var local := Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), Vector3(side, height, 0.0))
	CentipedeFx.slash(player, player.global_transform * local, outer * 0.46, outer, from_deg, sweep_deg, color, duration)


## Glowing fissures. `half_angle_deg` 180 = all around, less = a cone along `forward`.
static func cracks(host: Node, at: Vector3, forward: Vector3, radius: float, half_angle_deg: float, color: Color, life: float) -> void:
	var mi := CentipedeFx.ground_quad(host, Vector3(at.x, at.y + FLOOR_OFFSET, at.z), radius, CRACKS_SHADER)
	mi.rotation.y = atan2(-forward.x, -forward.z)
	var mat := mi.material_override as ShaderMaterial
	mat.set_shader_parameter(&"color", color)
	mat.set_shader_parameter(&"half_angle", deg_to_rad(half_angle_deg))
	mat.set_shader_parameter(&"seed", randf() * 40.0)
	mat.set_shader_parameter(&"cool", 0.0)
	var tw := mi.create_tween()
	CentipedeFx.tween_param(tw, mat, &"reach", 0.15, 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(life * 0.25)
	CentipedeFx.tween_param(tw, mat, &"cool", 0.0, 1.0, life * 0.75)
	tw.tween_callback(mi.queue_free)


## One gnarled root that punches out of the floor, holds, then sinks back.
static func root_spike(host: Node, at: Vector3, yaw: float, lean_deg: float, size: float, delay: float, hold: float) -> void:
	if _root_meshes.is_empty():
		_load_root_meshes()
	var mi := MeshInstance3D.new()
	mi.mesh = _root_meshes[randi() % _root_meshes.size()]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	mi.global_position = at
	mi.rotation = Vector3(0.0, yaw, -deg_to_rad(lean_deg))
	mi.scale = Vector3(size, 0.01, size)
	mi.visible = false
	var tw := mi.create_tween()
	tw.tween_interval(maxf(delay, 0.001))
	tw.tween_property(mi, ^"visible", true, 0.0)
	tw.tween_property(mi, ^"scale", Vector3.ONE * size, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold)
	tw.tween_property(mi, ^"scale", Vector3(size * 0.7, 0.01, size * 0.7), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)


## Ring of roots. Negative `lean_deg` curls them inwards (cage), positive bursts outwards.
static func root_ring(host: Node, center: Vector3, radius: float, count: int, size: float, hold: float, lean_deg: float = -16.0, delay: float = 0.0) -> void:
	var phase := randf() * TAU
	for i in range(count):
		var a := phase + TAU * float(i) / float(count) + randf_range(-0.12, 0.12)
		var at := center + Vector3(cos(a), 0.0, -sin(a)) * radius * randf_range(0.92, 1.08)
		root_spike(host, at, a, lean_deg, size * randf_range(0.8, 1.15), delay + randf() * 0.05, hold)


static func leaves(host: Node, at: Vector3, amount: int, speed: float, dir: Vector3 = Vector3.UP, spread: float = 75.0, life: float = 0.8) -> void:
	CentipedeFx.burst(host, at, CentipedeFx.PETAL, LEAF, amount, speed, life, 0.20, 5.0, dir, spread)
	CentipedeFx.burst(host, at, CentipedeFx.PETAL, LEAF_DARK, maxi(amount / 2, 1), speed * 0.8, life, 0.24, 5.0, dir, spread)


## Bright star + sparks + chips where the maul connects.
static func impact(host: Node, at: Vector3, away: Vector3, power: float, color: Color) -> void:
	var star := CentipedeFx.burst(host, at, CentipedeFx.STAR, Color.WHITE, 1, 0.0, 0.13 + 0.05 * power, 1.3 + power * 0.9, 0.0)
	star.lifetime_randomness = 0.0
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, color, 7 + int(power * 7.0), 7.0 + power * 4.0, 0.28, 0.34, 9.0, away + Vector3.UP * 0.5, 55.0)
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, BARK, 4 + int(power * 5.0), 5.0 + power * 2.0, 0.55, 0.20, 16.0, away + Vector3.UP, 60.0)
	CentipedeFx.burst(host, at, CentipedeFx.PUFF, DUST, 3 + int(power * 3.0), 2.2, 0.38, 0.6 + power * 0.3, -0.5, away, 80.0)


## Shared floor hit for every slam; `power` 0..1.6 scales it from combo finisher to perfect release.
static func ground_slam(host: Node, at: Vector3, forward: Vector3, power: float, ring: Color, crack: Color) -> void:
	var floor_at := Vector3(at.x, at.y + FLOOR_OFFSET, at.z)
	cracks(host, at, forward, 2.2 + power * 1.1, 180.0, crack, 0.9 + power * 0.4)
	CentipedeFx.shockwave(host, floor_at + Vector3.UP * 0.03, 2.0 + power * 1.0, ring, 0.32 + power * 0.06, 0.20)
	CentipedeFx.dust_ring(host, floor_at + Vector3.UP * 0.15, 0.8, DUST, 10 + int(power * 6.0), 3.4 + power * 1.6, 0.75 + power * 0.25)
	CentipedeFx.burst(host, floor_at + Vector3.UP * 0.2, CentipedeFx.SHARD, STONE, 8 + int(power * 6.0), 7.0 + power * 2.0, 0.7, 0.26, 19.0, Vector3.UP, 48.0)
	CentipedeFx.burst(host, floor_at + Vector3.UP * 0.3, CentipedeFx.SPARK, ring, 8 + int(power * 8.0), 9.0 + power * 3.0, 0.34, 0.42, 12.0, Vector3.UP, 60.0)
	leaves(host, floor_at + Vector3.UP * 0.4, 6 + int(power * 5.0), 6.0)


## Fissure cone with roots marching away from the maul head.
static func ground_wave(host: Node, at: Vector3, forward: Vector3, length: float, color: Color, size: float) -> void:
	cracks(host, at, forward, length * 1.15, 30.0, color, 1.1)
	var right := forward.cross(Vector3.UP)
	const STEPS := 4
	for i in range(STEPS):
		var f := float(i + 1) / float(STEPS)
		var spread := f * length * 0.24
		for side in ([-1.0, 1.0] if i > 0 else [0.0]):
			var pos: Vector3 = at + forward * length * f * 0.86 + right * side * spread
			root_spike(host, pos, atan2(-forward.z, forward.x), 22.0, size * lerpf(1.0, 0.72, f), 0.03 + 0.045 * i, 0.16)


static func _load_root_meshes() -> void:
	var scene := ROOT_SCENE.instantiate()
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		_root_meshes.append((node as MeshInstance3D).mesh)
	scene.free()
