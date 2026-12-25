class_name StalkerFx
extends RefCounted
## One-shot effects for the Bamboo Stalker, built on the shared CentipedeFx sprites.
## Sap gold for the spear's tip, cane green and agave teal for everything that grows.

const SAP := Color("#FFC24A")
const SAP_LIGHT := Color("#FFF0B8")
const CANE := Color("#C4D05E")
const TEAL := Color("#7FD0BC")
const TEAL_DARK := Color("#2F7A6A")
const HUSK := Color("#8A6B42")
const DUST := Color(0.62, 0.58, 0.46, 0.75)

const STALK_SCENE := preload("res://assets/vfx/stalker/bamboo_stalks.glb")

static var _meshes: Array[Mesh] = []
static var _cane: StandardMaterial3D


## A bamboo spike that shoots up, stands for `hold` seconds and sinks back. It leans towards `lean`.
static func stalk(host: Node, at: Vector3, lean: Vector3, size: float, delay: float, hold: float) -> Node3D:
	if _meshes.is_empty():
		var scene := STALK_SCENE.instantiate()
		for node in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes.append((node as MeshInstance3D).mesh)
		scene.free()
		# The colours are painted on the mesh, the ink line included.
		_cane = StandardMaterial3D.new()
		_cane.vertex_color_use_as_albedo = true
		_cane.roughness = 0.75
		_cane.emission_enabled = true
		_cane.emission = Color(0.10, 0.11, 0.04)
	# The pivot leans, the mesh in it turns, so every spike shows another side.
	var pivot := Node3D.new()
	host.add_child(pivot)
	pivot.global_position = at
	pivot.rotation = Vector3(lean.z, 0.0, -lean.x) * randf_range(0.10, 0.28)
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[randi() % _meshes.size()]
	mi.material_override = _cane
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.rotation.y = randf() * TAU
	pivot.add_child(mi)
	pivot.scale = Vector3(size, 0.01, size)
	pivot.visible = false
	var tw := pivot.create_tween()
	tw.tween_interval(maxf(delay, 0.001))
	tw.tween_callback(pivot.show)
	tw.tween_property(pivot, ^"scale", Vector3.ONE * size, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(hold - 0.4, 0.05))
	tw.tween_callback(sink.bind(pivot))
	return pivot


static func sink(pivot: Node3D) -> void:
	var tw := pivot.create_tween()
	tw.tween_property(pivot, ^"scale", Vector3(pivot.scale.x * 0.7, 0.01, pivot.scale.z * 0.7), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(pivot.queue_free)


static func stalk_ring(host: Node, at: Vector3, radius: float, count: int, size: float, hold: float, delay: float = 0.0) -> void:
	var phase := randf() * TAU
	for i in count:
		var a := phase + TAU * i / count
		var out := Vector3(cos(a), 0.0, sin(a))
		stalk(host, at + out * radius * randf_range(0.85, 1.1), out, size * randf_range(0.8, 1.15), delay + randf() * 0.05, hold)


static func leaves(host: Node, at: Vector3, amount: int, speed: float, dir: Vector3 = Vector3.UP, spread: float = 65.0, life: float = 0.7) -> void:
	CentipedeFx.burst(host, at, CentipedeFx.PETAL, TEAL, amount, speed, life, 0.20, 4.0, dir, spread)
	CentipedeFx.burst(host, at, CentipedeFx.PETAL, CANE, maxi(amount / 2, 1), speed * 0.8, life, 0.17, 4.0, dir, spread)


## The arc drawn by the spear's tip: a broad pale one with a thin bright edge. Angles: 0 = forward, + = right.
static func sweep(player: Node3D, height: float, from_deg: float, sweep_deg: float, roll_deg: float, color: Color, duration: float, outer: float = 2.65) -> void:
	var local := Transform3D(Basis(Vector3.FORWARD, deg_to_rad(roll_deg)), Vector3(0.0, height, 0.0))
	CentipedeFx.slash(player, player.global_transform * local, outer * 0.60, outer, from_deg, sweep_deg, color, duration)
	CentipedeFx.slash(player, player.global_transform * local, outer * 0.90, outer * 1.05, from_deg, sweep_deg, SAP_LIGHT, duration * 0.85)


static func thrust(player: Node3D, height: float, reach: float, width: float, color: Color, duration: float) -> void:
	RoseFx.thrust(player, height, reach, width, color, duration, 0.0, 0.5)


static func hit(host: Node, at: Vector3, away: Vector3, power: float) -> void:
	var star := CentipedeFx.burst(host, at, CentipedeFx.STAR, SAP_LIGHT, 1, 0.0, 0.12 + 0.04 * power, 1.0 + power, 0.0)
	star.lifetime_randomness = 0.0
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, SAP, 5 + int(power * 7.0), 7.0 + power * 4.0, 0.26, 0.30, 8.0, away + Vector3.UP * 0.4, 45.0)
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, HUSK, 2 + int(power * 4.0), 5.0, 0.5, 0.15, 15.0, away + Vector3.UP, 55.0)


## A hit with the tip rings out: a thin gold circle and sparks running on past the enemy.
static func tip_hit(host: Node, at: Vector3, away: Vector3, floor_y: float) -> void:
	CentipedeFx.burst(host, at, CentipedeFx.STAR, Color.WHITE, 1, 0.0, 0.16, 2.3, 0.0)
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, SAP, 12, 12.0, 0.26, 0.36, 4.0, away, 16.0)
	CentipedeFx.shockwave(host, Vector3(at.x, floor_y + 0.06, at.z), 1.3, SAP, 0.24, 0.10)
