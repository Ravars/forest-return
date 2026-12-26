class_name ChollaBurrEnemy
extends EnemyBase
## 19 — The Cholla-Burr (Floor 4 — Swarm).
## Keeps its distance and throws the three burrs it carries. They stick to the player and prick until a dash
## shakes them off, onto the nearest enemies. Out of burrs, it has to stand still and grow new ones.

signal burr_thrown(burr: ChollaBurrProjectile)

## Where the burr of the cup sits in the unposed model.
const CUP_REST := Vector3(0.0, 1.14, -0.40)

@export var burr_data: ChollaBurrData
@export var free_on_death: bool = false

var vfx: ChollaBurrVfx = null
var burrs: int = 3
var _load_nodes: Array[MeshInstance3D] = []

static var _last_throw_frame: int = -100000


func _on_enemy_ready() -> void:
	if burr_data == null:
		burr_data = ChollaBurrData.new()
	for i in 3:
		_load_nodes.append(model_root.find_child("Cholla_Load%d" % i, true, false) as MeshInstance3D)
	burrs = burr_data.burr_count
	show_burrs(burrs)
	vfx = ChollaBurrVfx.new()
	add_child(vfx)
	vfx.setup(self)


## Burr 0 is the one in the catapult's cup.
func show_burrs(count: int, cup_empty: bool = false) -> void:
	for i in 3:
		_load_nodes[i].visible = i < count and not (i == 0 and cup_empty)


func get_burr_mesh() -> Mesh:
	return _load_nodes[0].mesh


func should_throw() -> bool:
	if burrs <= 0 or not sensor.is_aggroed or not sensor.has_valid_target() or not is_attack_ready():
		return false
	return sensor.get_distance_to_target() <= burr_data.throw_range \
			and GroundStrike.gap_since(_last_throw_frame) >= burr_data.throw_stagger and _sees_target()


func note_throw_started() -> void:
	_last_throw_frame = Engine.get_physics_frames()


func throw_burr() -> void:
	burrs -= 1
	show_burrs(burrs + 1, true)
	var burr := ChollaBurrProjectile.throw_at_player(self, sensor.get_direction_to_target())
	emit_vfx_event(&"throw", {})
	burr_thrown.emit(burr)


func _sees_target() -> bool:
	var from := global_position + Vector3(0.0, 1.0, 0.0)
	var to := sensor.target.global_position + Vector3(0.0, 1.0, 0.0)
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force)
	# Growing is its opening: hits there do not cut it short.
	if state_machine.get_current_state_name() != &"Regrow":
		state_machine.transition_to(&"Hit_React", {}, true)
