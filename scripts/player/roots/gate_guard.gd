class_name GateGuard
extends Node3D
## The planks of the Gate. Every blocked blow breaks some, a last-moment block none. Without planks the Gate falls apart
## and has to grow back whole, so it cannot be held up for ever. The planks left float over the player.

signal broken
signal regrown

const PLANKS := 4
## After this long without blocking, one plank grows back at a time.
const REST := 1.0
const PLANK_TIME := 1.8
const BROKEN_TIME := 5.0
const HEIGHT := 3.05
const COLOR_WHOLE := Color("#D9A35A")
const COLOR_LAST := Color("#FF2A5F")
const COLOR_GONE := Color("#1B211B")

var planks: int = PLANKS
var is_broken: bool = false

var _wait: float = 0.0
var _shown: float = 0.0
var _pips: Array[MeshInstance3D] = []


func _ready() -> void:
	var frame := QuadMesh.new()
	frame.size = Vector2(0.20, 0.40)
	var board := QuadMesh.new()
	board.size = Vector2(0.13, 0.33)
	for i in PLANKS:
		var at := Vector3((i - (PLANKS - 1) * 0.5) * 0.25, 0.0, 0.0)
		_add_quad(frame, at, COLOR_GONE, 0)
		_pips.append(_add_quad(board, at, COLOR_WHOLE, 1))
	top_level = true
	visible = false


func _add_quad(mesh: QuadMesh, at: Vector3, color: Color, order: int) -> MeshInstance3D:
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.no_depth_test = true
	look.render_priority = 10 + order
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = color
	var quad := MeshInstance3D.new()
	quad.mesh = mesh
	quad.material_override = look
	quad.position = at
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(quad)
	return quad


## Breaks `count` planks. True when the Gate fell apart.
func chip(count: int) -> bool:
	planks = maxi(planks - count, 0)
	_wait = REST + PLANK_TIME
	_show()
	if planks > 0:
		return false
	is_broken = true
	_wait = BROKEN_TIME
	broken.emit()
	return true


## While the Gate is up nothing grows back.
func hold() -> void:
	_wait = maxf(_wait, PLANK_TIME)
	_show()


func _show() -> void:
	_shown = 1.2
	for i in _pips.size():
		var color := COLOR_GONE if i >= planks else (COLOR_LAST if planks == 1 else COLOR_WHOLE)
		(_pips[i].material_override as StandardMaterial3D).albedo_color = color


func _process(delta: float) -> void:
	_shown -= delta
	if planks < PLANKS:
		_shown = maxf(_shown, 0.1)
		_wait -= delta
		if _wait <= 0.0:
			_wait = PLANK_TIME
			planks = PLANKS if is_broken else planks + 1
			if is_broken:
				is_broken = false
				regrown.emit()
			_show()
	visible = _shown > 0.0
	var camera := get_viewport().get_camera_3d()
	if visible and camera != null:
		global_transform = Transform3D(camera.global_basis.orthonormalized(), (get_parent() as Node3D).global_position + Vector3.UP * HEIGHT)
