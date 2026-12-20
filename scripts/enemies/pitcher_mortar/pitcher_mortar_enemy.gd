class_name PitcherMortarEnemy
extends EnemyBase
## 10 — The Pitcher-Mortar (Floor 2 — Area Denial / Bio-Artillery).
## Anchored brass-clamped pitcher-plant turret that lobs high-arcing digestive acid bombs
## leaving crimson-rimmed Armor-Melt pools. Heavy strikes trigger Stagger_LidSnap.

signal bomb_launched(bomb: DigestiveAcidBomb)
signal lid_snapped_shut

const COLOR_ACID_GLOW := Color(0.831373, 1.0, 0.2, 1.0) # #D4FF33
const COLOR_CRIMSON_RIM := Color(0.721569, 0.137255, 0.203922, 1.0) # #B82334

@export var artillery_data: PitcherMortarArtilleryData
@export var is_elite: bool = false
@export var free_on_death: bool = false

@onready var ai: PitcherMortarAIController = $PitcherMortarAIController

var volley_counter: int = 0
var locked_target_points: Array[Vector3] = []

var _target_ring_nodes: Array[MeshInstance3D] = []


func _on_enemy_ready() -> void:
	if artillery_data == null:
		artillery_data = PitcherMortarArtilleryData.new()
	ai.setup(self)


func _exit_tree() -> void:
	clear_target_rings()


func clear_all_cooldowns() -> void:
	_attack_cooldown_remaining = 0.0
	_state_delay_remaining = 0.0


func should_use_triple_barrage() -> bool:
	if is_elite:
		return true
	var n := maxi(artillery_data.barrage_every_n_volleys, 1)
	return volley_counter > 0 and (volley_counter % n == 0)


func set_single_target_point(world_pos: Vector3) -> void:
	locked_target_points = [Vector3(world_pos.x, 0.05, world_pos.z)]
	_sync_target_rings()


func compute_barrage_target_points() -> Array[Vector3]:
	locked_target_points.clear()
	var center := global_position + movement.get_forward() * 8.0
	if sensor.has_valid_target():
		center = sensor.target.global_position
	var count := maxi(artillery_data.barrage_shot_count, 1)
	var spread := artillery_data.barrage_spread_radius
	for i in range(count):
		var angle := (TAU / float(count)) * float(i)
		var offset := Vector3.ZERO if i == 0 else Vector3(cos(angle) * spread, 0.0, sin(angle) * spread)
		var pt := center + offset
		locked_target_points.append(Vector3(pt.x, 0.05, pt.z))
	_sync_target_rings()
	return locked_target_points


func clear_target_rings() -> void:
	for r in _target_ring_nodes:
		if is_instance_valid(r):
			r.queue_free()
	_target_ring_nodes.clear()


func launch_acid_bomb_at(index: int) -> DigestiveAcidBomb:
	var host := get_parent()
	if host == null or index < 0 or index >= locked_target_points.size():
		return null
	var origin := global_position + Vector3(0.0, 1.85, 0.0)
	var bomb := DigestiveAcidBomb.launch_bomb(
		host,
		origin,
		locked_target_points[index],
		artillery_data.bomb_flight_time,
		artillery_data.bomb_arc_height,
		artillery_data.bomb_impact_damage,
		artillery_data.pool_tick_damage,
		artillery_data.pool_radius,
		artillery_data.pool_duration,
		artillery_data.armor_melt_multiplier,
		self
	)
	bomb_launched.emit(bomb)
	return bomb


func _sync_target_rings() -> void:
	clear_target_rings()
	var host := get_parent()
	if host == null:
		return
	for pt in locked_target_points:
		var ring := MeshInstance3D.new()
		ring.name = "PitcherTargetRing"
		var torus := TorusMesh.new()
		torus.inner_radius = maxf(artillery_data.pool_radius - 0.16, 0.3)
		torus.outer_radius = artillery_data.pool_radius
		torus.rings = 24
		torus.ring_segments = 8
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(COLOR_ACID_GLOW.r, COLOR_ACID_GLOW.g, COLOR_ACID_GLOW.b, 0.72)
		torus.material = mat
		ring.mesh = torus
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = pt
		host.add_child(ring)
		ring.global_position = pt
		_target_ring_nodes.append(ring)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)
