class_name ThrownCane
extends Node3D
## The left half of the Split Cane, out of the hand: it sticks in the first robot in its way, or in the ground, and
## waits there for the Stalker to leap to it. Left alone it flies back after a while, or as soon as its robot is gone.

enum Flight { OUT, STUCK, BACK }

const SPEED := 30.0
const WIDTH := 0.35
const HEIGHT := 1.0
const SPIN := 24.0
const STAYS := 5.0
## Near the end the ring blinks.
const BLINKS := 1.4
const THREAD := 0.035

var flight: Flight = Flight.OUT
var host: EnemyBase = null
## What the throw was worth, so the blow that tears the cane out is worth as much.
var charge: float = 0.0
var is_perfect: bool = false
## Thrown at a planted pole, which it used up: this one plants none.
var from_pole: bool = false

var _stalker: PlayerStalker = null
var _hit: HitData = null
var _direction: Vector3 = Vector3.FORWARD
var _way: float = 0.0
var _wall: bool = false
var _left: float = STAYS
var _thread: MeshInstance3D = null
var _offset: Vector3 = Vector3.ZERO
var _cane: MeshInstance3D = null
var _ring: MeshInstance3D = null


static func launch(stalker: PlayerStalker, hit: HitData, direction: Vector3, reach: float) -> ThrownCane:
	var thrown := ThrownCane.new()
	thrown._stalker = stalker
	thrown._hit = hit
	thrown._direction = direction
	thrown._cane = MeshInstance3D.new()
	thrown._cane.mesh = RootWeapon.mesh_of(&"Cane_Left")
	thrown._cane.scale = Vector3.ONE * 1.15
	thrown.add_child(thrown._cane)
	PlayerPowers.of(stalker).room_node().add_child(thrown)
	thrown.global_position = stalker.global_position + Vector3.UP * HEIGHT
	thrown._way = stalker.free_way(direction, reach)
	thrown._wall = thrown._way < reach - 0.05
	return thrown


func is_stuck() -> bool:
	return flight == Flight.STUCK


func come_back() -> void:
	if flight == Flight.BACK:
		return
	flight = Flight.BACK
	host = null
	_left = 1.5
	if _ring != null:
		_ring.queue_free()
		_thread.queue_free()
		_ring = null
	StalkerFx.leaves(get_parent(), global_position, 6, 3.0)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_stalker) or not _stalker.is_inside_tree() or _stalker.health.is_dead:
		queue_free()
		return
	match flight:
		Flight.OUT: _fly(delta)
		Flight.STUCK: _wait(delta)
		Flight.BACK: _return(delta)


func _fly(delta: float) -> void:
	var step := minf(SPEED * delta, _way)
	var enemy := _stalker.first_in_way(global_position, _direction, step, WIDTH)
	if enemy != null:
		_strike(enemy)
		return
	global_position += _direction * step
	_way -= step
	# Point first, turning around itself.
	_cane.global_basis = Basis(Vector3.UP.cross(_direction).normalized(), PI * 0.5).rotated(_direction, _left * SPIN) * Basis.from_scale(Vector3.ONE * 1.15)
	_left -= delta
	if _way <= 0.0:
		_land()


func _strike(enemy: EnemyBase) -> void:
	var delivered := _hit.duplicate_for_delivery(_direction, _stalker, enemy.hurtbox.global_position)
	if CombatDelivery.is_stopped_by_barrier(get_tree(), _stalker, enemy.hurtbox, delivered):
		_land()
		return
	var landed := enemy.hurtbox.receive_hit(delivered)
	_stick(enemy.global_position - _direction * PlayerStalker._half_width(enemy.hurtbox) * 0.7 + Vector3.UP * HEIGHT * 0.9)
	if not enemy.health.is_dead:
		host = enemy
		_offset = enemy.global_basis.orthonormalized().inverse() * (global_position - enemy.global_position)
	if landed:
		_stalker._on_attack_hit_landed(enemy.hurtbox, delivered)


func _land() -> void:
	var ground: Variant = _stalker.ground_at(global_position - _direction * (0.3 if _wall else 0.0))
	if ground == null: # over a hole
		come_back()
		return
	_stick(ground + Vector3.UP * 0.55)
	SharedFx.dust_ring(get_parent(), ground + Vector3.UP * 0.1, 0.3, StalkerFx.DUST, 7, 2.0, 0.5)


func _stick(at: Vector3) -> void:
	flight = Flight.STUCK
	_left = STAYS
	global_position = at
	# The grip looks back at the thrower, so there is something to grab.
	var along := (_direction * 0.75 + Vector3.DOWN * 0.65).normalized()
	_cane.global_basis = Basis(Quaternion(Vector3.UP, along)) * Basis.from_scale(Vector3.ONE * 1.15)
	_cane.position = -along * 0.62
	var torus := TorusMesh.new()
	torus.inner_radius = 0.66
	torus.outer_radius = 0.78
	_ring = _glowing(torus, 1.0)
	# A thread of sap shows that it can be reached.
	_thread = _glowing(BoxMesh.new(), 0.55)
	_thread.visible = false
	_stalker.emit_vfx_event(&"cane_stuck", {"position": at, "direction": _direction})


func _glowing(mesh: Mesh, alpha: float) -> MeshInstance3D:
	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = Color(StalkerFx.SAP, alpha)
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	drawn.material_override = look
	add_child(drawn)
	return drawn


func _wait(delta: float) -> void:
	_left -= delta
	if host != null:
		if not is_instance_valid(host) or host.health.is_dead:
			come_back()
			return
		global_position = host.global_position + host.global_basis.orthonormalized() * _offset
	if _left <= 0.0:
		come_back()
		return
	_ring.global_position = Vector3(global_position.x, _stalker.global_position.y + 0.06, global_position.z)
	_ring.scale = Vector3.ONE * (1.0 + 0.16 * sin(_left * 9.0))
	_ring.visible = _left > BLINKS or fmod(_left, 0.24) > 0.1
	var from := _stalker.global_position + Vector3.UP * HEIGHT
	var way := global_position - from
	_thread.visible = _ring.visible and way.length() > 0.3
	if _thread.visible:
		_thread.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(THREAD, way.length(), THREAD)), (from + global_position) * 0.5)


func _return(delta: float) -> void:
	_left -= delta
	var home := _stalker.global_position + Vector3.UP * HEIGHT - global_position
	if _left <= 0.0 or home.length() <= SPEED * delta + 0.5:
		_stalker.emit_vfx_event(&"cane_caught", {})
		queue_free()
		return
	global_position += home.normalized() * SPEED * delta
	_cane.position = Vector3.ZERO
	_cane.rotate_y(SPIN * delta)


func _exit_tree() -> void:
	if is_instance_valid(_stalker):
		_stalker.cane_is_back(self)
