class_name CompactorScrapPile
extends Node3D
## What a destroyed Compactor leaves behind: a meal for the rest of its pack. Rusts away by itself.

const GROUP := &"compactor_scrap"
const LIFETIME := 9.0
const COLORS: Array[Color] = [Color("#5C544E"), Color("#B88635"), Color("#3A332E")]

static var _cube_meshes: Array[BoxMesh] = []

var eater: Node = null
var _age: float = 0.0


static func drop(host: Node, at: Vector3) -> CompactorScrapPile:
	var pile := CompactorScrapPile.new()
	host.add_child(pile)
	pile.global_position = at
	return pile


func _ready() -> void:
	add_to_group(GROUP)
	build_cubes(self)
	scale = Vector3.ONE * 0.05
	create_tween().tween_property(self, ^"scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The heap itself; also what a Scrap-Magpie carries.
static func build_cubes(host: Node3D) -> void:
	if _cube_meshes.is_empty():
		for color in COLORS:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = color
			mat.metallic = 0.4
			mat.roughness = 0.7
			var box := BoxMesh.new()
			box.size = Vector3.ONE * 0.24
			box.material = mat
			_cube_meshes.append(box)
	for i in range(7):
		var cube := MeshInstance3D.new()
		cube.mesh = _cube_meshes[i % _cube_meshes.size()]
		var angle := TAU * float(i) / 6.0
		var ring := 0.0 if i == 6 else 0.30
		cube.position = Vector3(cos(angle) * ring, 0.28 if i == 6 else 0.11, sin(angle) * ring)
		cube.rotation = Vector3(i * 0.7, i * 1.3, i * 0.4)
		cube.scale = Vector3.ONE * (0.75 + 0.12 * float(i % 4))
		host.add_child(cube)


func _process(delta: float) -> void:
	_age += delta
	if is_claimed():
		return
	if _age > LIFETIME:
		queue_free()
	elif _age > LIFETIME - 1.0:
		scale = Vector3.ONE * maxf(LIFETIME - _age, 0.02)


func is_claimed() -> bool:
	return eater != null and is_instance_valid(eater)


## `amount` 0..1 of the meal already eaten.
func show_eaten(amount: float) -> void:
	scale = Vector3.ONE * lerpf(1.0, 0.25, clampf(amount, 0.0, 1.0))
