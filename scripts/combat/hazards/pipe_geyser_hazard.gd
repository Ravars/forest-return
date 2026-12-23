class_name PipeGeyserHazard
extends Node3D
## Scalding sap geyser from a floor pipe: a crimson disc fills, then a column erupts once.

const COLOR_WARNING := Color("#FF2A5F")
const COLOR_SAP := Color("#4DFFBE")
const COLOR_STONE := Color("#5B6C76")
const COLOR_DUST := Color(0.62, 0.70, 0.70, 0.85)

var radius: float = 1.9
var delay: float = 0.8
var damage: float = 14.0
var source: EnemyBase = null

var _elapsed: float = 0.0


static func spawn_at(parent: Node, at: Vector3, p_radius: float, p_delay: float, p_damage: float, p_source: EnemyBase) -> PipeGeyserHazard:
	var geyser := PipeGeyserHazard.new()
	geyser.name = "PipeGeyserHazard"
	geyser.radius = p_radius
	geyser.delay = p_delay
	geyser.damage = p_damage
	geyser.source = p_source
	parent.add_child(geyser)
	geyser.global_position = Vector3(at.x, 0.0, at.z)
	CentipedeFx.telegraph(geyser, geyser.global_position + Vector3(0.0, 0.055, 0.0), p_radius, p_delay, COLOR_WARNING)
	return geyser


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if is_instance_valid(source) and source.health.is_dead:
		queue_free()
	elif _elapsed >= delay:
		_erupt()
		queue_free()


func _erupt() -> void:
	var host := get_parent()
	var at := global_position
	CentipedeFx.column(host, at, radius * 0.45, radius * 0.75, 3.4, COLOR_SAP, 0.0, 0.40)
	CentipedeFx.shockwave(host, at + Vector3(0.0, 0.08, 0.0), radius, COLOR_WARNING, 0.32, 0.30)
	CentipedeFx.burst(host, at + Vector3(0.0, 0.2, 0.0), CentipedeFx.DROP, COLOR_SAP, 12, 8.5, 0.7, 0.28, 17.0, Vector3.UP, 35.0)
	CentipedeFx.burst(host, at + Vector3(0.0, 0.2, 0.0), CentipedeFx.SHARD, COLOR_STONE, 7, 7.0, 0.6, 0.28, 18.0, Vector3.UP, 40.0)
	CentipedeFx.dust_ring(host, at + Vector3(0.0, 0.15, 0.0), radius * 0.6, COLOR_DUST, 10, 3.5, 0.7, 0.5)
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		if player == null:
			continue
		var offset := player.global_position - at
		if Vector2(offset.x, offset.z).length() > radius:
			continue
		var hurtbox := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
		if hurtbox != null:
			offset.y = 0.0
			hurtbox.receive_hit(HitData.create(damage, HitData.HitStrength.MID, 6.0, offset.normalized(), source))
