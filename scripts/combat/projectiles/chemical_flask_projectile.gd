class_name ChemicalFlaskProjectile
extends Node3D
## Spinning glass chemical bottle lobbed in a 3-flask salvo by 09 — The Vial-Hauler.
## Follows a parabolic arc to its telegraphed target point, shatters on impact for splash damage,
## and spawns a bubbling #AEE81E CorrosiveMistHazard.

signal shattered(impact_pos: Vector3, mist: CorrosiveMistHazard)

const COLOR_GLASS := Color(0.9, 0.95, 0.96, 0.78)
const COLOR_FLUID := Color(0.682353, 0.909804, 0.117647, 1.0) # #AEE81E
const COLOR_CAP := Color(0.184314, 0.560784, 0.470588, 1.0) # #2F8F78
const SFX_FLASK_SHATTER := preload("res://assets/audio/enemies_f2/vial_hauler/vialhauler_flask_shatter.wav")

var _start_pos: Vector3 = Vector3.ZERO
var _target_pos: Vector3 = Vector3.ZERO
var _flight_time: float = 0.65
var _arc_height: float = 3.6
var _impact_damage: float = 10.0
var _mist_tick_damage: float = 6.0
var _mist_radius: float = 1.9
var _mist_duration: float = 4.5
var _source_entity: Node = null

var _elapsed: float = 0.0
var _active: bool = false


static func launch_flask(
	parent: Node,
	start_pos: Vector3,
	target_pos: Vector3,
	flight_time: float,
	arc_height: float,
	impact_damage: float,
	mist_tick_damage: float,
	mist_radius: float,
	mist_duration: float,
	source_entity: Node
) -> ChemicalFlaskProjectile:
	var flask := ChemicalFlaskProjectile.new()
	flask.name = "ChemicalFlaskProjectile"
	flask._start_pos = start_pos
	flask._target_pos = Vector3(target_pos.x, 0.05, target_pos.z)
	flask._flight_time = maxf(flight_time, 0.15)
	flask._arc_height = maxf(arc_height, 0.8)
	flask._impact_damage = impact_damage
	flask._mist_tick_damage = mist_tick_damage
	flask._mist_radius = mist_radius
	flask._mist_duration = mist_duration
	flask._source_entity = source_entity
	flask.position = start_pos
	parent.add_child(flask)
	flask.global_position = start_pos
	flask._active = true
	return flask


func _ready() -> void:
	_build_flask_visual()


func _build_flask_visual() -> void:
	var fluid_mat := StandardMaterial3D.new()
	fluid_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fluid_mat.albedo_color = COLOR_FLUID
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.11
	cyl.bottom_radius = 0.16
	cyl.height = 0.36
	cyl.radial_segments = 10
	cyl.material = fluid_mat
	body.mesh = cyl
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)

	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = COLOR_CAP
	var cap := MeshInstance3D.new()
	var cap_cyl := CylinderMesh.new()
	cap_cyl.top_radius = 0.08
	cap_cyl.bottom_radius = 0.08
	cap_cyl.height = 0.12
	cap_cyl.radial_segments = 8
	cap_cyl.material = cap_mat
	cap.mesh = cap_cyl
	cap.position = Vector3(0.0, 0.22, 0.0)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cap)


func _physics_process(delta: float) -> void:
	if not _active:
		return

	_elapsed += delta
	var t := clampf(_elapsed / _flight_time, 0.0, 1.0)
	var pos := _start_pos.lerp(_target_pos, t)
	pos.y += 4.0 * _arc_height * t * (1.0 - t)
	global_position = pos
	rotation_degrees += Vector3(480.0 * delta, 240.0 * delta, 0.0)

	if t >= 1.0:
		_shatter()


func _shatter() -> void:
	if not _active:
		return
	_active = false
	var parent_node := get_parent()

	# Direct splash damage to player inside impact radius
	if get_tree() != null:
		for node in get_tree().get_nodes_in_group(&"player"):
			if not (node is Node3D):
				continue
			var p := node as Node3D
			var diff := p.global_position - _target_pos
			if Vector2(diff.x, diff.z).length() <= _mist_radius:
				var hurtbox := p.get_node_or_null("Hurtbox3D") as Hurtbox3D
				if hurtbox != null and not hurtbox.invulnerable:
					var dir := Vector3(diff.x, 0.0, diff.z)
					dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.BACK
					var hd := HitData.create(_impact_damage, HitData.HitStrength.LIGHT, 4.0, dir, _source_entity)
					hurtbox.receive_hit(hd)

	var mist: CorrosiveMistHazard = null
	if parent_node != null:
		mist = CorrosiveMistHazard.spawn_at(
			parent_node,
			_target_pos,
			_mist_radius,
			_mist_duration,
			_mist_tick_damage,
			_source_entity,
			false,
			null
		)
		_spawn_glass_burst(parent_node)
		_play_shatter_sfx(parent_node)

	shattered.emit(_target_pos, mist)
	queue_free()


func _spawn_glass_burst(host: Node) -> void:
	var root := Node3D.new()
	root.name = "FlaskGlassBurstVFX"
	host.add_child(root)
	root.global_position = _target_pos + Vector3(0.0, 0.2, 0.0)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = COLOR_GLASS

	var tw := host.create_tween().set_parallel(true)
	for i in range(5):
		var shard := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.12, 0.04, 0.16)
		box.material = mat
		shard.mesh = box
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(shard)
		var angle := (TAU / 5.0) * float(i)
		var dest := Vector3(cos(angle) * 1.3, 0.55 + float(i % 2) * 0.25, sin(angle) * 1.3)
		tw.tween_property(shard, "position", dest, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.26)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(root):
			root.queue_free()
	)


func _play_shatter_sfx(host: Node) -> void:
	if SFX_FLASK_SHATTER == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = SFX_FLASK_SHATTER
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.max_distance = 32.0
	p.unit_size = 7.5
	p.volume_db = -1.5
	p.pitch_scale = randf_range(0.92, 1.08)
	p.bus = &"Impacts" if AudioServer.get_bus_index(&"Impacts") >= 0 else &"Master"
	host.add_child(p)
	p.global_position = _target_pos
	p.finished.connect(p.queue_free)
	p.play()
