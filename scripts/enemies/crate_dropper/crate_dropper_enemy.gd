class_name CrateDropperEnemy
extends EnemyBase
## N6 — The Crate-Dropper (Floor 1 — Aerial Clutter Bomber).
## Flies over the player and drops a real room crate, which stays as cover, or an oil barrel.
## Jolted while loaded it loses the load on the spot, and that one only hurts enemies.
## The body stays on the floor under the drone; only the visuals fly.

signal load_dropped(load_node: CrateDropperLoad)
signal load_jolted_loose

const CRATE := preload("res://assets/environment/floor1/kit/F1P_ScrapCrate.glb")
const BARREL := preload("res://assets/environment/floor1/kit/F1P_OilBarrel.glb")
## Where the load hangs, in unscaled model space.
const LOAD_HANG := Vector3(0.0, 0.1, 0.0)

@export var drop_data: CrateDropperData
@export var free_on_death: bool = false

@onready var ai: CrateDropperAIController = $CrateDropperAIController

var vfx: CrateDropperVfx = null
var is_loaded: bool = false
var carries_barrel: bool = false
## Whether the last load hurt the player: decides how long the reload takes.
var last_drop_hit: bool = false
var _loads_taken: int = 0
var _jolt: float = 0.0
var _target_height: float = 0.0
var _hang: Node3D = null
var _crate_model: Node3D = null
var _barrel_model: Node3D = null


func _on_enemy_ready() -> void:
	if drop_data == null:
		drop_data = CrateDropperData.new()
	# Flying: walks over crates, enemies, players and pits.
	set_player_body_passthrough(true)
	set_ally_body_passthrough(true)
	for prop in get_tree().get_nodes_in_group(&"breakable"):
		if prop is PhysicsBody3D:
			add_collision_exception_with(prop)
	(model_root.find_child("CrateDropper_Payload", true, false) as Node3D).visible = false
	_hang = Node3D.new()
	_hang.position = LOAD_HANG
	model_root.get_child(0).add_child(_hang)
	_crate_model = _hang_prop(CRATE)
	_barrel_model = _hang_prop(BARREL)
	ai.setup(self)
	vfx = CrateDropperVfx.new()
	vfx.name = "CrateDropperVfx"
	add_child(vfx)
	vfx.setup(self)
	_target_height = drop_data.hover_height
	model_root.position.y = _target_height
	take_load()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	model_root.position.y = lerpf(model_root.position.y, _target_height, clampf(delta * 6.0, 0.0, 1.0))
	if _hang.visible:
		# The load swings behind the flight.
		var drift := global_transform.basis.inverse() * velocity
		_hang.rotation.x = lerpf(_hang.rotation.x, clampf(drift.z * 0.045, -0.35, 0.35), clampf(delta * 5.0, 0.0, 1.0))
		_hang.rotation.z = lerpf(_hang.rotation.z, clampf(-drift.x * 0.045, -0.35, 0.35), clampf(delta * 5.0, 0.0, 1.0))


func set_flight_height(height: float) -> void:
	_target_height = height


func take_load() -> void:
	_loads_taken += 1
	is_loaded = true
	carries_barrel = drop_data.barrel_every > 0 and _loads_taken % drop_data.barrel_every == 0
	_jolt = 0.0
	_hang.visible = true
	_crate_model.visible = not carries_barrel
	_barrel_model.visible = carries_barrel


## Radius of the floor warning for the load it carries.
func get_drop_radius() -> float:
	return CrateDropperLoad.BARREL_RADIUS if carries_barrel else drop_data.crate_radius


## Lets go of the load. `freed_by` is the player who shook it loose; then it spares players.
func release_load(landing: Vector3, freed_by: Node = null) -> CrateDropperLoad:
	if not is_loaded or get_parent() == null:
		return null
	is_loaded = false
	last_drop_hit = false
	_hang.visible = false
	var falling := CrateDropperLoad.drop(self, _hang.global_position, landing, freed_by)
	falling.landed.connect(func(hit_player: bool) -> void: last_drop_hit = hit_player)
	load_dropped.emit(falling)
	return falling


func is_vulnerable() -> bool:
	return state_machine.get_current_state_name() == &"Reload"


## Counts hits on a loaded drone. Returns true when this one shook the load off.
func add_jolt(hit_data: HitData) -> bool:
	if not is_loaded:
		return false
	_jolt += hit_data.damage
	if not hit_data.is_heavy() and _jolt < drop_data.jolt_damage:
		return false
	var by: Node = hit_data.source if is_instance_valid(hit_data.source) else null
	release_load(global_position, by if by != null else self)
	load_jolted_loose.emit()
	emit_vfx_event(&"jolted_loose", {})
	return true


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	ai.route_hit_reaction(hit_data)


func _hang_prop(scene: PackedScene) -> Node3D:
	var prop := scene.instantiate() as Node3D
	for chunk in prop.find_children("Chunk_*", "MeshInstance3D", true, false):
		(chunk as Node3D).visible = false
	# Room size, whatever the drone's own scale is.
	prop.scale = Vector3.ONE / model_root.get_child(0).scale.abs()
	prop.visible = false
	_hang.add_child(prop)
	return prop
