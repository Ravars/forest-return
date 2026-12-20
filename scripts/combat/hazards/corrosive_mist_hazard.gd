class_name CorrosiveMistHazard
extends Node3D
## Bubbling #AEE81E lime corrosive chemical mist left by shattered Vial-Hauler flasks.
## Periodically damages players inside the cloud; when triggered by a Rack Explode chain-reaction
## (`damages_enemies = true`), also damages nearby enemies!

const COLOR_MIST_FILL := Color(0.682353, 0.909804, 0.117647, 0.34) # #AEE81E
const COLOR_MIST_RING := Color(0.75, 1.0, 0.2, 0.78)

var radius: float = 1.9
var lifetime: float = 4.5
var tick_interval: float = 0.65
var tick_damage: float = 6.0
var damages_player: bool = true
var damages_enemies: bool = false
var source_entity: Node = null
var excluded_enemy: Node = null

var _elapsed: float = 0.0
var _tick_timer: float = 0.15
var _disc_mat: StandardMaterial3D
var _ring_mat: StandardMaterial3D
var _ring_mesh: MeshInstance3D


static func spawn_at(
	parent: Node,
	world_pos: Vector3,
	p_radius: float = 1.9,
	p_lifetime: float = 4.5,
	p_tick_damage: float = 6.0,
	p_source: Node = null,
	p_damages_enemies: bool = false,
	p_excluded_enemy: Node = null
) -> CorrosiveMistHazard:
	var mist := CorrosiveMistHazard.new()
	mist.name = "CorrosiveMistHazard"
	mist.radius = maxf(p_radius, 0.6)
	mist.lifetime = maxf(p_lifetime, 0.5)
	mist.tick_damage = maxf(p_tick_damage, 1.0)
	mist.source_entity = p_source
	mist.damages_enemies = p_damages_enemies
	mist.excluded_enemy = p_excluded_enemy
	mist.position = Vector3(world_pos.x, 0.05, world_pos.z)
	parent.add_child(mist)
	mist.global_position = Vector3(world_pos.x, 0.05, world_pos.z)
	return mist


func _ready() -> void:
	_build_visuals()


func _build_visuals() -> void:
	_disc_mat = StandardMaterial3D.new()
	_disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_disc_mat.albedo_color = COLOR_MIST_FILL

	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.05
	cyl.radial_segments = 22
	cyl.material = _disc_mat
	disc.mesh = cyl
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)

	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color = COLOR_MIST_RING

	_ring_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(radius - 0.14, 0.2)
	torus.outer_radius = radius
	torus.rings = 22
	torus.ring_segments = 8
	torus.material = _ring_mat
	_ring_mesh.mesh = torus
	_ring_mesh.position.y = 0.04
	_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring_mesh)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _ring_mesh != null:
		var pulse := 1.0 + sin(_elapsed * 6.5) * 0.04
		_ring_mesh.scale = Vector3(pulse, 1.0, pulse)

	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_tick_timer = tick_interval
		_apply_mist_tick()

	if _elapsed >= lifetime:
		queue_free()
	elif _elapsed >= lifetime - 0.7:
		var fade := clampf((lifetime - _elapsed) / 0.7, 0.0, 1.0)
		if _disc_mat != null:
			_disc_mat.albedo_color.a = COLOR_MIST_FILL.a * fade
		if _ring_mat != null:
			_ring_mat.albedo_color.a = COLOR_MIST_RING.a * fade


func _apply_mist_tick() -> void:
	if get_tree() == null:
		return

	if damages_player:
		for node in get_tree().get_nodes_in_group(&"player"):
			if node is Node3D:
				_try_damage_target(node as Node3D)

	if damages_enemies:
		for node in get_tree().get_nodes_in_group(&"enemies"):
			if node is Node3D and node != excluded_enemy:
				_try_damage_target(node as Node3D)


func _try_damage_target(target: Node3D) -> void:
	if target == null or not is_instance_valid(target):
		return
	var diff := target.global_position - global_position
	if Vector2(diff.x, diff.z).length() > radius:
		return
	var hurtbox := target.get_node_or_null("Hurtbox3D") as Hurtbox3D
	if hurtbox == null or hurtbox.invulnerable:
		return
	var hd := HitData.create(tick_damage, HitData.HitStrength.LIGHT, 0.0, Vector3.ZERO, source_entity, 0.0, false)
	hurtbox.receive_hit(hd)
