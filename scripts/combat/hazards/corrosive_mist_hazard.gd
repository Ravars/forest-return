class_name CorrosiveMistHazard
extends Node3D
## Bubbling #AEE81E lime corrosive chemical mist left by shattered Vial-Hauler flasks.
## Periodically damages players inside the cloud; when triggered by a Rack Explode chain-reaction
## (`damages_enemies = true`), also damages nearby enemies!

const COLOR_ACID := Color("#AEE81E")
const COLOR_OIL := Color("#3B4D12")
const COLOR_VAPOR := Color(0.74, 0.92, 0.30, 0.34)
const COLOR_BUBBLE := Color(0.85, 1.0, 0.35, 0.95)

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
var _puddle: MeshInstance3D
var _vapor: CPUParticles3D
var _bubbles: CPUParticles3D


static func spawn_at(
	parent: Node,
	world_pos: Vector3,
	p_radius: float = 1.9,
	p_lifetime: float = 4.5,
	p_tick_damage: float = 6.0,
	p_source: Variant = null, # May be gone already.
	p_damages_enemies: bool = false,
	p_excluded_enemy: Node = null
) -> CorrosiveMistHazard:
	var mist := CorrosiveMistHazard.new()
	mist.name = "CorrosiveMistHazard"
	mist.radius = maxf(p_radius, 0.6)
	mist.lifetime = maxf(p_lifetime, 0.5)
	mist.tick_damage = maxf(p_tick_damage, 1.0)
	mist.source_entity = p_source if is_instance_valid(p_source) else null
	mist.damages_enemies = p_damages_enemies
	mist.excluded_enemy = p_excluded_enemy
	mist.position = Vector3(world_pos.x, 0.05, world_pos.z)
	parent.add_child(mist)
	mist.global_position = Vector3(world_pos.x, 0.05, world_pos.z)
	return mist


func _ready() -> void:
	_build_visuals()


func _build_visuals() -> void:
	# Glossy inked puddle; its border sits on the real damage radius.
	_puddle = CentipedeFx.puddle(self, global_position, radius, 0.0, COLOR_ACID, COLOR_OIL)

	_vapor = CentipedeFx.make_particles(CentipedeFx.PUFF, COLOR_VAPOR, 9, 0.5, 1.5, radius * 0.62, -0.7)
	_vapor.explosiveness = 0.0
	_vapor.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_vapor.emission_sphere_radius = radius * 0.6
	_vapor.position.y = 0.35
	add_child(_vapor)
	_vapor.emitting = true

	_bubbles = CentipedeFx.make_particles(CentipedeFx.BUBBLE, COLOR_BUBBLE, 8, 0.9, 0.9, 0.24, -0.8)
	_bubbles.explosiveness = 0.0
	_bubbles.spread = 20.0
	_bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_bubbles.emission_ring_axis = Vector3.UP
	_bubbles.emission_ring_height = 0.05
	_bubbles.emission_ring_radius = radius * 0.8
	_bubbles.emission_ring_inner_radius = 0.0
	_bubbles.position.y = 0.1
	add_child(_bubbles)
	_bubbles.emitting = true


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_tick_timer = tick_interval
		_apply_mist_tick()

	if _elapsed >= lifetime:
		queue_free()
	elif _elapsed >= lifetime - 0.7:
		var fade := clampf((lifetime - _elapsed) / 0.7, 0.0, 1.0)
		(_puddle.material_override as ShaderMaterial).set_shader_parameter(&"alpha", fade)
		_vapor.emitting = false
		_bubbles.emitting = false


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
