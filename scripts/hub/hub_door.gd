class_name HubDoor
extends StaticBody3D
## A gate of the rats' village. Shut until the story opens it; then its two leaves swing away from you for good.

const GATE := preload("res://assets/environment/hub/Hub_RatGate.glb")
## The model fills a doorway this wide.
const MODEL_WIDTH := 4.0
const OPEN_ANGLE := 1.68

@export var needs_fact: StringName = StoryState.RAT_DOOR_OPEN
@export var width: float = 4.0

var _leaves: Array[Node3D] = [] # left, right; each turns around its hinge
var _shape: CollisionShape3D = null
var _is_open: bool = false


func _ready() -> void:
	add_to_group(&"hub_doors")
	collision_mask = 0
	var model := GATE.instantiate() as Node3D
	add_child(model)
	for side: String in ["L", "R"]:
		var hinge := Node3D.new()
		hinge.position.x = width * (-0.5 if side == "L" else 0.5)
		hinge.scale = Vector3(width / MODEL_WIDTH, 1.0, 1.0)
		add_child(hinge)
		for part: Node3D in model.find_children("Leaf%s*" % side, "MeshInstance3D", true, false):
			part.reparent(hinge, false)
		_leaves.append(hinge)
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
	var angle := OPEN_ANGLE if open_now else 0.0
	if not lively:
		_turn(angle)
		return
	create_tween().tween_method(_turn, OPEN_ANGLE - angle, angle, 1.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	CentipedeFx.dust_ring(self, global_position + Vector3.UP * 0.15, 1.6, Color(0.35, 0.28, 0.22, 0.85), 14, 2.8, 0.8)


func _turn(angle: float) -> void:
	_leaves[0].rotation.y = -angle
	_leaves[1].rotation.y = angle
