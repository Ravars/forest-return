class_name SludgeGlobProjectile
extends Node3D
## Arcing acid-sludge glob lobbed by The Mulch-Spitter. Splashes on landing and leaves an AcidMossPuddle.
## A player hit in flight sends it back: it then follows its thrower, hurts enemies only and leaves a gold puddle.

signal impacted(impact_position: Vector3, spawned_puddle: AcidMossPuddle)
signal sent_back(by: Node)

const SPLAT_SOUND := preload("res://assets/audio/enemies_f1/mulch_spitter/mulchspitter_puddle_splat.wav")
const COLOR_SLUDGE := Color("#B8E827")
const COLOR_WARN := Color("#FF9E2C")
const COLOR_GOLD := Color("#FFD24A")
## The glob flies over the player's head: its hurtbox hangs down far enough to be hit from the floor.
const HURTBOX_RADIUS := 0.75
const HURTBOX_HEIGHT := 3.0
const HURTBOX_DROP := 1.0

static var _gold_material: StandardMaterial3D

@onready var glob_mesh: MeshInstance3D = $GlobMesh
@onready var impact_hitbox: Hitbox3D = $ImpactHitbox3D

var serves_player: bool = false
var _start_position: Vector3 = Vector3.ZERO
var _target_position: Vector3 = Vector3.ZERO
var _flight_duration: float = 0.6
var _arc_height: float = 3.0
var _elapsed: float = 0.0
var _launched: bool = false
var _impacted: bool = false
var _cleanup_frames: int = 0

var _attack: MulchSpitterAttackData = null
var _is_small: bool = false
var _hit_data: HitData = null
var _owner_entity: Node = null
var _thrower: Node3D = null
var _hurtbox: Hurtbox3D = null
var _disc: MeshInstance3D = null
var _next_drop: float = 0.0


## `small` globs are the panic splashes of a spitter with a broken dome.
func launch(p_start: Vector3, p_target: Vector3, p_attack: MulchSpitterAttackData, p_owner: Node, small: bool = false) -> void:
	add_to_group(ProjectileReflector.REFLECTABLE_GROUP)
	_attack = p_attack
	_is_small = small
	_start_position = p_start
	_target_position = p_target
	_owner_entity = p_owner
	_thrower = p_owner as Node3D
	_flight_duration = maxf(p_attack.panic_flight_time if small else p_attack.projectile_flight_time, 0.1)
	_arc_height = p_attack.projectile_arc_height * (0.6 if small else 1.0)

	var dir := p_target - p_start
	dir.y = 0.0
	_hit_data = p_attack.build_hit_data(dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD, p_owner)
	if small:
		_hit_data.damage = p_attack.panic_damage
		glob_mesh.scale = Vector3.ONE * 0.7
		var shape_node := impact_hitbox.get_child(0) as CollisionShape3D
		var sphere := SphereShape3D.new()
		sphere.radius = p_attack.panic_puddle_radius * 0.8
		shape_node.shape = sphere

	global_position = _start_position
	impact_hitbox.owner_entity = _owner_entity
	impact_hitbox.deactivate()
	_elapsed = 0.0
	_launched = true
	_impacted = false
	_build_hurtbox()
	_show_disc(0.5, COLOR_WARN)


func get_puddle_radius() -> float:
	return _attack.panic_puddle_radius if _is_small else _attack.puddle_radius


## Returns false when it cannot be turned around any more. `push` is used only if the thrower is gone.
func send_back(by: Node, push: Vector3 = Vector3.ZERO) -> bool:
	if serves_player or _impacted or not _launched:
		return false
	serves_player = true
	_owner_entity = by
	_start_position = global_position
	_elapsed = 0.0
	_flight_duration = _attack.return_flight_time
	_arc_height = 0.8
	push.y = 0.0
	if _has_thrower():
		_target_position = _thrower.global_position
	else:
		_target_position = Vector3(global_position.x, _target_position.y, global_position.z) + push.normalized() * 5.0
	var strength := HitData.HitStrength.MID if _is_small else HitData.HitStrength.HEAVY
	_hit_data = HitData.create(_attack.return_damage * (0.5 if _is_small else 1.0), strength, 6.0, Vector3.ZERO, by, 30.0)
	impact_hitbox.owner_entity = by
	impact_hitbox.collision_layer = 8
	impact_hitbox.collision_mask = 64
	_hurtbox.set_active(false)
	if _gold_material == null:
		_gold_material = glob_mesh.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		_gold_material.albedo_color = COLOR_GOLD
		_gold_material.emission = COLOR_GOLD
	glob_mesh.material_override = _gold_material
	_show_disc(0.0, COLOR_GOLD)
	var star := CentipedeFx.burst(get_parent(), global_position, CentipedeFx.STAR, COLOR_GOLD, 1, 0.01, 0.18, 1.4, 0.0)
	star.scale_amount_min = 1.0
	CentipedeFx.burst(get_parent(), global_position, CentipedeFx.DROP, COLOR_GOLD, 9, 5.0, 0.4, 0.2, 9.0)
	sent_back.emit(by)
	return true


func _physics_process(delta: float) -> void:
	if not _launched:
		return
	if _impacted:
		_cleanup_frames -= 1
		if _cleanup_frames <= 0:
			impact_hitbox.deactivate()
			queue_free()
		return

	_elapsed += delta
	if serves_player and _has_thrower():
		_target_position = _thrower.global_position
		if is_instance_valid(_disc):
			_disc.global_position = _target_position + Vector3(0.0, 0.08, 0.0)
	var t := clampf(_elapsed / _flight_duration, 0.0, 1.0)
	var pos := _start_position.lerp(_target_position, t)
	# Smooth parabolic arc: 4 * t * (1 - t) peaks at 1.0 when t = 0.5.
	pos.y += 4.0 * _arc_height * t * (1.0 - t)
	global_position = pos
	_next_drop -= delta
	if _next_drop <= 0.0:
		_next_drop = 0.06
		CentipedeFx.burst(get_parent(), pos, CentipedeFx.DROP, COLOR_GOLD if serves_player else COLOR_SLUDGE, 1, 0.8, 0.35, 0.18, 7.0)

	if t >= 1.0:
		_detonate()


func _has_thrower() -> bool:
	if not is_instance_valid(_thrower):
		return false
	var enemy := _thrower as EnemyBase
	return enemy == null or not enemy.health.is_dead


func _detonate() -> void:
	_impacted = true
	_cleanup_frames = 2
	global_position = _target_position
	glob_mesh.visible = false
	_hurtbox.set_active(false)
	if is_instance_valid(_disc):
		_disc.queue_free()

	# Keep splash Hitbox3D active for 2 physics frames so Jolt detects overlapping Hurtbox3D reliably.
	impact_hitbox.owner_entity = _owner_entity if is_instance_valid(_owner_entity) else null
	impact_hitbox.activate(_hit_data)

	var duration := _attack.panic_puddle_duration if _is_small else _attack.puddle_duration
	var puddle := AcidMossPuddle.spawn(get_parent(), _target_position, _attack, get_puddle_radius(), duration, serves_player)
	var color := COLOR_GOLD if serves_player else COLOR_SLUDGE
	CentipedeFx.burst(get_parent(), _target_position + Vector3.UP * 0.15, CentipedeFx.DROP, color, 6 if _is_small else 12, 5.0, 0.5, 0.24, 11.0)
	CentipedeFx.shockwave(get_parent(), _target_position + Vector3.UP * 0.09, get_puddle_radius(), color, 0.26, 0.16)
	_play_splat()
	impacted.emit(_target_position, puddle)


func _build_hurtbox() -> void:
	_hurtbox = Hurtbox3D.new()
	_hurtbox.owner_entity = self
	_hurtbox.collision_layer = 64
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	var shape_node := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = HURTBOX_RADIUS
	cylinder.height = HURTBOX_HEIGHT
	shape_node.shape = cylinder
	shape_node.position.y = -HURTBOX_DROP
	_hurtbox.add_child(shape_node)
	add_child(_hurtbox)
	_hurtbox.hit_received.connect(func(hit: HitData) -> void:
		if is_instance_valid(hit.source) and hit.source.is_in_group(&"player"):
			send_back(hit.source, hit.knockback_direction)
	)


## The landing disc fills up exactly when the glob arrives.
func _show_disc(from: float, color: Color) -> void:
	if is_instance_valid(_disc):
		_disc.queue_free()
	_disc = CentipedeFx.ground_quad(get_parent(), _target_position + Vector3(0.0, 0.08, 0.0), get_puddle_radius(), CentipedeFx.TELEGRAPH_SHADER)
	(_disc.material_override as ShaderMaterial).set_shader_parameter(&"color", color)
	CentipedeFx.animate(_disc, &"progress", from, 1.0, _flight_duration, true)


func _play_splat() -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = SPLAT_SOUND
	player.pitch_scale = randf_range(1.2, 1.35) if _is_small else randf_range(0.95, 1.05)
	player.volume_db = -6.0 if _is_small else 0.0
	player.bus = &"Impacts"
	get_parent().add_child(player)
	player.global_position = _target_position
	player.finished.connect(player.queue_free)
	player.play()
