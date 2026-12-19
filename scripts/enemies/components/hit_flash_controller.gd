class_name HitFlashController
extends Node
## Implements Forest Return's universal additive hit-flash feedback:
## 1-frame #FFFFFF solid flash followed by 1-frame #FF9E2C rim/amber flash.

@export var white_flash_color: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var rim_flash_color: Color = Color(1.0, 0.6196, 0.1725, 0.85) # #FF9E2C
@export var flash_step_duration: float = 0.035

var _meshes: Array[MeshInstance3D] = []
var _white_material: StandardMaterial3D
var _rim_material: StandardMaterial3D
var _timer: float = 0.0
var _phase: int = 0 # 0 = idle, 1 = white, 2 = amber


func _ready() -> void:
	_white_material = StandardMaterial3D.new()
	_white_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_white_material.albedo_color = white_flash_color

	_rim_material = StandardMaterial3D.new()
	_rim_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rim_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rim_material.albedo_color = rim_flash_color
	set_process(false)


func setup(model_root: Node) -> void:
	_meshes.clear()
	if model_root != null:
		_collect_meshes(model_root)


func trigger_flash() -> void:
	if _meshes.is_empty():
		return
	_phase = 1
	_timer = flash_step_duration
	_apply_overlay(_white_material)
	set_process(true)


func clear_flash() -> void:
	_phase = 0
	_timer = 0.0
	_apply_overlay(null)
	set_process(false)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return

	if _phase == 1:
		_phase = 2
		_timer = flash_step_duration
		_apply_overlay(_rim_material)
	else:
		clear_flash()


func _apply_overlay(mat: Material) -> void:
	for mesh in _meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = mat


func _collect_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		_meshes.append(node as MeshInstance3D)
	for child in node.get_children():
		_collect_meshes(child)
