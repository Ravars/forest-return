class_name StalkerAuraController
extends TankAuraController
## Living light on the Stalker: the sap in their joints glows brighter with every tip hit, and one firefly of sap
## circles them for each lit joint.

const FLY_HEIGHT := 1.25
const FLY_RADIUS := 0.75

var _flies: Array[MeshInstance3D] = []
var _lit: int = 0


func _init() -> void:
	tip_offset = Vector3(0.0, 1.1, 0.0)
	charge_color = StalkerFx.SAP
	accent_color = StalkerFx.TEAL
	step_color = StalkerFx.TEAL


func setup(player: PlayerTank) -> void:
	super(player)
	for i in PlayerStalker.MAX_JOINTS:
		var fly := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * 0.42
		var mat := CentipedeFx.particle_material(CentipedeFx.GLOW, true).duplicate() as StandardMaterial3D
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.vertex_color_use_as_albedo = false
		mat.albedo_color = StalkerFx.SAP
		fly.mesh = quad
		fly.material_override = mat
		fly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fly.visible = false
		add_child(fly)
		_flies.append(fly)
	(player as PlayerStalker).joints_changed.connect(_on_joints_changed)


func _process(delta: float) -> void:
	super(delta)
	if _lit == 0 or _player == null:
		return
	var time := Time.get_ticks_msec() * 0.001
	var full := _lit == PlayerStalker.MAX_JOINTS
	_set_glow(&"sap", (1.0 + 1.3 * _lit + _charge * 2.5 + _flash * 0.6 + (0.8 * sin(time * 9.0) if full else 0.0)) * _life)
	for i in _lit:
		var a := time * (4.2 if full else 2.4) + TAU * i / _lit
		_flies[i].position = Vector3(cos(a) * FLY_RADIUS, FLY_HEIGHT + 0.12 * sin(time * 3.0 + i * 2.0), sin(a) * FLY_RADIUS)


func _on_joints_changed(count: int) -> void:
	_lit = count
	for i in _flies.size():
		_flies[i].visible = i < count
