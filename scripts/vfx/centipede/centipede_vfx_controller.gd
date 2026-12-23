class_name CentipedeVfxController
extends Node3D
## All visual effects for B2 — The Conduit-Centipede. Listens to the boss's state machine and
## signals and plays a timed cue list per state, so gameplay states stay free of VFX code.
## Cue times read ConduitCentipedeData, so rebalancing the hit windows moves the effects too.

const SAP_SHADER := preload("res://assets/vfx/centipede/shaders/fx_sap_flow.gdshader")
const MINT := Color("#4DFFBE")
const MINT_DARK := Color("#235A4E")
const AMBER := Color("#FF9E2C")
const CRIMSON := Color("#FF2A5F")
const ACID := Color("#AEE81E")
const SHOCK_BLUE := Color("#40C4FF")
const SHOCK_YELLOW := Color("#FFE14D")
const SHELL := Color("#A86A24")
const DUST := Color(0.62, 0.70, 0.70, 0.85)
const STEAM := Color(0.88, 0.95, 0.95, 0.80)

const SEGMENTS: Array[String] = [
	"Seg_00_Head", "Seg_01_Neck", "Seg_02_Front", "Seg_03_PlantCore",
	"Seg_04_MidA", "Seg_05_MidB", "Seg_06_Rear", "Seg_07_Tail",
]
const TAIL_RADIUS := 4.1
const ERUPT_RADIUS := 4.4
const LANE_WIDTH := 2.6
const LUNGE_LANE_LENGTH := 9.0

var _boss: ConduitCentipedeBoss = null
var _data: ConduitCentipedeData = null
var _skeleton: Skeleton3D = null
var _bones: Dictionary = {}
var _state: StringName = &""
var _elapsed: float = 0.0
var _cues: Array[Dictionary] = []
var _tick: float = 0.0
var _segment_cursor: int = 0

var _spine_material: ShaderMaterial = null
var _trail: CPUParticles3D = null
var _steam: CPUParticles3D = null
var _shield: MeshInstance3D = null
var _shield_material: ShaderMaterial = null
var _shield_tween: Tween = null
var _stars: Node3D = null
var _flash_light: OmniLight3D = null
var _flash_decay: float = 8.0
## Floor warning of the current attack; removed if the attack is interrupted.
var _warning: Node3D = null


func setup(boss: ConduitCentipedeBoss) -> void:
	_boss = boss
	_data = boss.boss_data
	var found := boss.model_root.find_children("*", "Skeleton3D", true, false)
	if not found.is_empty():
		_skeleton = found[0] as Skeleton3D

	_build_persistent_nodes()
	boss.state_machine.state_changed.connect(_on_state_changed)
	boss.segment_broken.connect(_on_segment_broken)
	boss.phase2_started.connect(_on_phase2_started)
	boss.frenzy_started.connect(_on_frenzy_started)
	boss.plate_damaged.connect(_on_plate_damaged)
	boss.shock_ring_released.connect(func() -> void: _shake(0.3))
	boss.health.damaged.connect(_on_damaged)
	if DisplayServer.get_name() != "headless":
		_prewarm.call_deferred()


# --- Set-up -----------------------------------------------------------------

func _build_persistent_nodes() -> void:
	_spine_material = ShaderMaterial.new()
	_spine_material.shader = SAP_SHADER
	_spine_material.set_shader_parameter(&"edge_dark", 0.0)
	_spine_material.set_shader_parameter(&"spacing", 0.9)
	_set_sap(2.2, 0.75)
	var spine := _boss.model_root.find_child("Conduit_SapSpine", true, false) as MeshInstance3D
	if spine != null:
		spine.material_override = _spine_material

	_trail = _emitter(CentipedeFx.PUFF, DUST, 16, 0.8, 0.65, 0.62, -0.5)
	_steam = _emitter(CentipedeFx.PUFF, STEAM, 22, 3.4, 0.95, 1.25, -2.2)

	_shield = MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 1.0
	dome.height = 1.0
	dome.is_hemisphere = true
	dome.radial_segments = 28
	dome.rings = 10
	_shield.mesh = dome
	_shield.scale = Vector3(2.75, 2.35, 2.75)
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield_material = ShaderMaterial.new()
	_shield_material.shader = CentipedeFx.SHIELD_SHADER
	_shield.material_override = _shield_material
	_shield.visible = false
	add_child(_shield)

	_stars = Node3D.new()
	_stars.top_level = true
	_stars.visible = false
	add_child(_stars)
	var star_mat := CentipedeFx.particle_material(CentipedeFx.STAR).duplicate() as StandardMaterial3D
	star_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	star_mat.vertex_color_use_as_albedo = false
	star_mat.albedo_color = SHOCK_YELLOW
	for i in range(4):
		var star := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * 0.95
		quad.material = star_mat
		star.mesh = quad
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * float(i) / 4.0
		star.position = Vector3(cos(a), 0.0, sin(a)) * 1.25
		_stars.add_child(star)

	_flash_light = OmniLight3D.new()
	_flash_light.omni_range = 7.0
	_flash_light.light_energy = 0.0
	_flash_light.visible = false
	_flash_light.top_level = true
	add_child(_flash_light)


func _emitter(tex: Texture2D, color: Color, amount: int, speed: float, life: float, size: float, gravity: float) -> CPUParticles3D:
	var p := CentipedeFx.make_particles(tex, color, amount, speed, life, size, gravity)
	p.explosiveness = 0.0
	p.local_coords = false
	p.top_level = true
	p.spread = 35.0
	add_child(p)
	return p


## Draws each effect once at a near-invisible size so its shader compiles before the first attack.
func _prewarm() -> void:
	var host := _host()
	if host == null:
		return
	var at := _boss.global_position + Vector3(0.0, 0.5, 0.0)
	CentipedeFx.shockwave(host, at, 0.01, MINT, 0.2)
	CentipedeFx.puddle(host, at, 0.01, 1.2, MINT, MINT_DARK)
	CentipedeFx.column(host, at, 0.01, 0.01, 0.01, MINT, 0.0, 0.2)
	CentipedeFx.slash(host, Transform3D(Basis.IDENTITY, at), 0.005, 0.01, 0.0, 90.0, AMBER, 0.2)
	CentipedeFx.free_after(CentipedeFx.telegraph(host, at, 0.01, 0.2, CRIMSON), 0.2)
	CentipedeFx.lane(host, PackedVector3Array([at, at + Vector3(0.0, 0.0, 0.02)]), 0.01, 0.2, AMBER)
	CentipedeFx.free_after(CentipedeFx.ground_quad(host, at, 0.01, ShockRingHazard.RING_SHADER), 0.2)
	for tex: Texture2D in [CentipedeFx.PUFF, CentipedeFx.GLOW, CentipedeFx.SPARK, CentipedeFx.SHARD, CentipedeFx.PETAL, CentipedeFx.DROP, CentipedeFx.BUBBLE]:
		CentipedeFx.burst(host, at, tex, Color.WHITE, 1, 0.01, 0.2, 0.01, 0.0)


# --- Per-frame --------------------------------------------------------------

func _process(delta: float) -> void:
	if _flash_light != null and _flash_light.visible:
		_flash_light.light_energy = maxf(_flash_light.light_energy - _flash_decay * delta, 0.0)
		_flash_light.visible = _flash_light.light_energy > 0.0
	if _stars != null and _stars.visible:
		_stars.global_position = _bone("Seg_00_Head") + Vector3(0.0, 1.15, 0.0)
		_stars.rotation.y += delta * 4.2


func _physics_process(delta: float) -> void:
	if _boss == null:
		return
	_elapsed += delta
	while not _cues.is_empty() and float(_cues[0]["t"]) <= _elapsed:
		var cue: Dictionary = _cues.pop_front()
		(cue["fn"] as Callable).call()

	_tick -= delta
	match _state:
		&"Move_SlitherWave":
			# One emitter walks down the body so dust follows the wave of legs.
			_segment_cursor = (_segment_cursor + 1) % SEGMENTS.size()
			_trail.global_position = _on_floor(_bone(SEGMENTS[_segment_cursor]), 0.15)
			if _tick <= 0.0:
				_tick = 0.22
				var foot := _on_floor(_bone(SEGMENTS[randi_range(1, 6)]), 0.12)
				foot += _boss.global_basis.x * (0.7 if randf() > 0.5 else -0.7)
				CentipedeFx.burst(_host(), foot, CentipedeFx.SPARK, AMBER, 4, 3.2, 0.22, 0.22, 9.0)
		&"TailPincer_Sweep":
			if _tick <= 0.0 and _elapsed >= _boss.attack_windup - 0.04 and _elapsed <= _boss.attack_windup + _data.tail_active_time:
				_tick = 0.045
				CentipedeFx.burst(_host(), _on_floor(_bone("Seg_07_Tail"), 0.15), CentipedeFx.SPARK, MINT.lerp(SHOCK_BLUE, randf()), 6, 6.0, 0.3, 0.32, 12.0)
		&"Slither_Rush":
			_segment_cursor = (_segment_cursor + 1) % SEGMENTS.size()
			_trail.global_position = _on_floor(_bone(SEGMENTS[_segment_cursor]), 0.15)
			if _tick <= 0.0 and _elapsed >= _boss.attack_windup:
				_tick = 0.07
				var skid := _on_floor(_bone(SEGMENTS[randi_range(0, 6)]), 0.12)
				CentipedeFx.burst(_host(), skid, CentipedeFx.SPARK, AMBER, 5, 6.0, 0.26, 0.32, 10.0, _boss.global_basis.z + Vector3.UP * 0.5, 40.0)
				_shake(0.05)
		&"Vent_Winded":
			_steam.global_position = _bone(SEGMENTS[randi_range(1, 6)]) + Vector3(0.0, 0.5, 0.0)
		&"Wall_Crash":
			if _tick <= 0.0:
				_tick = 0.16
				_random_arc()
		&"Pipe_Hunt":
			# Rubble trail betrays where the body is moving under the floor.
			if _tick <= 0.0:
				_tick = 0.10
				var near := _boss.predict_player_position()
				var at := _boss.global_position.lerp(near, clampf(_elapsed / 1.6, 0.0, 1.0)) + Vector3(randf_range(-0.6, 0.6), 0.1, randf_range(-0.6, 0.6))
				CentipedeFx.burst(_host(), at, CentipedeFx.PUFF, DUST, 2, 1.4, 0.4, 0.6, -0.4)
				CentipedeFx.burst(_host(), at, CentipedeFx.SHARD, Color("#6B7C84"), 3, 3.4, 0.4, 0.2, 13.0)
				_shake(0.04)
		&"Stagger_Overheat":
			_steam.global_position = _bone(SEGMENTS[randi_range(0, 7)]) + Vector3(0.0, 0.4, 0.0)
			if _tick <= 0.0:
				_tick = 0.085
				_random_arc()
		&"Death_Liberation":
			if _tick <= 0.0 and _elapsed < 1.1:
				_tick = 0.10
				_random_arc()


func _on_state_changed(from_state: StringName, to_state: StringName) -> void:
	_state = to_state
	_elapsed = 0.0
	_tick = 0.0
	_cues.clear()
	_trail.emitting = to_state == &"Move_SlitherWave" or to_state == &"Slither_Rush"
	_steam.emitting = to_state == &"Stagger_Overheat" or to_state == &"Vent_Winded"
	_stars.visible = to_state == &"Stagger_Overheat" or to_state == &"Wall_Crash"
	_clear_warning()
	if from_state == &"CoilShield_Guard" and _shield.visible and not is_equal_approx(_shield_material.get_shader_parameter(&"shatter"), 1.0):
		_close_shield(to_state == &"SegmentBreak_Recoil")
	_set_sap([2.2, 3.6, 6.0][_boss.current_phase - 1], 0.75 if _boss.current_phase < 2 else 1.0)

	match to_state:
		&"Mandible_SnapLunge": _cue_lunge()
		&"TailPincer_Sweep": _cue_tail()
		&"AcidVent_Barrage": _cue_acid()
		&"CoilShield_Guard": _open_shield()
		&"Acid_Spit": _cue_spit()
		&"Slither_Rush": _cue_rush()
		&"Wall_Crash": _cue_crash()
		&"Vent_Winded": _cue_winded()
		&"PipeDive_Submerge": _cue_dive()
		&"PipeErupt_Ambush": _cue_erupt()
		&"Stagger_Overheat": _cue_stagger()
		&"Death_Liberation": _cue_death()


## Queue `fn` at `t` seconds into the current state. Cues must be added in time order.
func _at(t: float, fn: Callable) -> void:
	_cues.append({"t": t, "fn": fn})


# --- Attacks ----------------------------------------------------------------

func _cue_lunge() -> void:
	var start := _boss.attack_windup
	var hit_time := start + _data.mandible_active_time * 0.5
	# Parented to the boss, so the lane swings with its aim until it locks.
	var forward := -_boss.global_basis.z
	var from := _on_floor(_boss.global_position, 0.055)
	_warning = CentipedeFx.lane(_boss, PackedVector3Array([from, from + forward * LUNGE_LANE_LENGTH]), LANE_WIDTH, start, AMBER)
	_at(0.04, func() -> void:
		for jaw: String in ["Mandible_L", "Mandible_R"]:
			CentipedeFx.burst(_host(), _bone(jaw) + Vector3(0, 0.25, 0), CentipedeFx.GLOW, AMBER, 3, 0.2, 0.3, 2.0, 0.0)
		_flash(_bone("Seg_00_Head") + Vector3.UP, AMBER, 1.6, 7.0)
	)
	_at(start, func() -> void:
		_clear_warning()
		var back := _boss.global_basis.z
		CentipedeFx.burst(_host(), _on_floor(_boss.global_position, 0.3), CentipedeFx.PUFF, DUST, 12, 5.0, 0.55, 0.85, -0.4, back + Vector3(0, 0.25, 0), 40.0)
	)
	_at(hit_time - 0.08, func() -> void:
		var head := _bone("Seg_00_Head")
		var xf := Transform3D(_boss.global_basis.orthonormalized(), Vector3(head.x, 0.75, head.z))
		# Parented to the boss so the jaws carry the arcs forward through the lunge.
		CentipedeFx.slash(_boss, xf, 0.7, 2.5, -115.0, 115.0, AMBER, 0.17, 0.35)
		CentipedeFx.slash(_boss, xf, 0.7, 2.5, 115.0, -115.0, AMBER, 0.17, 0.35)
	)
	_at(hit_time, func() -> void:
		var bite := _bone("Seg_00_Head") - _boss.global_basis.z * 1.4
		CentipedeFx.burst(_host(), bite, CentipedeFx.SPARK, Color("#FFF3D6"), 14, 8.5, 0.28, 0.42, 14.0)
		CentipedeFx.burst(_host(), bite, CentipedeFx.GLOW, AMBER, 1, 0.0, 0.16, 3.0, 0.0)
		_flash(bite, AMBER, 3.2, 14.0)
		_shake(0.28)
	)


func _cue_tail() -> void:
	var start := _boss.attack_windup
	var duration := _data.tail_active_time
	_warning = CentipedeFx.telegraph(_boss, _on_floor(_boss.global_position, 0.05), TAIL_RADIUS, start, AMBER)
	_at(start - 0.02, func() -> void:
		_clear_warning()
		var xf := Transform3D(_boss.global_basis.orthonormalized(), _on_floor(_boss.global_position, 0.55))
		var tail := _boss.global_basis.orthonormalized().inverse() * (_bone("Seg_07_Tail") - _boss.global_position)
		var from := rad_to_deg(atan2(tail.x, -tail.z))
		CentipedeFx.slash(_host(), xf, 2.3, TAIL_RADIUS, from, _tail_spin_sign() * 350.0, Color("#35D9D0"), duration, 0.3)
		CentipedeFx.dust_ring(_host(), _on_floor(_boss.global_position, 0.2), TAIL_RADIUS * 0.7, DUST, 18, 4.0, 0.8, 0.55)
		_flash(_boss.global_position + Vector3.UP, MINT, 2.0, 6.0)
		_shake(0.25)
	)


func _tail_spin_sign() -> float:
	return -1.0


func _cue_acid() -> void:
	# Warning discs sit exactly where spawn_acid_vent_clouds() will drop the puddles.
	var windup := _boss.attack_windup
	_warning = Node3D.new()
	_host().add_child(_warning)
	for i in range(_boss.acid_spots.size()):
		CentipedeFx.telegraph(_warning, _on_floor(_boss.acid_spots[i], 0.06 + 0.004 * float(i)), _data.acid_vent_radius, windup, ACID)
	var nozzles: Array[String] = ConduitCentipedeBoss.NOZZLE_PLATES.filter(_boss.is_plate_intact)
	_set_sap(6.0, 1.0)
	_at(0.12, func() -> void:
		for seg in nozzles:
			CentipedeFx.burst(_host(), _bone(seg) + Vector3(0, 0.5, 0), CentipedeFx.PUFF, Color(ACID, 0.6), 3, 1.6, 0.4, 0.45, -1.5)
	)
	_at(windup, func() -> void:
		_clear_warning()
		var center := _on_floor(_boss.global_position, 0.09)
		for seg in nozzles:
			var from := _bone(seg) + Vector3(0, 0.45, 0)
			var bone := _bone_basis(seg)
			for side: float in [-1.0, 1.0]:
				var dir := (bone.x * side + Vector3(0, 0.75, 0)).normalized()
				CentipedeFx.burst(_host(), from, CentipedeFx.PUFF, Color(ACID, 0.9), 7, 7.5, 0.6, 0.75, 5.0, dir, 14.0)
				CentipedeFx.burst(_host(), from, CentipedeFx.DROP, ACID, 6, 7.0, 0.65, 0.26, 13.0, dir, 22.0)
		CentipedeFx.shockwave(_host(), center, ConduitCentipedeBoss.ACID_RING_RADIUS + _data.acid_vent_radius, ACID, 0.55, 0.2)
		_flash(center + Vector3.UP, ACID, 3.0, 5.0)
		_shake(0.22)
	)


func _cue_dive() -> void:
	_set_sap(6.0, 1.0)
	_at(0.33, func() -> void:
		var hole := _on_floor(_bone("Seg_00_Head"), 0.0)
		CentipedeFx.puddle(_host(), hole, 1.7, 1.5, MINT, Color("#0C1A1A"))
		CentipedeFx.burst(_host(), hole + Vector3(0, 0.2, 0), CentipedeFx.SPARK, AMBER, 18, 8.0, 0.4, 0.42, 16.0)
		CentipedeFx.burst(_host(), hole + Vector3(0, 0.2, 0), CentipedeFx.SHARD, Color("#5B6C76"), 9, 6.0, 0.6, 0.32, 18.0)
		CentipedeFx.dust_ring(_host(), hole + Vector3(0, 0.2, 0), 1.2, DUST, 14, 3.5)
		_shake(0.35)
	)
	for i in range(3):
		_at(0.48 + 0.12 * float(i), func() -> void:
			var hole := _on_floor(_bone("Seg_03_PlantCore"), 0.15)
			CentipedeFx.burst(_host(), hole, CentipedeFx.PUFF, DUST, 5, 2.4, 0.45, 0.7, -0.4)
		)


## Crimson disc = true erupt hit radius, filling until the hit lands; mint sap boils at the centre.
func spawn_ambush_marker(host: Node, at: Vector3, time_left: float) -> Node3D:
	var marker := Node3D.new()
	marker.name = "CentipedePipeAmbushMarker"
	host.add_child(marker)
	marker.global_position = at
	CentipedeFx.telegraph(marker, at + Vector3(0, 0.05, 0), ERUPT_RADIUS, time_left, CRIMSON)
	CentipedeFx.puddle(marker, at + Vector3(0, 0.03, 0), 1.7, 0.0, MINT, MINT_DARK)
	var bubbles := CentipedeFx.make_particles(CentipedeFx.BUBBLE, MINT, 16, 2.2, 0.55, 0.32, -1.0)
	bubbles.explosiveness = 0.0
	bubbles.spread = 30.0
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bubbles.emission_sphere_radius = 1.0
	marker.add_child(bubbles)
	bubbles.position.y = 0.2
	bubbles.emitting = true
	var rubble := CentipedeFx.make_particles(CentipedeFx.SHARD, Color("#6B7C84"), 12, 2.6, 0.4, 0.22, 12.0)
	rubble.explosiveness = 0.0
	rubble.spread = 20.0
	rubble.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	rubble.emission_sphere_radius = 1.8
	marker.add_child(rubble)
	rubble.emitting = true
	return marker


## The boss clears the marker when it surfaces, slightly before the hit: let the timer finish.
func release_ambush_marker(marker: Node3D) -> void:
	if _boss != null and not _boss.health.is_dead and _state in [&"Pipe_Hunt", &"Intro_Emerge"] and marker.is_inside_tree():
		CentipedeFx.free_after(marker, _data.pipe_erupt_hitbox_start)
	else:
		marker.queue_free()


func _cue_erupt() -> void:
	_at(0.08, func() -> void:
		var at := _on_floor(_boss.global_position, 0.0)
		CentipedeFx.column(_host(), at, 1.1, 2.1, 5.2, MINT, 0.0, 0.42)
		CentipedeFx.burst(_host(), at + Vector3(0, 0.3, 0), CentipedeFx.SHARD, Color("#5B6C76"), 20, 11.0, 0.9, 0.46, 20.0, Vector3.UP, 38.0)
		CentipedeFx.burst(_host(), at + Vector3(0, 0.3, 0), CentipedeFx.DROP, MINT, 16, 10.0, 0.8, 0.32, 18.0, Vector3.UP, 45.0)
		_flash(at + Vector3(0, 1.6, 0), MINT, 4.5, 6.0)
	)
	_at(0.55, func() -> void:
		var at := _on_floor(_boss.global_position, 0.2)
		CentipedeFx.dust_ring(_host(), at, 1.8, DUST, 20, 4.5, 0.95, 0.65)
		_shake(0.40)
	)


func play_erupt_shockwave() -> void:
	var at := _on_floor(_boss.global_position, 0.0)
	CentipedeFx.shockwave(_host(), at + Vector3(0, 0.10, 0), ERUPT_RADIUS, CRIMSON, 0.42, 0.34)
	CentipedeFx.shockwave(_host(), at + Vector3(0, 0.12, 0), ERUPT_RADIUS * 0.8, MINT, 0.50, 0.18)
	CentipedeFx.puddle(_host(), at, 1.7, 1.6, MINT, Color("#0C1A1A"))
	CentipedeFx.dust_ring(_host(), at + Vector3(0, 0.2, 0), 2.4, DUST, 22, 5.5, 0.95, 0.6)
	_shake(0.60)


# --- Shield, breaks, stagger ------------------------------------------------

func _open_shield() -> void:
	_kill_shield_tween()
	_shield.visible = true
	_shield_material.set_shader_parameter(&"shatter", 0.0)
	_shield_material.set_shader_parameter(&"hit", 1.0)
	_shield_tween = create_tween().set_parallel(true)
	CentipedeFx.tween_param(_shield_tween, _shield_material, &"power", 0.0, 1.0, 0.22)
	CentipedeFx.tween_param(_shield_tween, _shield_material, &"hit", 1.0, 0.0, 0.35)
	CentipedeFx.shockwave(_host(), _on_floor(_boss.global_position, 0.08), 3.1, Color("#2CF2B3"), 0.4, 0.14)
	_flash(_boss.global_position + Vector3(0, 1.5, 0), Color("#2CF2B3"), 2.0, 3.0)
	# The nova underneath: the disc fills for as long as the shield holds.
	_warning = CentipedeFx.telegraph(_boss, _on_floor(_boss.global_position, 0.05), ERUPT_RADIUS, _boss.attack_windup, CRIMSON)
	for i in range(1, 5):
		_at(_boss.attack_windup * float(i) / 5.0, func() -> void:
			_set_sap(2.0 + 1.6 * float(i), 1.0)
			CentipedeFx.burst(_host(), _bone("Seg_03_PlantCore") + Vector3(0, 0.6, 0), CentipedeFx.GLOW, CRIMSON, 2 + i, 1.0, 0.35, 0.7 + 0.25 * float(i), -1.0)
			_shake(0.05 * float(i))
		)


func play_coil_nova() -> void:
	_clear_warning()
	_close_shield(true)
	var at := _on_floor(_boss.global_position, 0.0)
	CentipedeFx.shockwave(_host(), at + Vector3(0, 0.10, 0), ERUPT_RADIUS, CRIMSON, 0.38, 0.36)
	CentipedeFx.shockwave(_host(), at + Vector3(0, 0.12, 0), ERUPT_RADIUS * 0.8, Color.WHITE, 0.28, 0.14)
	CentipedeFx.column(_host(), at, 1.6, 3.4, 3.0, MINT, 0.0, 0.36)
	CentipedeFx.dust_ring(_host(), at + Vector3(0, 0.2, 0), 2.4, DUST, 20, 5.5, 0.95, 0.6)
	_flash(at + Vector3(0, 1.6, 0), CRIMSON, 5.0, 8.0)
	_shake(0.6)


func _close_shield(broken: bool) -> void:
	_kill_shield_tween()
	_shield_tween = create_tween()
	if broken:
		_shield_material.set_shader_parameter(&"hit", 1.0)
		CentipedeFx.tween_param(_shield_tween, _shield_material, &"shatter", 0.0, 1.0, 0.30)
		CentipedeFx.burst(_host(), _boss.global_position + Vector3(0, 1.4, 0), CentipedeFx.SHARD, Color("#99FFE6"), 26, 9.0, 0.7, 0.36, 15.0)
	else:
		CentipedeFx.tween_param(_shield_tween, _shield_material, &"power", 1.0, 0.0, 0.2)
	_shield_tween.tween_callback(_shield.hide)


func _kill_shield_tween() -> void:
	if _shield_tween != null and _shield_tween.is_valid():
		_shield_tween.kill()


func _on_segment_broken(_count: int) -> void:
	var seg := _boss.last_broken_plate
	var plate := _boss.model_root.find_child(seg + "_Armor", true, false) as MeshInstance3D
	if plate != null:
		plate.visible = false
	var at := _bone(seg) + Vector3(0, 0.6, 0)
	CentipedeFx.burst(_host(), at, CentipedeFx.SHARD, SHELL, 18, 9.0, 0.95, 0.62, 18.0)
	CentipedeFx.burst(_host(), at, CentipedeFx.SHARD, Color("#C9FFF0"), 12, 7.0, 0.7, 0.30, 16.0)
	CentipedeFx.burst(_host(), at, CentipedeFx.DROP, MINT, 20, 7.5, 0.8, 0.32, 15.0, Vector3.UP, 50.0)
	CentipedeFx.burst(_host(), at, CentipedeFx.GLOW, Color.WHITE, 1, 0.0, 0.14, 4.2, 0.0)
	CentipedeFx.shockwave(_host(), _on_floor(at, 0.09), 3.4, SHOCK_YELLOW, 0.38, 0.2)
	CentipedeFx.puddle(_host(), _on_floor(at, 0.0), 1.1, 3.5, MINT, MINT_DARK, 0.7)
	_flash(at, MINT, 4.0, 8.0)
	_shake(0.55)


func _on_phase2_started() -> void:
	var at := _on_floor(_boss.global_position, 0.1)
	CentipedeFx.shockwave(_host(), at, 9.5, MINT, 0.8, 0.16)
	CentipedeFx.shockwave(_host(), at + Vector3(0, 0.02, 0), 6.0, Color.WHITE, 0.45, 0.10)
	for seg in SEGMENTS:
		CentipedeFx.burst(_host(), _bone(seg) + Vector3(0, 0.5, 0), CentipedeFx.PUFF, STEAM, 3, 4.0, 0.7, 0.8, -2.0)
	_flash(at + Vector3(0, 1.8, 0), MINT, 5.0, 5.0)
	_shake(0.65)


func _on_frenzy_started() -> void:
	_spine_material.set_shader_parameter(&"low", Color("#5A1E10"))
	_spine_material.set_shader_parameter(&"high", Color("#FF7A2C"))
	var at := _on_floor(_boss.global_position, 0.1)
	CentipedeFx.shockwave(_host(), at, 9.5, AMBER, 0.8, 0.18)
	CentipedeFx.shockwave(_host(), at + Vector3(0, 0.02, 0), 6.0, Color.WHITE, 0.45, 0.10)
	for seg in SEGMENTS:
		CentipedeFx.burst(_host(), _bone(seg) + Vector3(0, 0.5, 0), CentipedeFx.SPARK, AMBER, 8, 7.0, 0.4, 0.4, 9.0)
		CentipedeFx.burst(_host(), _bone(seg) + Vector3(0, 0.5, 0), CentipedeFx.PUFF, STEAM, 3, 4.5, 0.7, 0.9, -2.0)
	_flash(at + Vector3(0, 1.8, 0), AMBER, 6.0, 5.0)
	_shake(0.75)


## Chips fly off a cracking plate; a nearly broken one also leaks sap.
func _on_plate_damaged(segment: String, ratio: float) -> void:
	var at := _bone(segment) + Vector3(0, 0.6, 0)
	CentipedeFx.burst(_host(), at, CentipedeFx.SHARD, SHELL, 4 if ratio > 0.5 else 8, 5.5, 0.5, 0.26, 16.0)
	if ratio <= 0.5:
		CentipedeFx.burst(_host(), at, CentipedeFx.DROP, MINT, 8, 5.0, 0.6, 0.24, 14.0, Vector3.UP, 40.0)


func _cue_spit() -> void:
	for i in range(3):
		_at(0.08 + 0.14 * float(i), func() -> void:
			CentipedeFx.burst(_host(), _bone("Seg_00_Head"), CentipedeFx.GLOW, ACID, 2, 0.4, 0.26, 0.9 + 0.5 * float(i), 0.0)
			CentipedeFx.burst(_host(), _bone("Seg_00_Head"), CentipedeFx.BUBBLE, ACID, 5, 1.8, 0.4, 0.22, 2.0)
		)
	_flash(_bone("Seg_00_Head") + Vector3.UP, ACID, 1.8, 3.0)


func play_acid_spit() -> void:
	var head := _bone("Seg_00_Head")
	var forward := -_boss.global_basis.z
	CentipedeFx.burst(_host(), head + forward * 0.8, CentipedeFx.PUFF, Color(ACID, 0.85), 6, 5.0, 0.4, 0.6, 1.0, forward, 30.0)
	CentipedeFx.burst(_host(), head + forward * 0.8, CentipedeFx.DROP, ACID, 8, 7.0, 0.5, 0.22, 12.0, forward + Vector3.UP * 0.4, 35.0)
	_flash(head + forward, ACID, 2.6, 9.0)
	_shake(0.12)


func _cue_rush() -> void:
	_set_sap(8.0, 1.0)
	var path := PackedVector3Array()
	for point in _boss.rush_path:
		path.append(_on_floor(point, 0.055))
	_warning = CentipedeFx.lane(_host(), path, LANE_WIDTH, _boss.attack_windup + 0.3, AMBER)
	for i in range(3):
		_at(0.1 + 0.2 * float(i), func() -> void:
			CentipedeFx.dust_ring(_host(), _on_floor(_boss.global_position, 0.15), 1.6, DUST, 10, 3.0, 0.8, 0.45)
			_shake(0.12)
		)
	_at(_boss.attack_windup, func() -> void:
		CentipedeFx.burst(_host(), _on_floor(_boss.global_position, 0.3), CentipedeFx.PUFF, DUST, 14, 6.0, 0.6, 0.95, -0.4, _boss.global_basis.z + Vector3(0, 0.25, 0), 45.0)
		_flash(_boss.global_position + Vector3.UP, AMBER, 2.6, 5.0)
		_shake(0.35)
	)


func _cue_crash() -> void:
	_set_sap(0.4, 0.25)
	var head := _bone("Seg_00_Head") - _boss.global_basis.z * 0.6 + Vector3(0, 0.4, 0)
	CentipedeFx.burst(_host(), head, CentipedeFx.STAR, Color.WHITE, 1, 0.0, 0.18, 3.6, 0.0)
	CentipedeFx.burst(_host(), head, CentipedeFx.SHARD, Color("#5B6C76"), 20, 9.0, 0.8, 0.42, 18.0, Vector3.UP + _boss.global_basis.z, 60.0)
	CentipedeFx.burst(_host(), head, CentipedeFx.SPARK, SHOCK_YELLOW, 18, 9.0, 0.35, 0.42, 13.0)
	CentipedeFx.dust_ring(_host(), _on_floor(head, 0.2), 1.0, DUST, 18, 5.0, 1.0, 0.65)
	CentipedeFx.shockwave(_host(), _on_floor(head, 0.09), 3.2, SHOCK_YELLOW, 0.36, 0.22)
	_flash(head, SHOCK_YELLOW, 4.5, 9.0)
	_shake(0.75)


func _cue_winded() -> void:
	_set_sap(0.9, 0.4)
	for i in range(2):
		_at(0.05 + 0.6 * float(i), func() -> void:
			for seg in SEGMENTS:
				CentipedeFx.burst(_host(), _bone(seg) + Vector3(0, 0.5, 0), CentipedeFx.PUFF, STEAM, 2, 3.2, 0.7, 0.75, -2.0)
		)


func _cue_stagger() -> void:
	_set_sap(0.4, 0.25)
	CentipedeFx.shockwave(_host(), _on_floor(_boss.global_position, 0.08), 3.6, SHOCK_YELLOW, 0.4, 0.2)
	_flash(_boss.global_position + Vector3(0, 1.5, 0), SHOCK_YELLOW, 3.5, 7.0)
	_at(0.32, func() -> void:
		CentipedeFx.dust_ring(_host(), _on_floor(_boss.global_position, 0.2), 1.6, DUST, 18, 3.5)
		_shake(0.45)
	)


func _on_damaged(_amount: float, hit_data: HitData) -> void:
	if _boss.health.is_dead:
		return
	var source := hit_data.source as Node3D if hit_data != null and is_instance_valid(hit_data.source) else null
	var at := _boss.global_position + Vector3(0, 0.95, 0)
	if source != null:
		var to_source := source.global_position - _boss.global_position
		to_source.y = 0.0
		at += to_source.limit_length(1.3)
	var heavy := hit_data != null and hit_data.is_heavy()
	if _state == &"CoilShield_Guard":
		CentipedeFx.tween_param(create_tween(), _shield_material, &"hit", 1.0, 0.0, 0.25)
		CentipedeFx.burst(_host(), at, CentipedeFx.SPARK, Color("#99FFE6"), 8, 6.0, 0.25, 0.3, 8.0)
		return
	CentipedeFx.burst(_host(), at, CentipedeFx.SPARK, AMBER, 12 if heavy else 6, 7.0, 0.26, 0.34, 12.0)
	CentipedeFx.burst(_host(), at, CentipedeFx.DROP, MINT, 8 if heavy else 3, 5.0, 0.55, 0.22, 14.0)


# --- Death & liberation -----------------------------------------------------

func _cue_death() -> void:
	_set_sap(0.2, 0.1)
	CentipedeFx.shockwave(_host(), _on_floor(_boss.global_position, 0.09), 5.5, AMBER, 0.6, 0.2)
	_shake(0.7)
	# Domino short-circuit from tail to head.
	for i in range(SEGMENTS.size()):
		var seg := SEGMENTS[SEGMENTS.size() - 1 - i]
		var color := SHOCK_BLUE if i % 2 == 0 else AMBER
		_at(0.06 + 0.11 * float(i), func() -> void:
			var at := _bone(seg) + Vector3(0, 0.45, 0)
			CentipedeFx.burst(_host(), at, CentipedeFx.SPARK, color, 10, 7.0, 0.35, 0.4, 13.0)
			CentipedeFx.burst(_host(), at, CentipedeFx.PUFF, Color(0.30, 0.34, 0.35, 0.85), 3, 2.0, 0.7, 0.8, -1.5)
			_flash(at + Vector3.UP * 0.5, color, 2.6, 12.0)
			_shake(0.12)
		)
	_at(1.0, func() -> void:
		var core := _bone("Seg_03_PlantCore") + Vector3(0, 0.6, 0)
		CentipedeFx.burst(_host(), core, CentipedeFx.PETAL, Color("#6BE58A"), 22, 3.2, 2.2, 0.28, -0.8)
		CentipedeFx.burst(_host(), core, CentipedeFx.PETAL, Color("#FFF1C0"), 14, 2.6, 2.4, 0.24, -0.9)
		CentipedeFx.shockwave(_host(), _on_floor(core, 0.09), 4.0, Color("#4DFF8A"), 0.8, 0.16)
		_flash(core, Color("#8CFFB0"), 4.0, 2.4)
	)
	_at(1.15, _send_spirit_to_pedestal)


## The freed plant's spirit arcs from the casket to the pedestal, landing as the arena blooms.
func _send_spirit_to_pedestal() -> void:
	var host := _host()
	var pedestal := host.find_child("Bloom_Plant", true, false) as Node3D
	if pedestal == null:
		return
	var from := _bone("Seg_03_PlantCore") + Vector3(0, 0.8, 0)
	var to := pedestal.global_position + Vector3(0, 0.4, 0)
	var spirit := CentipedeFx.make_particles(CentipedeFx.GLOW, Color("#8CFFB0"), 26, 0.5, 0.5, 0.8, -0.4)
	spirit.explosiveness = 0.0
	spirit.local_coords = false
	host.add_child(spirit)
	spirit.global_position = from
	spirit.emitting = true
	var duration := maxf(_data.death_liberation_duration - 1.15, 0.2)
	var tw := spirit.create_tween()
	tw.tween_method(func(f: float) -> void:
		spirit.global_position = from.lerp(to, f) + Vector3(0, sin(f * PI) * 2.6, 0)
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void: spirit.emitting = false)
	tw.tween_interval(0.8)
	tw.tween_callback(spirit.queue_free)


# --- Helpers ----------------------------------------------------------------

func _clear_warning() -> void:
	if is_instance_valid(_warning):
		_warning.queue_free()
	_warning = null


func _random_arc() -> void:
	var i := randi_range(0, SEGMENTS.size() - 2)
	var up := Vector3(0, 0.55, 0)
	CentipedeFx.arc(_host(), _bone(SEGMENTS[i]) + up, _bone(SEGMENTS[i + 1]) + up, SHOCK_BLUE if randf() > 0.4 else SHOCK_YELLOW, 0.06)


func _host() -> Node:
	return _boss.get_parent()


func _set_sap(speed: float, energy: float) -> void:
	_spine_material.set_shader_parameter(&"speed", speed)
	_spine_material.set_shader_parameter(&"energy", energy)


func _bone_pose(bone_name: String) -> Transform3D:
	if _skeleton == null:
		return _boss.global_transform
	if not _bones.has(bone_name):
		_bones[bone_name] = _skeleton.find_bone(bone_name)
	var idx: int = _bones[bone_name]
	if idx < 0:
		return _boss.global_transform
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(idx)


func _bone(bone_name: String) -> Vector3:
	return _bone_pose(bone_name).origin


func _bone_basis(bone_name: String) -> Basis:
	return _bone_pose(bone_name).basis.orthonormalized()


func _on_floor(p: Vector3, height: float) -> Vector3:
	return Vector3(p.x, height, p.z)


func _flash(at: Vector3, color: Color, energy: float, decay: float) -> void:
	_flash_light.global_position = at
	_flash_light.light_color = color
	_flash_light.light_energy = energy
	_flash_decay = decay
	_flash_light.visible = true


func _shake(amount: float) -> void:
	if not is_inside_tree():
		return
	var cam := get_tree().get_first_node_in_group(&"main_camera")
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)
