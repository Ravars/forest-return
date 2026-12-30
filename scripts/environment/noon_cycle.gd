class_name NoonCycle
extends Node3D
## Floor 4's rule. While enemies are about, the lamp sun flares every so often: first a warning, when the
## shade is drawn on the sand, then a burn that hurts everyone who is not in a ShadeCover's shade.
## The sun changes sides each time, so the safe spots move. Put one in the middle of a room.

signal warned(toward: Vector3)
signal flared(toward: Vector3)
signal cooled

const GROUP := &"noon_cycle"

enum Phase { CALM, WARNING, FLARE }

const LIGHT_NOON := Color("#FFE2A0")
const HEAT_WARNING := Color(1.0, 0.72, 0.25, 0.16)
const HEAT_FLARE := Color(1.0, 0.50, 0.12, 0.42)
const COLOR_WATER := Color("#A8ECF0")
const COLOR_EMBER := Color("#FFC46A")
const SFX_WARNING := preload("res://assets/audio/shared/noon_warning.wav")
const SFX_FLARE := preload("res://assets/audio/shared/noon_flare.wav")

## Calm before the first Noon of a room.
@export var start_delay: float = 8.0
@export var calm_time: float = 14.5
@export var warning_time: float = 3.0
@export var flare_time: float = 2.5
@export var burn_interval: float = 0.5
@export var player_burn: float = 4.0
@export var enemy_burn: float = 3.0
@export var room_size: Vector2 = Vector2(24, 20)
## Middles (x, z) of the 4 m squares that have sand. Empty: the whole room_size.
@export var cells: PackedVector2Array = PackedVector2Array()
@export var light_path: NodePath
## Where the shade falls, one after the other: to the right and to the left of the diagonal camera, a little
## towards it, because cover would hide shade that falls away from the view.
@export var shade_directions: Array[Vector3] = [Vector3(1.0, 0.0, -0.45), Vector3(-0.45, 0.0, 1.0)]

var phase: Phase = Phase.CALM
## The sun is covered (a storm, rain): no Noon comes, and one that is under way ends.
var held: bool = false
var toward: Vector3 = Vector3.RIGHT

var _timer: float = 0.0
var _burn_timer: float = 0.0
var _turn: int = 0
var _light: DirectionalLight3D = null
var _calm_basis: Basis
var _calm_color: Color
var _calm_energy: float = 1.0
var _heat: StandardMaterial3D = null
var _embers: CPUParticles3D = null
var _tween: Tween = null
## Bodies a water barrel has soaked: they sit out the next flare. Instance id -> true.
var _soaked: Dictionary = {}


func _ready() -> void:
	add_to_group(GROUP)
	_timer = start_delay
	_light = get_node_or_null(light_path) as DirectionalLight3D
	if _light != null:
		_calm_basis = _light.global_basis
		_calm_color = _light.light_color
		_calm_energy = _light.light_energy
	_build_heat()


func _physics_process(delta: float) -> void:
	if held or not _has_living_enemies():
		if phase != Phase.CALM:
			_cool()
		return
	_timer -= delta
	if phase == Phase.FLARE and _timer > 0.0:
		_burn_timer -= delta
		if _burn_timer <= 0.0:
			_burn_timer += burn_interval
			_burn()
	if _timer > 0.0:
		return
	match phase:
		Phase.CALM:
			_warn()
		Phase.WARNING:
			_flare()
		Phase.FLARE:
			_cool()


## Where the shade falls now, or will fall at the next Noon while it is calm.
func coming_toward() -> Vector3:
	return toward if phase != Phase.CALM else shade_directions[_turn % shade_directions.size()].normalized()


func is_shaded(point: Vector3) -> bool:
	for node in get_tree().get_nodes_in_group(ShadeCover.GROUP):
		if (node as ShadeCover).shades(point, toward):
			return true
	return false


## Starts the warning now, for tests.
func call_noon() -> void:
	if phase == Phase.CALM:
		_warn()


func soak(body: Node3D) -> void:
	_soaked[body.get_instance_id()] = true
	FloatingDamageNumber3D.spawn_text(get_parent(), body.global_position + Vector3.UP * 2.2, "SOAKED", COLOR_WATER, 0.9)


func is_safe(body: Node3D) -> bool:
	return _soaked.has(body.get_instance_id()) or is_shaded(body.global_position)


func _warn() -> void:
	phase = Phase.WARNING
	_timer = warning_time
	toward = shade_directions[_turn % shade_directions.size()].normalized()
	_turn += 1
	for node in get_tree().get_nodes_in_group(ShadeCover.GROUP):
		(node as ShadeCover).show_shade(toward, 0.5)
	_shift(HEAT_WARNING, _calm_color.lerp(LIGHT_NOON, 0.6), _calm_energy * 1.1, 0.8)
	if _light != null:
		# The lamp stands where its real shadows match the strips.
		var down := Vector3(toward.x * ShadeCover.SHADE_PER_METRE, -1.0, toward.z * ShadeCover.SHADE_PER_METRE).normalized()
		_tween.parallel().tween_property(_light, ^"global_basis", Basis.looking_at(down, Vector3.UP), 0.8)
	_play(SFX_WARNING, -3.5, 1.0)
	for player in _players():
		FloatingDamageNumber3D.spawn_text(get_parent(), player.global_position + Vector3.UP * 2.6, "NOON", COLOR_EMBER, 1.3)
	warned.emit(toward)


func _flare() -> void:
	phase = Phase.FLARE
	_timer = flare_time
	_burn_timer = 0.0
	_embers.emitting = true
	_shift(HEAT_FLARE, LIGHT_NOON, _calm_energy * 1.7, 0.15)
	_play(SFX_FLARE, -3.0, 1.0)
	flared.emit(toward)


func _cool() -> void:
	if phase == Phase.FLARE:
		_soaked.clear()
	phase = Phase.CALM
	_timer = calm_time
	_embers.emitting = false
	for node in get_tree().get_nodes_in_group(ShadeCover.GROUP):
		(node as ShadeCover).hide_shade(0.4)
	_shift(Color(HEAT_WARNING, 0.0), _calm_color, _calm_energy, 0.6)
	if _light != null:
		_tween.parallel().tween_property(_light, ^"global_basis", _calm_basis, 0.6)
	cooled.emit()


func _burn() -> void:
	for player in _players():
		if not is_safe(player):
			player.hurtbox.receive_hit(HitData.create(player_burn, HitData.HitStrength.LIGHT, 0.0))
			_scorch(player)
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.health.is_dead or enemy.hurtbox.invulnerable or not enemy.hurtbox.monitorable:
			continue
		if not is_safe(enemy):
			# Straight to the health: heat neither staggers nor glances off armour.
			# No poise either, which also keeps every tick from playing a hit sound.
			enemy.health.apply_damage(HitData.create(enemy_burn, HitData.HitStrength.LIGHT, 0.0, Vector3.ZERO, null, 0.0))
			_scorch(enemy)


func _scorch(body: Node3D) -> void:
	SharedFx.burst(get_parent(), body.global_position + Vector3.UP * 0.9, SharedFx.GLOW, COLOR_EMBER, 4, 1.4, 0.5, 0.26, -2.0)


func _players() -> Array[PlayerBase]:
	var found: Array[PlayerBase] = []
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as PlayerBase
		if player != null and not player.health.is_dead:
			found.append(player)
	return found


func _has_living_enemies() -> bool:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if node is EnemyBase and not (node as EnemyBase).health.is_dead:
			return true
	return false


func _shift(heat: Color, light: Color, energy: float, time: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(_heat, ^"albedo_color", heat, time)
	if _light != null:
		_tween.tween_property(_light, ^"light_color", light, time)
		_tween.tween_property(_light, ^"light_energy", energy, time)


func _build_heat() -> void:
	_heat = StandardMaterial3D.new()
	_heat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_heat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_heat.albedo_color = Color(HEAT_WARNING, 0.0)
	_heat.render_priority = -2
	var sand := MeshInstance3D.new()
	sand.name = "HotSand"
	sand.mesh = sand_mesh()
	sand.material_override = _heat
	sand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sand.position.y = 0.03
	add_child(sand)
	_embers = SharedFx.make_particles(SharedFx.GLOW, COLOR_EMBER, 40, 1.4, 1.4, 0.14, -1.6)
	_embers.name = "Embers"
	_embers.explosiveness = 0.0
	_embers.one_shot = false
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_embers.emission_box_extents = Vector3(room_size.x * 0.5, 0.1, room_size.y * 0.5)
	add_child(_embers)
	_embers.emitting = false


## A flat mesh with the outline of the room's floor.
func sand_mesh() -> Mesh:
	var plane := PlaneMesh.new()
	if cells.is_empty():
		plane.size = room_size
		return plane
	plane.size = Vector2(4.0, 4.0)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in cells:
		tool.append_from(plane, 0, Transform3D(Basis.IDENTITY, Vector3(cell.x, 0.0, cell.y)))
	return tool.commit()


func _play(stream: AudioStream, volume_db: float, pitch: float) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.bus = &"SFX"
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
