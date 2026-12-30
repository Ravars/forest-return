class_name RoomTraps
extends RefCounted
## Spawns random traps at every Marker3D under InteriorSlots/TrapSlots when a combat room loads.
## Add new trap scenes to DEFAULT_TRAPS (or per-floor overrides in FLOOR_TRAPS) as more traps are built.

## Hazards that join this group and have shut_down() go safe when the room is cleared.
const GROUP := &"room_trap"
const COLOR_SAFE := Color("#58D8A4")

const DEFAULT_TRAPS: Array[String] = [
	"res://scenes/environment/floor2/pressure_vent.tscn",
	"res://scenes/environment/floor3/heat_vent.tscn",
	"res://scenes/environment/floor4/sand_geyser.tscn",
]

## Optional per-floor pools. Leave empty to fall back to DEFAULT_TRAPS.
const FLOOR_TRAPS: Dictionary = {
	"FL-01": [],
	"FL-02": [],
	"FL-03": [],
	"FL-04": [],
}


static func get_pool_for_floor(floor_code: String = "") -> Array[String]:
	if FLOOR_TRAPS.has(floor_code):
		var custom: Array = FLOOR_TRAPS[floor_code]
		if not custom.is_empty():
			var typed: Array[String] = []
			for p in custom:
				typed.append(String(p))
			return typed
	return DEFAULT_TRAPS


## The fight is over: every trap in `room` closes for good and shows it.
static func shut_down(room: Node) -> void:
	if room == null or not room.is_inside_tree():
		return
	for trap in room.get_tree().get_nodes_in_group(GROUP):
		if room.is_ancestor_of(trap):
			trap.call(&"shut_down")


## A calm ring on the floor around a trap that can no longer hurt.
static func mark_safe(trap: Node3D, radius: float) -> void:
	var ring := MeshInstance3D.new()
	ring.name = "SafeRing"
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - 0.09
	mesh.outer_radius = radius
	mesh.rings = 40
	mesh.ring_segments = 4
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(COLOR_SAFE, 0.0)
	mesh.material = glow
	ring.mesh = mesh
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale.y = 0.2
	ring.position.y = 0.05
	trap.add_child(ring)
	trap.create_tween().tween_property(glow, ^"albedo_color:a", 0.75, 0.5)


static func fill(room: Node3D, floor_code: String = "") -> Array[Node3D]:
	var spawned: Array[Node3D] = []
	if room == null:
		return spawned
	var slots := room.get_node_or_null(^"InteriorSlots/TrapSlots")
	if slots == null:
		return spawned

	var pool := get_pool_for_floor(floor_code)
	if pool.is_empty():
		return spawned

	var parent_node: Node = room.get_node_or_null(^"Hazards")
	if parent_node == null:
		parent_node = room

	for child in slots.get_children():
		var marker := child as Node3D
		if marker == null:
			continue
		var trap_path: String = pool[randi() % pool.size()]
		var packed := load(trap_path) as PackedScene
		if packed == null:
			continue
		var trap := packed.instantiate() as Node3D
		if trap == null:
			continue
		trap.name = "RandomTrap_%s" % marker.name
		parent_node.add_child(trap)
		if trap.is_inside_tree() and marker.is_inside_tree():
			trap.global_transform = marker.global_transform
		else:
			trap.transform = marker.transform
		spawned.append(trap)

	return spawned
