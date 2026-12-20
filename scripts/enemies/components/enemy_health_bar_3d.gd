class_name EnemyHealthBar3D
extends Node3D
## Lightweight billboarded 3D overhead health bar for regular enemies.
## Uses unshaded quads (zero SubViewport cost, WebGL-safe) with dark ink border,
## lagging amber damage-ghost trail, and crimson HP fill.

@export var bar_width: float = 1.15
@export var bar_height: float = 0.14
@export var hide_when_full: bool = true
@export var ghost_lerp_speed: float = 5.5

var _fill_ratio: float = 1.0
var _ghost_ratio: float = 1.0
var _bg_mesh: MeshInstance3D = null
var _ghost_mesh: MeshInstance3D = null
var _fill_mesh: MeshInstance3D = null


func _ready() -> void:
	_build_visuals()
	if hide_when_full:
		visible = false


func bind_health(health_comp: HealthComponent) -> void:
	if health_comp == null:
		return
	if not health_comp.health_changed.is_connected(_on_health_changed):
		health_comp.health_changed.connect(_on_health_changed)
	if not health_comp.died.is_connected(_on_died):
		health_comp.died.connect(_on_died)
	_on_health_changed(health_comp.current_health, health_comp.max_health)


func _process(delta: float) -> void:
	if not visible:
		return
	# Billboard cleanly toward the active 3D camera.
	var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
	if cam != null:
		global_basis = cam.global_basis

	if _ghost_ratio > _fill_ratio:
		_ghost_ratio = move_toward(_ghost_ratio, _fill_ratio, ghost_lerp_speed * delta)
		_update_bar_mesh(_ghost_mesh, _ghost_ratio, 0.002)


func _on_health_changed(current_hp: float, max_hp: float) -> void:
	var ratio := clampf(current_hp / maxf(max_hp, 0.001), 0.0, 1.0)
	_fill_ratio = ratio
	if _ghost_ratio < _fill_ratio:
		_ghost_ratio = _fill_ratio

	if ratio <= 0.0:
		visible = false
		return

	if hide_when_full and is_equal_approx(ratio, 1.0):
		visible = false
	else:
		visible = true

	_update_bar_mesh(_fill_mesh, _fill_ratio, 0.004)
	_update_bar_mesh(_ghost_mesh, _ghost_ratio, 0.002)


func _on_died(_killing_hit: HitData) -> void:
	visible = false


func _update_bar_mesh(mesh_node: MeshInstance3D, ratio: float, z_offset: float) -> void:
	if mesh_node == null:
		return
	var clamped := clampf(ratio, 0.0, 1.0)
	mesh_node.visible = clamped > 0.001
	var inner_w := bar_width - 0.06
	mesh_node.scale.x = maxf(clamped, 0.001)
	# Left-align the bar fill inside the frame.
	mesh_node.position = Vector3(-inner_w * 0.5 * (1.0 - clamped), 0.0, z_offset)


func _build_visuals() -> void:
	var inner_w := bar_width - 0.06
	var inner_h := bar_height - 0.05

	_bg_mesh = _make_quad(bar_width, bar_height, Color.html("#141210"), 10)
	_bg_mesh.name = "InkFrame"
	add_child(_bg_mesh)

	_ghost_mesh = _make_quad(inner_w, inner_h, Color.html("#FF9E2C"), 11)
	_ghost_mesh.name = "DamageGhost"
	_ghost_mesh.position.z = 0.002
	add_child(_ghost_mesh)

	_fill_mesh = _make_quad(inner_w, inner_h, Color.html("#D91E41"), 12)
	_fill_mesh.name = "HealthFill"
	_fill_mesh.position.z = 0.004
	add_child(_fill_mesh)


func _make_quad(w: float, h: float, color: Color, render_prio: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(w, h)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = true
	mat.albedo_color = color
	mat.render_priority = render_prio
	quad.material = mat
	mi.mesh = quad
	return mi
