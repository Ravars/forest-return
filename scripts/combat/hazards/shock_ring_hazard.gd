class_name ShockRingHazard
extends Node3D
## Ring of force rolling outwards along the floor. Hits each player once as it passes;
## dashing through it is a clean dodge (and counts for the Tank's perfect dodge).

const COLOR := Color("#FF2A5F")
const START_RADIUS := 3.0
const END_RADIUS := 11.0
const SPEED := 8.5
const HALF_THICKNESS := 0.38
const RING_SHADER := preload("res://assets/vfx/centipede/shaders/fx_danger_ring.gdshader")

var damage: float = 14.0
var source: EnemyBase = null

var _radius: float = START_RADIUS
var _resolved: Array[Node3D] = []
var _material: ShaderMaterial = null


static func spawn_at(parent: Node, at: Vector3, p_damage: float, p_source: EnemyBase) -> ShockRingHazard:
	var ring := ShockRingHazard.new()
	ring.name = "ShockRingHazard"
	ring.damage = p_damage
	ring.source = p_source
	parent.add_child(ring)
	ring.global_position = Vector3(at.x, 0.0, at.z)
	return ring


func _ready() -> void:
	var quad := CentipedeFx.ground_quad(self, global_position + Vector3(0.0, 0.07, 0.0), END_RADIUS, RING_SHADER)
	_material = quad.material_override as ShaderMaterial
	_material.set_shader_parameter(&"color", COLOR)
	_material.set_shader_parameter(&"half_width", HALF_THICKNESS / END_RADIUS)
	_update_visual()


func _physics_process(delta: float) -> void:
	_radius += SPEED * delta
	if _radius >= END_RADIUS or (is_instance_valid(source) and source.health.is_dead):
		queue_free()
		return
	_update_visual()
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		if player == null or player in _resolved:
			continue
		var offset := player.global_position - global_position
		offset.y = 0.0
		if absf(offset.length() - _radius) > HALF_THICKNESS:
			continue
		_resolved.append(player)
		var hurtbox := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
		if hurtbox != null:
			hurtbox.receive_hit(HitData.create(damage, HitData.HitStrength.MID, 7.0, offset.normalized(), source))


func _update_visual() -> void:
	_material.set_shader_parameter(&"radius", _radius / END_RADIUS)
	_material.set_shader_parameter(&"alpha", smoothstep(0.0, 0.18, (END_RADIUS - _radius) / END_RADIUS))
