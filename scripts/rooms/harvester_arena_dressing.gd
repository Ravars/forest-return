class_name HarvesterArenaDressing
extends Node3D
## Makes the Floor 1 furnace bay react to the Harvester (visuals only, no gameplay rules): the
## smelter opens its jaws in phase 2, coals light up under the heated grates, the overhead claw
## swings with every slam, pillars get scarred, and the bay cools and blooms on liberation.

const SLAG_SHADER := preload("res://assets/environment/floor1/boss_arena/f1_slag.gdshader")
const COALS_SHADER := preload("res://assets/environment/floor1/boss_arena/f1_coals.gdshader")
const COLOR_LIFT_LOCKED := Color("#FF2A5F")
const COLOR_LIFT_OPEN := Color("#4DFF33")
const COLOR_FIRE := Color("#FF5E00")
const COLOR_COOLANT := Color("#5CE1E6")
const COLOR_DUST := Color(0.55, 0.48, 0.40, 0.75)
const HEAT_SMOLDER := 0.30
const HEAT_PHASE2 := 0.72
const HEAT_FRENZY := 0.95
const JAW_OPEN_SCALE := 0.30
const PILLAR_SCAR_RADIUS := 4.2
const CRANE_TRAVEL := 7.5
const CRANE_SPEED := 1.6
const SWING_STIFFNESS := 9.0
const SWING_DAMPING := 0.9

@onready var _arena: Node3D = $Arena
@onready var _furnace_light: OmniLight3D = $Lights/FurnaceLight
@onready var _pit_light: OmniLight3D = $Lights/PitLight
@onready var _lift_light: OmniLight3D = $Lights/LiftLight
@onready var _bloom_light: OmniLight3D = $Lights/BloomLight
@onready var _grates_root: Node3D = $Phase2HeatedGrates

var boss: HarvesterBoss = null
var liberated: bool = false
var scarred_pillars: int = 0
## Furnace heat shown right now, 0 (ash) to 1 (roaring).
var heat: float = HEAT_SMOLDER

var _heat_target: float = HEAT_SMOLDER
var _heat_rate: float = 0.5
var _core_material: ShaderMaterial = null
var _slag_material: ShaderMaterial = null
var _falls_material: ShaderMaterial = null
var _lamp_material: StandardMaterial3D = null
var _coal_materials: Array[ShaderMaterial] = []
var _coal_heat: PackedFloat32Array = []
var _hazards: Array[HeatedGrateHazard] = []
var _trolley: MeshInstance3D = null
var _claw: MeshInstance3D = null
var _swing: Vector2 = Vector2.ZERO
var _swing_velocity: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _slam_delay: float = -1.0
var _slam_power: float = 1.0


func _ready() -> void:
	_core_material = _shader_on(&"Furnace_Core", COALS_SHADER)
	_core_material.set_shader_parameter(&"scale", 2.7)
	_slag_material = _shader_on(&"Slag_Channels", SLAG_SHADER)
	_falls_material = _shader_on(&"Slag_Falls", SLAG_SHADER)
	_falls_material.set_shader_parameter(&"speed", 2.6)
	var river := _shader_on(&"Slag_River", SLAG_SHADER)
	river.set_shader_parameter(&"width_scale", 5.0)
	river.set_shader_parameter(&"speed", 0.35)
	river.set_shader_parameter(&"energy", 0.16)
	for i in _grates_root.get_child_count():
		_coal_materials.append(_shader_on(StringName("Coals_%d" % i), COALS_SHADER))
		_coal_heat.append(0.0)

	_lamp_material = StandardMaterial3D.new()
	_lamp_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mesh(&"Lift_Lamp").material_override = _lamp_material
	_set_lift_color(COLOR_LIFT_LOCKED)

	for hidden: StringName in [&"Bloom_Plant", &"Bloom_FloorVines", &"Pillar_W_Scars", &"Pillar_E_Scars", &"Pedestal_Ring"]:
		_mesh(hidden).visible = false
	for node: Node in _arena.find_children("*", "MeshInstance3D", true, false):
		var n := String(node.name)
		# Only solid silhouettes cast shadows; glow, floor, grates and foliage skip the shadow pass.
		if not (n.ends_with("_Body") or n.begins_with("Crane_") or n == "Arena_Shell" or n == "Bloom_Plant" or n == "Lift_Gate"):
			(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_trolley = _mesh(&"Crane_Trolley")
	_claw = _mesh(&"Crane_Claw")
	_add_embers()
	_apply_heat()
	child_entered_tree.connect(_on_child_entered)
	# The arena is still adding its children at this point.
	WallCutout.attach.call_deferred(_arena)


func _process(delta: float) -> void:
	_time += delta
	if not is_equal_approx(heat, _heat_target):
		heat = move_toward(heat, _heat_target, delta * _heat_rate)
		_apply_heat()
	var beat := 0.5 + 0.5 * sin(_time * (2.6 if heat < 0.5 else 6.3))
	_furnace_light.light_energy = heat * (3.0 + beat * 1.2)
	_update_coals(delta)
	_update_crane(delta)


func _physics_process(delta: float) -> void:
	if _slam_delay < 0.0:
		return
	_slam_delay -= delta
	if _slam_delay < 0.0:
		jolt(_slam_power)


## Shakes the overhead claw and knocks dust off the girder.
func jolt(power: float = 1.0) -> void:
	var side := signf(boss.global_position.x - _claw.global_position.x) if is_instance_valid(boss) else 1.0
	_swing_velocity += Vector2(1.3 * power, (-side if side != 0.0 else 1.0) * 1.7 * power)
	for x: float in [-6.0, 0.0, 6.0]:
		CentipedeFx.burst(self, to_global(Vector3(x, 6.0, -5.6)), CentipedeFx.PUFF, COLOR_DUST, 3, 0.7, 1.0, 0.7, 4.0, Vector3.DOWN, 40.0)


## Chips the cover pillar nearest to `at`, if one is close enough to have been hit.
func scar_pillar_near(at: Vector3) -> void:
	for id: String in ["W", "E"]:
		var scars := _mesh(StringName("Pillar_%s_Scars" % id))
		var foot := to_global(Vector3(-6.0 if id == "W" else 6.0, 0.0, 1.5))
		if scars.visible or foot.distance_to(Vector3(at.x, foot.y, at.z)) > PILLAR_SCAR_RADIUS:
			continue
		scars.visible = true
		scarred_pillars += 1
		CentipedeFx.burst(self, foot + Vector3(0, 1.6, 0), CentipedeFx.SHARD, Color("#8A806A"), 18, 5.5, 0.8, 0.34, 16.0)
		CentipedeFx.dust_ring(self, foot + Vector3(0, 0.2, 0), 1.2, COLOR_DUST, 12, 3.0)


func _on_child_entered(node: Node) -> void:
	if boss != null or not (node is HarvesterBoss):
		return
	boss = node as HarvesterBoss
	boss.phase2_started.connect(_on_phase2)
	boss.frenzy_started.connect(_on_frenzy)
	boss.died.connect(_on_died)
	boss.plant_liberated.connect(_on_liberated)
	# The state machine only exists once the boss itself is ready.
	boss.ready.connect(func() -> void: boss.state_machine.state_changed.connect(_on_boss_state_changed), CONNECT_ONE_SHOT)


func _on_boss_state_changed(_from: StringName, to: StringName) -> void:
	match to:
		&"P1_CrusherSlam":
			_queue_slam(boss.attack_windup, 1.0)
		&"P2_FurnaceSlam_Close":
			_queue_slam(boss.attack_windup, 1.4)
		&"Wall_Crash":
			_queue_slam(0.0, 1.5)
			scar_pillar_near(boss.global_position)
		&"P2_Transition_OpenFurnace":
			_queue_slam(0.3, 1.2)
		_:
			_slam_delay = -1.0


func _queue_slam(delay: float, power: float) -> void:
	_slam_delay = maxf(delay, 0.0)
	_slam_power = power


func _on_phase2() -> void:
	_heat_target = HEAT_PHASE2
	_open_jaws(JAW_OPEN_SCALE)
	var mouth := to_global(Vector3(0.0, 3.0, -8.6))
	CentipedeFx.burst(self, mouth, CentipedeFx.PUFF, COLOR_FIRE, 14, 4.5, 0.6, 1.3, -1.5, Vector3.BACK, 45.0)
	CentipedeFx.burst(self, mouth, CentipedeFx.SPARK, Color("#FFC24A"), 26, 9.0, 0.7, 0.36, 12.0, Vector3.BACK, 55.0)


func _on_frenzy() -> void:
	_heat_target = HEAT_FRENZY


func _on_died(_enemy: EnemyBase) -> void:
	_heat_target = 0.0
	_heat_rate = 0.4
	_open_jaws(1.0)
	for x: float in [-3.0, 3.0]:
		CentipedeFx.burst(self, to_global(Vector3(x, 0.4, -8.4)), CentipedeFx.PUFF, Color(0.82, 0.84, 0.84, 0.6), 9, 1.8, 1.8, 1.1, -1.6)


func _on_liberated(defeated: HarvesterBoss) -> void:
	if liberated:
		return
	liberated = true
	_heat_target = 0.0
	_set_lift_color(COLOR_LIFT_OPEN)
	# The scissor gate folds up against its north post.
	create_tween().tween_property(_mesh(&"Lift_Gate"), "scale:z", 0.12, 1.6)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if not defeated.frees_plant:
		return
	_mesh(&"Pedestal_Ring").visible = true
	_grow(&"Bloom_Plant", 1.1, Tween.TRANS_BACK)
	_grow(&"Bloom_FloorVines", 1.9, Tween.TRANS_CUBIC)
	var at := _mesh(&"Bloom_Plant").global_position
	CentipedeFx.burst(self, at + Vector3(0, 1.5, 0), CentipedeFx.PETAL, Color("#CFFBFF"), 28, 3.2, 2.6, 0.26, -0.6)
	CentipedeFx.shockwave(self, Vector3(at.x, 0.06, at.z), 9.0, COLOR_COOLANT, 1.1)
	var ray := CentipedeFx.column(self, Vector3(at.x, 0.0, at.z), 1.3, 2.4, 8.0, Color("#BFF6FF"), 1.0)
	ray.name = "BloomGodRay"
	create_tween().tween_property(_bloom_light, "light_energy", 2.4, 1.2)


func _apply_heat() -> void:
	_core_material.set_shader_parameter(&"heat", heat)
	_slag_material.set_shader_parameter(&"energy", heat * 0.9)
	_falls_material.set_shader_parameter(&"energy", heat * 0.9)
	_mesh(&"Slag_Falls").visible = heat > 0.12
	_mesh(&"Arena_Glow").visible = heat > 0.08
	_pit_light.light_energy = 1.8 + heat * 1.8


## Coals follow their own grate's warning and eruption, over a base set by the furnace heat.
func _update_coals(delta: float) -> void:
	if _hazards.is_empty():
		for grate in _grates_root.get_children():
			for child in grate.get_children():
				if child is HeatedGrateHazard:
					_hazards.append(child as HeatedGrateHazard)
	for i in _coal_materials.size():
		var target := heat * 0.42
		if i < _hazards.size() and is_instance_valid(_hazards[i]) and _hazards[i].enabled:
			match _hazards[i].current_phase:
				HeatedGrateHazard.Phase.WARNING:
					target = 0.75
				HeatedGrateHazard.Phase.ERUPTING:
					target = 1.0
		if is_equal_approx(_coal_heat[i], target):
			continue
		_coal_heat[i] = move_toward(_coal_heat[i], target, delta * 1.6)
		_coal_materials[i].set_shader_parameter(&"heat", _coal_heat[i])


## The trolley shadows the boss along the girder; the claw hangs below it as a damped pendulum.
func _update_crane(delta: float) -> void:
	var goal := sin(_time * 0.22) * 3.0
	if is_instance_valid(boss) and not boss.health.is_dead:
		goal = clampf(to_local(boss.global_position).x, -CRANE_TRAVEL, CRANE_TRAVEL)
	var before := _trolley.position.x
	_trolley.position.x = lerpf(before, move_toward(before, goal, CRANE_SPEED * delta), 0.9)
	_claw.position.x = _trolley.position.x
	var step := minf(delta, 0.05)
	_swing_velocity.y -= (_trolley.position.x - before) * 0.35
	_swing_velocity -= (_swing * SWING_STIFFNESS + _swing_velocity * SWING_DAMPING) * step
	_swing = (_swing + _swing_velocity * step).limit_length(0.5)
	_claw.rotation = Vector3(_swing.x, 0.0, _swing.y + sin(_time * 0.9) * 0.03)


func _open_jaws(amount: float) -> void:
	var tween := create_tween().set_parallel()
	for jaw: StringName in [&"Furnace_JawUpper", &"Furnace_JawLower"]:
		tween.tween_property(_mesh(jaw), "scale:y", amount, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _add_embers() -> void:
	for at: Vector3 in [Vector3(-3.0, 0.4, -8.4), Vector3(3.0, 0.4, -8.4), Vector3(0.0, -4.4, 12.5)]:
		var embers := CentipedeFx.make_particles(CentipedeFx.SPARK, Color("#FF8A2C"), 6, 1.4, 1.6, 0.16, -0.8)
		embers.one_shot = false
		embers.explosiveness = 0.0
		if at.y < 0.0:
			embers.amount = 12
			embers.lifetime = 3.2
			embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			embers.emission_box_extents = Vector3(11.0, 0.2, 1.0)
		add_child(embers)
		embers.position = at
		embers.emitting = true


func _grow(mesh_name: StringName, duration: float, trans: Tween.TransitionType) -> void:
	var mesh := _mesh(mesh_name)
	mesh.visible = true
	mesh.scale = Vector3.ONE * 0.02
	create_tween().tween_property(mesh, "scale", Vector3.ONE, duration)\
		.set_trans(trans).set_ease(Tween.EASE_OUT)


func _set_lift_color(color: Color) -> void:
	_lamp_material.albedo_color = color
	_lift_light.light_color = color


func _shader_on(mesh_name: StringName, shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	_mesh(mesh_name).material_override = material
	return material


func _mesh(mesh_name: StringName) -> MeshInstance3D:
	return _arena.find_child(String(mesh_name), true, false) as MeshInstance3D
