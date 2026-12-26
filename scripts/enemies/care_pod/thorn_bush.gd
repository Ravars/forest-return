class_name ThornBush
extends StaticBody3D
## Grown by the Care-Pod's rooting seeds (see ThornSprout) and by any seed that lands on Compactor scrap. Stops shots from both sides, breaks in one hit,
## and is trampled by anything dashing, rolling or charging. Withers by itself.

const GROUP := &"thorn_bush"
const MAX_BUSHES := 6
## Closer than this to another bush there is no room for a new one.
const SPACING := 1.4
const LIFETIME := 12.0
const RADIUS := 0.55
const TRAMPLE_DISTANCE := 1.5
const CLEAR_DISTANCE := 1.2
const COLOR_LEAF := Color("#3F6424")
const COLOR_STEM := Color("#2E3B1C")

static var _thorn: CylinderMesh
static var _leaf: SphereMesh

var _age: float = 0.0
var _gone: bool = false


## Null when it would grow into the player or another bush. With too many around, the oldest withers.
static func grow(host: Node, at: Vector3) -> ThornBush:
	var tree := host.get_tree()
	var oldest: ThornBush = null
	var count := 0
	for node in tree.get_nodes_in_group(GROUP):
		var other := node as ThornBush
		if other._gone:
			continue
		if other.global_position.distance_to(at) < SPACING:
			return null
		count += 1
		if oldest == null or other._age > oldest._age:
			oldest = other
	for node in tree.get_nodes_in_group(&"player"):
		if (node as Node3D).global_position.distance_to(at) < CLEAR_DISTANCE:
			return null
	if count >= MAX_BUSHES:
		oldest.wither()
	var bush := ThornBush.new()
	bush.position = (host as Node3D).to_local(at) if host is Node3D else at
	host.add_child(bush)
	return bush


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(&"cover")
	collision_layer = 1
	collision_mask = 0
	var cylinder := CylinderShape3D.new()
	cylinder.radius = RADIUS
	cylinder.height = 1.3
	_add_shape(self, cylinder)
	var hurtbox := Hurtbox3D.new()
	hurtbox.owner_entity = self
	hurtbox.collision_layer = 64
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	var reach := CylinderShape3D.new()
	reach.radius = RADIUS + 0.15
	reach.height = 1.3
	_add_shape(hurtbox, reach)
	add_child(hurtbox)
	hurtbox.hit_received.connect(func(_hit: HitData) -> void: shatter())
	_build_model()
	CentipedeFx.burst(get_parent(), global_position + Vector3.UP * 0.3, CentipedeFx.PETAL, COLOR_LEAF, 8, 2.6, 0.7, 0.2, 3.0)


const TRAMPLE_STATES: Array[StringName] = [&"Dash_RootStep", &"Heavy_ReleaseSlam", &"Charge_Run", &"Roll_AttackLoop", &"Spin_Attack"]


func _physics_process(delta: float) -> void:
	_age += delta
	if _gone:
		return
	if _age >= LIFETIME:
		wither()
		return
	for group: StringName in [&"player", &"enemies"]:
		for node in get_tree().get_nodes_in_group(group):
			var machine: Node = node.get(&"state_machine")
			if machine == null or (node as Node3D).global_position.distance_to(global_position) > TRAMPLE_DISTANCE:
				continue
			if machine.call(&"get_current_state_name") in TRAMPLE_STATES:
				shatter()
				return


func wither() -> void:
	if _gone:
		return
	_gone = true
	var tw := create_tween()
	tw.tween_property(self, ^"scale", Vector3.ONE * 0.05, 0.4)
	tw.tween_callback(queue_free)


func shatter() -> void:
	if _gone:
		return
	_gone = true
	CentipedeFx.burst(get_parent(), global_position + Vector3.UP * 0.5, CentipedeFx.PETAL, COLOR_LEAF, 12, 4.0, 0.8, 0.22, 5.0)
	CentipedeFx.burst(get_parent(), global_position + Vector3.UP * 0.5, CentipedeFx.SHARD, COLOR_STEM, 8, 5.0, 0.5, 0.17, 13.0)
	queue_free()


func _add_shape(to: Node, shape: Shape3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position.y = 0.65
	to.add_child(node)


func _build_model() -> void:
	if _thorn == null:
		_thorn = CylinderMesh.new()
		_thorn.top_radius = 0.0
		_thorn.bottom_radius = 0.09
		_thorn.height = 0.95
		_thorn.radial_segments = 6
		_thorn.rings = 1
		_thorn.material = _flat_material(COLOR_STEM)
		_leaf = SphereMesh.new()
		_leaf.radius = 0.3
		_leaf.height = 0.42
		_leaf.radial_segments = 8
		_leaf.rings = 4
		_leaf.material = _flat_material(COLOR_LEAF)
	var model := Node3D.new()
	add_child(model)
	for i in range(9):
		var angle := TAU * float(i) / 9.0
		var lean := 0.75 if i % 2 == 0 else 0.35
		var thorn := MeshInstance3D.new()
		thorn.mesh = _thorn
		var dir := Vector3(cos(angle) * lean, 1.0, sin(angle) * lean).normalized()
		thorn.basis = Basis(Quaternion(Vector3.UP, dir))
		thorn.position = Vector3(cos(angle), 0.0, sin(angle)) * 0.16 + dir * 0.45
		model.add_child(thorn)
	for i in range(5):
		var angle := TAU * float(i) / 4.0
		var leaf := MeshInstance3D.new()
		leaf.mesh = _leaf
		leaf.position = Vector3(0.0, 0.62, 0.0) if i == 4 else Vector3(cos(angle) * 0.28, 0.26, sin(angle) * 0.28)
		model.add_child(leaf)
	model.scale = Vector3.ONE * 0.05
	model.create_tween().tween_property(model, ^"scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _flat_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	return mat
