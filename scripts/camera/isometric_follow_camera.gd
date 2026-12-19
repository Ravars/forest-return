class_name IsometricFollowCamera
extends Camera3D
## Smooth isometric follow camera for Forest Return combat arenas.

@export var target_path: NodePath
@export var offset: Vector3 = Vector3(0.0, 12.5, 11.5)
@export_range(1.0, 20.0, 0.5) var follow_smoothness: float = 8.0

var _target: Node3D = null


func _ready() -> void:
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node3D
	if _target != null:
		global_position = _target.global_position + offset
		look_at(_target.global_position, Vector3.UP)


func _physics_process(delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		return
	var desired := _target.global_position + offset
	global_position = global_position.lerp(desired, clampf(follow_smoothness * delta, 0.0, 1.0))
	look_at(_target.global_position, Vector3.UP)
