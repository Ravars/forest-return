class_name HubDoor
extends StaticBody3D
## A door of the rats' village. Shut until the story opens it; then it sinks into the floor for good.

const WOOD := Color("#6C503B")
const IRON := Color("#4A3A2E")
const HEIGHT := 2.3

@export var needs_fact: StringName = StoryState.RAT_DOOR_OPEN
@export var width: float = 4.0

var _leaf: Node3D = null
var _shape: CollisionShape3D = null
var _is_open: bool = false


func _ready() -> void:
	add_to_group(&"hub_doors")
	collision_mask = 0
	_leaf = Node3D.new()
	add_child(_leaf)
	_box(Vector3(width, HEIGHT, 0.3), Vector3(0.0, HEIGHT * 0.5, 0.0), WOOD)
	for y: float in [0.5, HEIGHT - 0.4]:
		_box(Vector3(width, 0.2, 0.4), Vector3(0.0, y, 0.0), IRON)
	_shape = CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = Vector3(width, 6.0, 0.6)
	_shape.shape = block
	_shape.position.y = 3.0
	add_child(_shape)
	refresh(false)


func is_open() -> bool:
	return _is_open


func refresh(lively: bool) -> void:
	var open_now := StoryState.count(needs_fact) > 0
	if open_now == _is_open:
		return
	_is_open = open_now
	_shape.set_deferred(&"disabled", open_now)
	var depth := -HEIGHT - 0.2 if open_now else 0.0
	if lively:
		create_tween().tween_property(_leaf, ^"position:y", depth, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		CentipedeFx.dust_ring(self, global_position + Vector3.UP * 0.15, 1.6, Color(0.35, 0.28, 0.22, 0.85), 14, 2.8, 0.8)
	else:
		_leaf.position.y = depth


func _box(size: Vector3, at: Vector3, color: Color) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.position = at
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.85
	part.material_override = paint
	_leaf.add_child(part)
