class_name MagneticChainHook
extends Area3D
## Electromagnet claw fired on a chain by N3 The Magnet-Wench.
## Latches onto PlayerTank (if not invulnerable) to reel them inward, or embeds in the floor or a wall on a miss.
## The look is the winch's own magnet on a chain of real links; none of it touches the hit behaviour.

signal hook_latched(target_body: Node3D)
signal hook_missed(end_position: Vector3)
## The magnet is back at the boom after `retract()`; the hook frees itself right after.
signal hook_returned

enum Look { FLYING, LATCHED, STUCK, RETURNING }

const MODEL := preload("res://assets/enemies/magnet_wench/N3_TheMagnetWench.glb")
const COLOR_MAGNET_ORANGE := Color(1.0, 0.478431, 0.133333, 1.0) # #FF7A22
const COLOR_HOT_CORE := Color(1.0, 0.86, 0.62)
const COLOR_CHAIN_IRON := Color(0.30, 0.28, 0.27)
const COLOR_DUST := Color(0.66, 0.60, 0.52, 0.75)
const LINK_PITCH := 0.15
const MAX_LINKS := 120
const RETURN_TIME := 0.10

static var _magnet_mesh: Mesh = null
static var _prong_mesh: Mesh = null
static var _claw_rest: Vector3 = Vector3.ZERO
static var _hot_mat: StandardMaterial3D = null
static var _glow_mat: StandardMaterial3D = null
static var _link_mesh: ArrayMesh = null

var origin_pos: Vector3 = Vector3.ZERO
var travel_dir: Vector3 = Vector3.FORWARD
var speed: float = 18.0
var max_range: float = 15.0
var damage: float = 12.0
var source_enemy: Node3D = null

var _traveled: float = 0.0
var _resolved: bool = false
var _look: Look = Look.FLYING
var _look_time: float = 0.0
var _hit_wall: bool = false
var _needs_landing: bool = false
var _rig: Node3D = null
var _prongs: Node3D = null
var _chain: MultiMeshInstance3D = null
var _trail: CPUParticles3D = null
var _next_arc: float = 0.0
var _return_from: Vector3 = Vector3.ZERO


static func launch_hook(
	parent: Node,
	origin: Vector3,
	direction: Vector3,
	p_speed: float,
	p_max_range: float,
	p_damage: float,
	source: Node3D
) -> MagneticChainHook:
	var hook := MagneticChainHook.new()
	hook.name = "MagneticChainHook"
	hook.origin_pos = origin
	var flat_dir := Vector3(direction.x, 0.0, direction.z).normalized()
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	hook.travel_dir = flat_dir
	hook.speed = p_speed
	hook.max_range = p_max_range
	hook.damage = p_damage
	hook.source_enemy = source
	hook.position = origin
	parent.add_child(hook)
	hook.global_position = origin
	return hook


func _ready() -> void:
	collision_layer = 32 # EnemyHitbox
	collision_mask = 17 # World (1) + PlayerHurtbox (16)
	monitoring = true
	monitorable = false

	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.42
	col.shape = sphere
	add_child(col)

	rotation.y = atan2(travel_dir.x, travel_dir.z)
	_build_look()
	_update_chain_visual()

	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _needs_landing:
		_needs_landing = false
		_land()
	if _resolved:
		return
	var step := speed * delta
	global_position += travel_dir * step
	_traveled += step

	if _traveled >= max_range:
		_resolved = true
		monitoring = false
		_stick(false)
		hook_missed.emit(global_position)


func _process(delta: float) -> void:
	_look_time += delta
	match _look:
		Look.FLYING:
			_rig.rotation.z += delta * 9.0
			_crackle(0.05, 0.5)
		Look.LATCHED:
			_prongs.scale = _prongs.scale.lerp(Vector3(0.74, 1.0, 0.74), clampf(delta * 26.0, 0.0, 1.0))
			_crackle(0.045, 0.75)
		Look.STUCK:
			# Three hauls of the winch shake the buried claw.
			var haul := maxf(sin(_look_time * TAU / 0.33), 0.0)
			_rig.rotation.z = sin(_look_time * 70.0) * 0.07 * haul
			_crackle(0.12, 0.4)
		Look.RETURNING:
			var t := clampf(_look_time / RETURN_TIME, 0.0, 1.0)
			global_position = _return_from.lerp(get_chain_anchor(), t * t)
			if t >= 1.0:
				hook_returned.emit()
				queue_free()
				return
	_update_chain_visual()


func update_anchored_to(target_pos: Vector3) -> void:
	global_position = target_pos
	var away := target_pos - get_chain_anchor()
	if Vector2(away.x, away.z).length_squared() > 0.04:
		rotation.y = atan2(away.x, away.z)


## Lets go and snaps back to the boom. Harmless: it no longer hits anything.
func retract() -> void:
	if _look == Look.RETURNING:
		return
	_resolved = true
	_needs_landing = false
	set_deferred(&"monitoring", false)
	_look = Look.RETURNING
	_look_time = 0.0
	_return_from = global_position
	_trail.emitting = false


## Where the chain leaves the winch: the wheel at the tip of its boom, if it has one.
func get_chain_anchor() -> Vector3:
	if is_instance_valid(source_enemy) and source_enemy.is_inside_tree() and source_enemy.has_method(&"get_chain_anchor"):
		return source_enemy.call(&"get_chain_anchor")
	return origin_pos


func _on_area_entered(area: Area3D) -> void:
	if _resolved:
		return
	if area is Hurtbox3D:
		var hb := area as Hurtbox3D
		if hb.owner_entity == null or hb.owner_entity == source_enemy or not (hb.owner_entity is Node3D):
			return
		var target_3d := hb.owner_entity as Node3D
		var pull_dir := (origin_pos - target_3d.global_position)
		pull_dir.y = 0.0
		pull_dir = pull_dir.normalized() if pull_dir.length_squared() > 0.001 else -travel_dir
		var hit := HitData.create(
			damage,
			HitData.HitStrength.LIGHT,
			2.0,
			pull_dir,
			source_enemy
		)
		if hb.receive_hit(hit):
			_resolved = true
			set_deferred(&"monitoring", false)
			_show_latch()
			hook_latched.emit(target_3d)


func _on_body_entered(body: Node3D) -> void:
	if _resolved or body == source_enemy:
		return
	if body is StaticBody3D or body is CSGShape3D:
		_resolved = true
		set_deferred(&"monitoring", false)
		_stick(true)
		hook_missed.emit(global_position)


func _show_latch() -> void:
	_look = Look.LATCHED
	_look_time = 0.0
	_rig.rotation.z = 0.0
	var host := get_parent()
	var at := global_position + travel_dir * 0.3
	var star := CentipedeFx.burst(host, at, CentipedeFx.STAR, COLOR_HOT_CORE, 1, 0.01, 0.2, 1.8, 0.0)
	star.scale_amount_min = 1.0
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, COLOR_MAGNET_ORANGE, 16, 9.0, 0.35, 0.24, 9.0, -travel_dir + Vector3.UP * 0.6, 60.0)
	CentipedeFx.shockwave(host, Vector3(at.x, _floor_y() + 0.08, at.z), 1.5, COLOR_MAGNET_ORANGE, 0.3)


func _stick(wall: bool) -> void:
	_hit_wall = wall
	_look = Look.STUCK
	_look_time = 0.0
	_trail.emitting = false
	_needs_landing = true


## Buries the claw: straight into a wall, or down through the last hand's breadth into the floor.
func _land() -> void:
	if _hit_wall:
		_rig.position = Vector3(0.0, 0.0, 0.12)
		_burst_debris(global_position + travel_dir * 0.4, -travel_dir)
		return
	var fall := _floor_y() + 0.17 - global_position.y
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_rig, ^"position:y", fall, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_rig, ^"rotation:x", deg_to_rad(52.0), 0.10)
	tw.chain().tween_callback(func() -> void:
		_burst_debris(global_position + Vector3(0.0, fall - 0.12, 0.0) + travel_dir * 0.25, Vector3.UP))


func _burst_debris(at: Vector3, out: Vector3) -> void:
	var host := get_parent()
	if host == null:
		return
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, Color("#8B8174"), 12, 6.0, 0.6, 0.24, 15.0, out + Vector3.UP * 0.5, 50.0)
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, COLOR_MAGNET_ORANGE, 12, 8.0, 0.3, 0.22, 9.0, out, 60.0)
	if _hit_wall:
		CentipedeFx.burst(host, at, CentipedeFx.PUFF, COLOR_DUST, 6, 2.4, 0.6, 0.8, -0.5, out, 50.0)
		return
	CentipedeFx.dust_ring(host, at + Vector3(0.0, 0.08, 0.0), 0.45, COLOR_DUST, 10, 2.8)
	CentipedeFx.shockwave(host, at + Vector3(0.0, 0.08, 0.0), 1.4, COLOR_DUST, 0.3)


func _floor_y() -> float:
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 4.0, 1)
	var found := get_world_3d().direct_space_state.intersect_ray(query) if Engine.is_in_physics_frame() and not _look == Look.LATCHED else {}
	return (found.position as Vector3).y if not found.is_empty() else origin_pos.y - 1.15


## Short electric arcs jumping around the claw and back along the chain.
func _crackle(every: float, along_chain: float) -> void:
	_next_arc -= get_process_delta_time()
	if _next_arc > 0.0 or get_parent() == null:
		return
	_next_arc = every * randf_range(0.7, 1.4)
	var core := _rig.global_position
	var basis_now := _rig.global_transform.basis
	var spin := randf() * TAU
	var tip := core + basis_now * Vector3(cos(spin) * 0.42, sin(spin) * 0.42, 0.45)
	CentipedeFx.arc(get_parent(), core + basis_now * Vector3(cos(spin) * 0.2, sin(spin) * 0.2, -0.05), tip, COLOR_HOT_CORE, 0.035, 0.07)
	if randf() < along_chain:
		var back := (get_chain_anchor() - core)
		var from := core + back * randf_range(0.05, 0.75)
		var length := minf(0.9, back.length() * 0.3)
		CentipedeFx.arc(get_parent(), from, from + back.normalized() * length, COLOR_MAGNET_ORANGE, 0.045, 0.08)


func _build_look() -> void:
	_load_shared()
	_rig = Node3D.new()
	add_child(_rig)
	# The model's magnet hangs down from its shackle; here it points along +Z.
	var pose := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.0, -0.30))
	var holder := Node3D.new()
	holder.transform = pose
	_rig.add_child(holder)
	for mesh in [_magnet_mesh, _prong_mesh]:
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in (mesh as Mesh).get_surface_count():
			var mat := (mesh as Mesh).surface_get_material(i)
			if mat != null and mat.resource_name.contains("CoilGlow"):
				part.set_surface_override_material(i, _hot_mat)
		var pivot := Node3D.new()
		holder.add_child(pivot)
		pivot.add_child(part)
		part.position = -_claw_rest
		if mesh == _prong_mesh:
			# Scaled on the pivot, so the prongs close around the target.
			_prongs = pivot

	var glow := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.7
	quad.material = _glow_mat
	glow.mesh = quad
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig.add_child(glow)

	_trail = CentipedeFx.make_particles(CentipedeFx.SPARK, COLOR_MAGNET_ORANGE, 14, 2.4, 0.32, 0.2, 5.0)
	_trail.explosiveness = 0.0
	_trail.spread = 180.0
	_trail.local_coords = false
	add_child(_trail)
	_trail.emitting = true

	_chain = MultiMeshInstance3D.new()
	var links := MultiMesh.new()
	links.transform_format = MultiMesh.TRANSFORM_3D
	links.use_colors = true
	links.mesh = _link_mesh
	links.instance_count = MAX_LINKS
	links.visible_instance_count = 0
	_chain.multimesh = links
	_chain.top_level = true
	_chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_chain)
	_chain.global_transform = Transform3D.IDENTITY


## Lays the links from the claw back to the boom. They stay evenly spaced from the claw, so the chain
## visibly runs out of the winch and back in.
func _update_chain_visual() -> void:
	if _chain == null:
		return
	var from := _rig.global_transform * Vector3(0.0, 0.0, -0.30)
	var to := get_chain_anchor()
	var line := to - from
	var dist := line.length()
	var links := _chain.multimesh
	if dist < 0.05:
		links.visible_instance_count = 0
		return
	var dir := line / dist
	var side := dir.cross(Vector3.UP).normalized() if absf(dir.y) < 0.98 else Vector3.RIGHT
	var sag := 0.0
	var wave := 0.0
	match _look:
		Look.FLYING:
			sag = minf(dist * 0.035, 0.32)
			wave = 0.13 * minf(dist * 0.25, 1.0)
		Look.LATCHED:
			wave = 0.035
		Look.STUCK:
			sag = 0.30 * maxf(-sin(_look_time * TAU / 0.33), 0.0) + 0.03
			wave = 0.03
		Look.RETURNING:
			wave = 0.20
	var count := mini(int(dist / LINK_PITCH) + 1, MAX_LINKS)
	links.visible_instance_count = count
	var previous := from
	for i in count:
		var along := (float(i) + 0.5) * LINK_PITCH
		var u := minf(along / dist, 1.0)
		var belly := 4.0 * u * (1.0 - u)
		var ripple := sin(along * 3.1 + _look_time * 34.0) * wave * minf(belly * 1.6, 1.0)
		var at := from + dir * minf(along, dist) + side * ripple - Vector3(0.0, belly * sag, 0.0)
		var forward := at - previous
		forward = forward.normalized() if forward.length_squared() > 0.0001 else dir
		previous = at
		var across := forward.cross(Vector3.UP if absf(forward.y) < 0.98 else Vector3.RIGHT).normalized()
		if i % 2 == 1:
			across = forward.cross(across)
		links.set_instance_transform(i, Transform3D(Basis(across, forward.cross(across), forward), at))
		# Bright pulses run down the chain towards the claw.
		var pulse := pow(0.5 + 0.5 * sin(along * 2.4 + _look_time * 22.0), 6.0)
		links.set_instance_color(i, COLOR_CHAIN_IRON.lerp(COLOR_MAGNET_ORANGE, pulse))


static func _load_shared() -> void:
	if _magnet_mesh != null:
		return
	var model := MODEL.instantiate()
	_magnet_mesh = (model.find_child("Wench_Magnet", true, false) as MeshInstance3D).mesh
	_prong_mesh = (model.find_child("Wench_Prongs", true, false) as MeshInstance3D).mesh
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_claw_rest = skeleton.get_bone_global_rest(skeleton.find_bone("Claw")).origin
	model.free()

	_hot_mat = StandardMaterial3D.new()
	_hot_mat.albedo_color = COLOR_MAGNET_ORANGE
	_hot_mat.emission_enabled = true
	_hot_mat.emission = COLOR_MAGNET_ORANGE
	_hot_mat.emission_energy_multiplier = 3.0

	_glow_mat = CentipedeFx.particle_material(CentipedeFx.GLOW, true).duplicate() as StandardMaterial3D
	_glow_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_glow_mat.vertex_color_use_as_albedo = false
	_glow_mat.albedo_color = Color(COLOR_MAGNET_ORANGE, 0.55)

	var iron := StandardMaterial3D.new()
	iron.vertex_color_use_as_albedo = true
	iron.roughness = 0.5
	iron.emission_enabled = true
	iron.emission = COLOR_MAGNET_ORANGE
	iron.emission_energy_multiplier = 0.10
	_link_mesh = _make_link(0.105, 0.058, 0.024)
	_link_mesh.surface_set_material(0, iron)


## One oval chain link lying in its XZ plane, long side along Z.
static func _make_link(half_length: float, half_width: float, wire: float) -> ArrayMesh:
	const RING := 10
	const SIDES := 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RING:
		var a := TAU * float(i) / RING
		var out := Vector3(cos(a), 0.0, sin(a))
		var centre := out * half_width + Vector3(0.0, 0.0, signf(roundf(sin(a) * 100.0)) * (half_length - half_width))
		for j in SIDES:
			var b := TAU * (float(j) + 0.5) / SIDES
			var normal := out * cos(b) + Vector3.UP * sin(b)
			st.set_normal(normal)
			st.add_vertex(centre + normal * wire * 1.3)
	for i in RING:
		for j in SIDES:
			var p := i * SIDES + j
			var q := i * SIDES + (j + 1) % SIDES
			var r := ((i + 1) % RING) * SIDES + j
			var s := ((i + 1) % RING) * SIDES + (j + 1) % SIDES
			for v in [p, r, q, q, r, s]:
				st.add_index(v)
	return st.commit()
