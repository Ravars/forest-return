class_name OasisEngineVfx
extends DesertEnemyVfx
## Every effect of B4 — The Oasis Engine. Amber turning crimson is danger, gold is an opening, pale blue is water.

const COLOR_WATER := Color("#A8ECF0")
const COLOR_MUD := Color(0.34, 0.23, 0.15, 0.95)
const DRILL_RISE := 0.12

var weather: OasisWeather = null

var _boss: OasisEngineBoss = null
var _fan: SweepFan = null
var _mark: MeshInstance3D = null
var _drill: Node3D = null
var _jets: Array[Node3D] = []
var _meshes: Dictionary[StringName, MeshInstance3D] = {}


func setup(p_enemy: EnemyBase) -> void:
	_boss = p_enemy as OasisEngineBoss
	super.setup(p_enemy)
	for node in _boss.model_root.find_children("Oasis_*", "MeshInstance3D", true, false):
		_meshes[StringName(node.name)] = node as MeshInstance3D
	_show(&"Oasis_TankBroken", false)
	_show(&"Oasis_Bloom", false)
	if _meshes.has(&"Oasis_Water"):
		_meshes[&"Oasis_Water"].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	weather = OasisWeather.new()
	weather.name = "OasisWeather"
	add_child(weather)
	weather.global_position = Vector3(_boss.global_position.x, _boss.global_position.y, _boss.global_position.z)
	_fan = SweepFan.new()
	_fan.rays = 48
	add_child(_fan)
	_build_drill()
	if _boss.noon != null:
		# During Noon every dark patch must be safe, and its shadow is not.
		_boss.noon.warned.connect(func(_toward: Vector3) -> void: _cast_shadow(false))
		_boss.noon.cooled.connect(_cast_shadow.bind(true))


func _cast_shadow(on: bool) -> void:
	for mesh: StringName in _meshes:
		if mesh != &"Oasis_Water":
			_meshes[mesh].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _eye_look() -> Array:
	match _state:
		&"Leaf_Sweep", &"Leaf_Slam", &"Drill_Slam", &"Spout", &"Steam_Jets", &"Piston_Slam":
			return [COLOR_HOT, 2.6]
		&"Stagger", &"Leaf_Stuck", &"Overheat":
			return blinking(false)
		&"Death_Liberation":
			return [COLOR_WATER, 0.6]
	return [COLOR_WARN, 1.8]


func _puff(host: Node) -> float:
	match _state:
		&"Drill_Slam":
			if is_instance_valid(_mark):
				CentipedeFx.burst(host, _mark.global_position + Vector3.UP * 0.1, CentipedeFx.PUFF, COLOR_SAND, 3, 1.8, 0.5, 0.7, 0.4)
				trauma(0.05)
			return 0.12
		&"Overheat", &"Stagger":
			CentipedeFx.burst(host, _boss.global_position + Vector3(0.0, 3.6, 0.0), CentipedeFx.PUFF, Color(0.9, 0.92, 0.9, 0.6), 3, 1.6, 0.9, 0.9, -1.4)
			return 0.25
	return 0.3


# --- Warnings -----------------------------------------------------------------

func show_fan(forward: Vector3, from: float, to: float, reach: float, progress: float) -> void:
	_fan.show_fan(_boss, _boss.global_position + Vector3.UP * 0.9, forward, from, to, reach, progress, clampf((progress - 0.75) * 4.0, 0.0, 1.0), COLOR_WARN.lerp(COLOR_HOT, clampf(progress * 1.4, 0.0, 1.0)))


func set_fan_head(t: float) -> void:
	_fan.set_head(t)


func clear_fan() -> void:
	_fan.clear()


func warn_lane(forward: Vector3, length: float, width: float, time: float) -> void:
	clear_warnings()
	add_warning(CentipedeFx.lane(_boss.get_parent(), PackedVector3Array([ground() + forward * 2.0, ground() + forward * length]), width, time, COLOR_HOT))


func warn_disc(at: Vector3, radius: float, time: float) -> void:
	clear_warnings()
	add_warning(CentipedeFx.telegraph(_boss.get_parent(), Vector3(at.x, at.y + 0.09, at.z), radius, time, COLOR_HOT))


func warn_drill(at: Vector3, radius: float, time: float) -> void:
	warn_disc(at, radius, time)
	_mark = _warnings.back()


func move_drill_mark(at: Vector3) -> void:
	if is_instance_valid(_mark):
		_mark.global_position = Vector3(at.x, at.y + 0.09, at.z)


# --- Strikes ------------------------------------------------------------------

func trail_leaf(direction: Vector3) -> void:
	for along: float in [4.2, 7.6]:
		CentipedeFx.burst(_boss.get_parent(), _boss.global_position + direction * along + Vector3.UP * 0.2, CentipedeFx.PUFF, _dirt(), 2, 2.6, 0.5, 0.9, 0.6)
	trauma(0.04)


func slap(forward: Vector3, length: float) -> void:
	for i in 4:
		var at := ground() + forward * length * (0.35 + 0.2 * i)
		CentipedeFx.dust_ring(_boss.get_parent(), at, 0.8, _dirt(), 7, 3.4, 0.9, 0.55)
		if _boss.is_raining:
			CentipedeFx.burst(_boss.get_parent(), at, CentipedeFx.DROP, COLOR_WATER, 5, 5.0, 0.5, 0.24, 14.0)
	CentipedeFx.shockwave(_boss.get_parent(), ground() + forward * length * 0.75, 2.6, COLOR_WARN, 0.35)
	trauma(0.4)


func splash_leaf(direction: Vector3) -> void:
	for along: float in [3.6, 5.6, 7.6]:
		CentipedeFx.burst(_boss.get_parent(), ground() + direction * along, CentipedeFx.PUFF, COLOR_MUD, 5, 3.4, 0.6, 0.6, 9.0)
	trauma(0.25)


func show_drill(at: Vector3) -> void:
	_drill.global_position = Vector3(at.x, at.y - 4.4, at.z)
	_drill.visible = true
	var tw := _drill.create_tween()
	tw.tween_property(_drill, ^"global_position:y", at.y, DRILL_RISE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_drill, ^"rotation:y", _drill.rotation.y + 9.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var host := _boss.get_parent()
	CentipedeFx.dust_ring(host, at + Vector3.UP * 0.1, 1.2, _dirt(), 14, 5.0, 1.1, 0.6)
	CentipedeFx.burst(host, at + Vector3.UP * 0.4, CentipedeFx.SHARD, Color("#A8845A"), 14, 9.0, 0.8, 0.34, 16.0, Vector3.UP, 40.0)
	CentipedeFx.shockwave(host, at + Vector3.UP * 0.1, _boss.boss_data.drill_radius, COLOR_WARN, 0.3)
	trauma(0.5)


func hide_drill() -> void:
	_drill.visible = false


## The whole machine driven into the sand.
func pound(radius: float) -> void:
	var host := _boss.get_parent()
	CentipedeFx.shockwave(host, ground(), radius * 1.1, COLOR_HOT, 0.35, 0.3)
	CentipedeFx.dust_ring(host, ground(), radius * 0.6, _dirt(), 18, 6.0, 1.3, 0.7)
	CentipedeFx.burst(host, ground() + Vector3.UP * 0.3, CentipedeFx.SHARD, Color("#A8845A"), 12, 8.0, 0.7, 0.32, 16.0, Vector3.UP, 55.0)
	trauma(0.55)


# --- Steam jets -----------------------------------------------------------------

func warn_jets(directions: Array[Vector3], from: float, reach: float, width: float, time: float, side: float) -> void:
	clear_warnings()
	for direction in directions:
		add_warning(CentipedeFx.lane(_boss.get_parent(), PackedVector3Array([ground() + direction * from, ground() + direction * reach]), width, time, COLOR_HOT))
		# Dust blows the way the jet will turn.
		var turn := Vector3.UP.cross(direction) * side
		for along: float in [4.0, 7.0, 10.0]:
			CentipedeFx.burst(_boss.get_parent(), ground() + direction * along + Vector3.UP * 0.3, CentipedeFx.PUFF, COLOR_SAND, 4, 4.5, time, 0.6, 0.0, turn, 10.0)


func start_jets(count: int, reach: float) -> void:
	stop_jets()
	for i in count:
		var jet := Node3D.new()
		jet.name = "SteamJet%d" % i
		jet.top_level = true
		add_child(jet)
		var core := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = 0.62
		tube.bottom_radius = 0.16
		tube.height = reach - 2.0
		tube.radial_segments = 10
		var look := StandardMaterial3D.new()
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.albedo_color = Color(1.0, 0.95, 0.86, 0.72)
		tube.material = look
		core.mesh = tube
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The tube's own +Y runs out along the jet's -Z.
		core.rotation.x = -PI * 0.5
		core.position = Vector3(0.0, 0.0, -tube.height * 0.5)
		jet.add_child(core)
		var life := 0.55
		var steam := CentipedeFx.make_particles(CentipedeFx.PUFF, Color(0.97, 0.90, 0.78, 0.8), 34, (reach - 1.5) / life, life, 1.5, -0.6)
		steam.one_shot = false
		steam.explosiveness = 0.0
		steam.direction = Vector3.FORWARD
		steam.spread = 4.0
		jet.add_child(steam)
		steam.emitting = true
		_jets.append(jet)
	trauma(0.4)


func aim_jets(directions: Array[Vector3], from: float, reaches: PackedFloat32Array, full: float) -> void:
	for i in mini(_jets.size(), directions.size()):
		var at := _boss.global_position + Vector3.UP * 0.95 + directions[i] * from
		_jets[i].global_transform = Transform3D(Basis.looking_at(directions[i], Vector3.UP) * Basis.from_scale(Vector3(1.0, 1.0, maxf((reaches[i] - from) / (full - from), 0.05))), at)
	trauma(0.03)


func stop_jets() -> void:
	for jet in _jets:
		if is_instance_valid(jet):
			jet.queue_free()
	_jets.clear()


func splash(strength: float) -> void:
	var from := _boss.global_position + Vector3.UP * 4.2
	CentipedeFx.burst(_boss.get_parent(), from, CentipedeFx.DROP, COLOR_WATER, int(12.0 * strength), 6.0 + 2.0 * strength, 0.7, 0.32, 13.0, Vector3.UP, 38.0)


# --- The big moments ------------------------------------------------------------

func crack_tanks() -> void:
	_show(&"Oasis_Water", false)
	_show(&"Oasis_TankBroken", true)
	var host := _boss.get_parent()
	for side: float in [-1.0, 1.0]:
		var at := _boss.global_transform * Vector3(1.55 * side, 2.4, 1.1)
		CentipedeFx.burst(host, at, CentipedeFx.SHARD, Color(0.80, 0.97, 1.0, 0.95), 16, 9.0, 1.0, 0.45, 14.0)
		CentipedeFx.burst(host, at, CentipedeFx.DROP, COLOR_WATER, 26, 11.0, 1.1, 0.5, 13.0, Vector3.UP, 60.0)
	CentipedeFx.column(host, ground(), 1.4, 2.6, 9.0, COLOR_WATER, 1.0, 0.9)
	CentipedeFx.shockwave(host, ground(), 12.0, COLOR_WATER, 0.8, 0.14)
	trauma(0.85)


func bloom() -> void:
	_show(&"Oasis_Bloom", true)
	_show(&"Oasis_Water", false)
	_show(&"Oasis_TankBroken", true)
	weather.bloom()
	var host := _boss.get_parent()
	CentipedeFx.shockwave(host, ground(), 14.0, COLOR_CACTUS, 1.5, 0.12)
	CentipedeFx.shockwave(host, ground() + Vector3.UP * 0.02, 9.0, COLOR_GOLD, 1.0, 0.12)
	CentipedeFx.burst(host, _boss.global_position + Vector3.UP * 2.0, CentipedeFx.PETAL, Color("#FFC4DA"), 40, 9.0, 2.4, 0.4, 2.2, Vector3.UP, 80.0)
	trauma(0.5)


func clear_all() -> void:
	clear_warnings()
	clear_fan()
	hide_drill()
	stop_jets()
	weather.set_storm(0.0, 0.8)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	# Each attack clears its own warnings: some show theirs as soon as they begin.
	_state = to
	_next_puff = _clock
	weather.machine_at = _boss.global_position
	if to == &"Stagger":
		CentipedeFx.dust_ring(_boss.get_parent(), ground(), 2.6, _dirt(), 12, 4.0, 1.0, 0.6)
		trauma(0.35)


func _dirt() -> Color:
	return COLOR_MUD if _boss.is_raining else COLOR_SAND


func _show(mesh_name: StringName, shown: bool) -> void:
	if _meshes.has(mesh_name):
		_meshes[mesh_name].visible = shown


## The same drill the pump carries on its back, turned point up.
func _build_drill() -> void:
	_drill = Node3D.new()
	_drill.name = "DrillTip"
	_drill.top_level = true
	_drill.visible = false
	add_child(_drill)
	if not _meshes.has(&"Oasis_Drill"):
		return
	var source := _meshes[&"Oasis_Drill"]
	var tip := MeshInstance3D.new()
	tip.mesh = source.mesh
	for i in source.mesh.get_surface_count():
		tip.set_surface_override_material(i, source.get_active_material(i))
	var box := source.mesh.get_aabb()
	var size := 1.6
	# Point up, its thick end below the sand.
	tip.transform = Transform3D(Basis(Vector3.RIGHT, PI).scaled(Vector3.ONE * size), Vector3(0.0, (box.position.y + 2.3) * size, box.get_center().z * size))
	_drill.add_child(tip)
