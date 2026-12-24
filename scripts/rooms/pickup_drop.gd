class_name PickupDrop
extends Node3D
## Bits of scrap or seeds that jump out of something broken and fly to the nearest player. Only for show: the money is already counted.

enum Look { SCRAP, SEED }

const COLORS := {Look.SCRAP: Color("#E8A848"), Look.SEED: Color("#4DFFBE")}
const HOP_TIME := 0.45
const FLY_TIME := 0.4
const SOUNDS := {
	Look.SCRAP: preload("res://assets/audio/shared/shared_pickup_scrap.wav"),
	Look.SEED: preload("res://assets/audio/shared/shared_pickup_seed.wav"),
}

static var _meshes: Dictionary = {}

var _bits: Array[MeshInstance3D] = []
var _speeds: Array[Vector3] = []
var _from: Array[Vector3] = []
var _age: float = 0.0
var _amount: int = 0
var _look: Look = Look.SCRAP


static func spawn(host: Node, at: Vector3, amount: int, look: Look = Look.SCRAP) -> void:
	if amount <= 0 or not host.is_inside_tree():
		return
	var drop := PickupDrop.new()
	drop._amount = amount
	drop._look = look
	host.add_child(drop)
	drop.global_position = at + Vector3.UP * 0.6


func _ready() -> void:
	var count := clampi(_amount, 1, 5) if _look == Look.SEED else clampi(_amount / 2, 2, 5)
	for i in count:
		var bit := MeshInstance3D.new()
		bit.mesh = _get_mesh(_look)
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bit.rotation = Vector3(randf(), randf(), randf()) * TAU
		add_child(bit)
		_bits.append(bit)
		var side := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(1.5, 3.0)
		_speeds.append(side + Vector3.UP * randf_range(3.5, 5.0))


static func _get_mesh(look: Look) -> Mesh:
	if not _meshes.has(look):
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = COLORS[look]
		if look == Look.SCRAP:
			var box := BoxMesh.new()
			box.size = Vector3(0.2, 0.07, 0.15)
			box.material = paint
			_meshes[look] = box
		else:
			var seed_mesh := SphereMesh.new()
			seed_mesh.radius = 0.085
			seed_mesh.height = 0.28
			seed_mesh.radial_segments = 8
			seed_mesh.rings = 4
			seed_mesh.material = paint
			_meshes[look] = seed_mesh
	return _meshes[look]


func _process(delta: float) -> void:
	_age += delta
	if _age < HOP_TIME:
		for i in _bits.size():
			_speeds[i].y -= 16.0 * delta
			_bits[i].position += _speeds[i] * delta
			_bits[i].rotate_y(9.0 * delta)
		return
	if _from.is_empty():
		for bit in _bits:
			_from.append(bit.global_position)
	var player := _nearest_player()
	var share := clampf((_age - HOP_TIME) / FLY_TIME, 0.0, 1.0)
	if player != null:
		for i in _bits.size():
			_bits[i].global_position = _from[i].lerp(player.global_position + Vector3.UP * 0.9, share * share)
	if share >= 1.0:
		_arrive(player)


func _arrive(player: PlayerTank) -> void:
	set_process(false)
	for bit in _bits:
		bit.visible = false
	if player != null:
		FloatingDamageNumber3D.spawn_text(player.get_parent(), player.global_position + Vector3.UP * 1.9, "+%d" % _amount, COLORS[_look], 0.7)
	var sound := AudioStreamPlayer3D.new()
	sound.stream = SOUNDS[_look]
	sound.volume_db = -9.0
	sound.pitch_scale = randf_range(0.95, 1.1)
	add_child(sound)
	sound.finished.connect(queue_free)
	sound.play()


func _nearest_player() -> PlayerTank:
	var best: PlayerTank = null
	for player in CoopPlayerSpawner.get_all_players(self):
		if not player.health.is_dead and (best == null or player.global_position.distance_squared_to(global_position) < best.global_position.distance_squared_to(global_position)):
			best = player
	return best
