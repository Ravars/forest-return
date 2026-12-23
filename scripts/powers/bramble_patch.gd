class_name BramblePatch
extends Node3D
## Gold thorns grown by the player's powers. Pricks enemies standing in it, blocks nobody.

const RADIUS := 1.5
const TICK := 0.6
const COLOR_THORN := Color("#C79A3A")
const COLOR_GLOW := Color("#FFD24A")
const MAX_PATCHES := 6

static var _mesh: CylinderMesh

var _powers: PlayerPowers
var _source_id: StringName
var _damage: float = 0.0
var _life: float = 0.0
var _radius: float = RADIUS
var _next_tick: float = 0.12


static func grow(host: Node, at: Vector3, powers: PlayerPowers, source_id: StringName, damage: float, life: float, radius: float = RADIUS) -> BramblePatch:
	var existing := host.get_tree().get_nodes_in_group(&"bramble_patch")
	if existing.size() >= MAX_PATCHES:
		existing[0].queue_free()
	var patch := BramblePatch.new()
	patch._powers = powers
	patch._source_id = source_id
	patch._damage = damage
	patch._life = life
	patch._radius = radius
	host.add_child(patch)
	patch.global_position = at
	patch._build()
	return patch


func _enter_tree() -> void:
	add_to_group(&"bramble_patch")


func _physics_process(delta: float) -> void:
	_life -= delta
	_next_tick -= delta
	if _life <= 0.0 or not is_instance_valid(_powers):
		queue_free()
		return
	if _next_tick > 0.0:
		return
	_next_tick = TICK
	for enemy in _powers.enemies_near(global_position, _radius):
		_powers.prick(enemy, _damage, _source_id)


func _build() -> void:
	if _mesh == null:
		_mesh = CylinderMesh.new()
		_mesh.top_radius = 0.0
		_mesh.bottom_radius = 0.08
		_mesh.height = 0.8
		_mesh.radial_segments = 5
		_mesh.rings = 1
		var mat := StandardMaterial3D.new()
		mat.albedo_color = COLOR_THORN
		mat.emission_enabled = true
		mat.emission = COLOR_THORN
		mat.emission_energy_multiplier = 0.35
		_mesh.material = mat
	var model := Node3D.new()
	add_child(model)
	for i in range(14):
		var angle := TAU * float(i) * 0.382
		var distance := _radius * sqrt(float(i) / 14.0) * 0.9
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var dir := (Vector3.UP + out * randf_range(0.2, 0.7)).normalized()
		var thorn := MeshInstance3D.new()
		thorn.mesh = _mesh
		thorn.basis = Basis(Quaternion(Vector3.UP, dir)).scaled(Vector3.ONE * randf_range(0.65, 1.1))
		thorn.position = out * distance + dir * 0.28
		thorn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(thorn)
	model.scale = Vector3(1.0, 0.05, 1.0)
	var tw := model.create_tween()
	tw.tween_property(model, ^"scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(_life - 0.45, 0.0))
	tw.tween_property(model, ^"scale", Vector3(1.0, 0.05, 1.0), 0.25)
	CentipedeFx.shockwave(get_parent(), global_position, _radius, COLOR_GLOW, 0.3)
