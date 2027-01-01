class_name CrookLine
extends Node3D
## The Crook thrown out on a living vine: the staff at the end, and the vine that runs back to the hands.

const LINK := 0.30 # as modelled
const LINKS := 34
## From the grip of the staff to the inside of its hook.
const HOOK := 1.25
const SAG := 0.10

var _staff: MeshInstance3D = null
var _links: MultiMesh = null
var _weapon: RootWeapon = null


static func cast(stalker: PlayerStalker) -> CrookLine:
	var line := CrookLine.new()
	line._weapon = stalker.root_weapon
	line._staff = MeshInstance3D.new()
	line._staff.mesh = RootWeapon.mesh_of(&"Crook_Body")
	line.add_child(line._staff)
	line._links = MultiMesh.new()
	line._links.transform_format = MultiMesh.TRANSFORM_3D
	line._links.mesh = RootWeapon.mesh_of(&"Stump_Link")
	line._links.instance_count = LINKS
	line._links.visible_instance_count = 0
	var vine := MultiMeshInstance3D.new()
	vine.multimesh = line._links
	vine.custom_aabb = AABB(Vector3.ONE * -14.0, Vector3.ONE * 28.0)
	line.add_child(vine)
	PlayerPowers.of(stalker).room_node().add_child(line)
	line.global_position = stalker.global_position
	line._weapon.show_weapon(false)
	return line


func hand() -> Vector3:
	return (_weapon.pieces[0].get_parent() as Node3D).global_position


## The hook is at `to` from now on.
func draw(to: Vector3) -> void:
	var from := hand()
	var along := to - from
	var far := along.length()
	along = along / far if far > 0.05 else -_weapon.pieces[0].global_basis.z.normalized()
	var start := to - along * HOOK
	_staff.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, along)) * Basis.from_scale(Vector3.ONE * 1.1), start)
	var butt := start - along * 0.9
	var vine := maxf((butt - from).dot(along), 0.0)
	var count := clampi(ceili(vine / LINK), 0, LINKS)
	_links.visible_instance_count = count
	var inverse := (get_child(1) as Node3D).global_transform.affine_inverse()
	for i in count:
		var a := _point(from, butt, float(i) / count)
		var b := _point(from, butt, float(i + 1) / count)
		_links.set_instance_transform(i, inverse * Transform3D(WeaponVine._facing((b - a).normalized(), a.distance_to(b) / LINK), a))


func _point(from: Vector3, to: Vector3, t: float) -> Vector3:
	return from.lerp(to, t) + Vector3.DOWN * sin(PI * t) * SAG * from.distance_to(to) * 0.5


func _exit_tree() -> void:
	if is_instance_valid(_weapon):
		_weapon.show_weapon(true)
