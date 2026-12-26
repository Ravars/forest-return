class_name SovereignVfxController
extends Node3D
## Every effect of B3 — The Sovereign Glasshouse: its light, the sunburst floor, the dome breaking and the bloom.
## Colours keep the game's code: amber turning crimson is danger to the player, gold is the player's doing.

const SUNBURST_SHADER := preload("res://assets/vfx/sovereign/shaders/fx_sunburst.gdshader")
const GLASS_SHADER := preload("res://assets/vfx/sovereign/shaders/fx_dome_glass.gdshader")
const HATCH_SHADER := preload("res://assets/vfx/sovereign/shaders/fx_hatch_cracks.gdshader")
const SHELL_SHADER := preload("res://assets/vfx/enemies/shaders/fx_scarab_shell.gdshader")
const MINT := Color("#4DFFBE")
const GOLD := Color("#FFE066")
const MAGENTA := Color("#E61C63")
const SAP := Color("#7CF03A")
const GLASS := Color(0.80, 1.0, 0.93, 0.95)
const DUST := Color(0.80, 0.80, 0.74, 0.85)
const SUNBURST_RADIUS := 14.5
const SLOW_MOTION_SCALE := 0.3
const SLOW_MOTION_SECONDS := 0.8

var _boss: SovereignGlasshouseBoss = null
var _painter: LightPainter = null
var _fan: SweepFan = null
var _sunburst: MeshInstance3D = null
var _sunburst_material: ShaderMaterial = null
var _flash: float = 0.0
var _warning: Node3D = null
var _glass_material: ShaderMaterial = null
var _shell_materials: Array[ShaderMaterial] = []
var _meshes: Dictionary[StringName, MeshInstance3D] = {}
var _drip: CPUParticles3D = null
var _steam: CPUParticles3D = null
var _slow_until: int = 0


func setup(boss: SovereignGlasshouseBoss) -> void:
	_boss = boss
	for node in boss.model_root.find_children("Sov_*", "MeshInstance3D", true, false):
		_meshes[StringName(node.name)] = node as MeshInstance3D
	for hidden: StringName in [&"Sov_Broken", &"Sov_Vines", &"Sov_Bloom"]:
		_show(hidden, false)
	_glass_material = ShaderMaterial.new()
	_glass_material.shader = GLASS_SHADER
	if _meshes.has(&"Sov_Glass"):
		_meshes[&"Sov_Glass"].material_override = _glass_material
	for unlit: StringName in [&"Sov_Glass", &"Sov_Water", &"Sov_Eye", &"Sov_Garden"]:
		if _meshes.has(unlit):
			_meshes[unlit].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in SovereignGlasshouseBoss.SHIELD_COUNT:
		var shell := ShaderMaterial.new()
		shell.shader = SHELL_SHADER
		_shell_materials.append(shell)
		var mesh := _meshes.get(StringName("Sov_Shield%d" % i)) as MeshInstance3D
		if mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var mat := mesh.mesh.surface_get_material(surface)
			if mat != null and mat.resource_name.contains("BeetleShell"):
				mesh.set_surface_override_material(surface, shell)

	_painter = LightPainter.new()
	add_child(_painter)
	_fan = SweepFan.new()
	_fan.rays = 52
	add_child(_fan)
	_sunburst = CentipedeFx.ground_quad(self, Vector3.ZERO, SUNBURST_RADIUS, SUNBURST_SHADER)
	_sunburst.top_level = true
	_sunburst.visible = false
	_sunburst_material = _sunburst.material_override as ShaderMaterial
	_sunburst_material.set_shader_parameter(&"half_angle", deg_to_rad(boss.boss_data.shade_half_angle_degrees))
	_sunburst_material.set_shader_parameter(&"inner", 2.0 / SUNBURST_RADIUS)

	_drip = _make_stream(CentipedeFx.DROP, SAP, 12, 2.2, 0.9, 0.24, 9.0, 3.4)
	_steam = _make_stream(CentipedeFx.PUFF, Color(0.92, 1.0, 0.95, 0.7), 12, 3.4, 0.9, 0.8, -1.5, 1.9)

	boss.state_machine.state_changed.connect(_on_state_changed)
	boss.shield_damaged.connect(_on_shield_damaged)
	boss.shield_broken.connect(_on_shield_broken)
	boss.root_torn.connect(_on_root_torn)
	boss.slammed.connect(_on_slammed)


func _make_stream(tex: Texture2D, color: Color, amount: int, speed: float, life: float, size: float, gravity: float, height: float) -> CPUParticles3D:
	var stream := CentipedeFx.make_particles(tex, color, amount, speed, life, size, gravity)
	stream.explosiveness = 0.0
	stream.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	stream.emission_ring_axis = Vector3.UP
	stream.emission_ring_height = 0.2
	stream.emission_ring_radius = 1.7
	stream.emission_ring_inner_radius = 1.4
	stream.position.y = height
	add_child(stream)
	return stream


func _process(delta: float) -> void:
	if _slow_until > 0 and Time.get_ticks_msec() >= _slow_until:
		_end_slow_motion()
	_flash = maxf(_flash - delta * 3.2, 0.0)
	if _sunburst != null and _sunburst.visible:
		_sunburst_material.set_shader_parameter(&"flash", _flash)


func _exit_tree() -> void:
	if _slow_until > 0:
		_end_slow_motion()


# --- Light ------------------------------------------------------------------

func show_sweep_warning(forward: Vector3, start_angle: float, progress: float) -> void:
	var t := clampf(progress, 0.0, 1.0)
	var color := LightPainter.COLOR_WARN.lerp(LightPainter.COLOR_HOT, smoothstep(0.55, 0.9, t))
	_fan.show_fan(_boss, _boss.get_light_origin(forward) - forward * SovereignGlasshouseBoss.LIGHT_START, forward, start_angle, -start_angle, SovereignGlasshouseBoss.LIGHT_REACH, t, smoothstep(0.7, 1.0, t), color)
	var aim: Array[Vector3] = [forward.rotated(Vector3.UP, start_angle)]
	_painter.paint(_boss.trace_light(aim), _boss.global_position.y, color, _boss.boss_data.beam_half_width, t, 0.0)


func set_sweep_head(t: float) -> void:
	_fan.set_head(t)


func warn_beams(stretches: Array[GlassLight.Stretch], half_width: float, progress: float) -> void:
	var t := clampf(progress, 0.0, 1.0)
	_painter.paint(stretches, _boss.global_position.y, LightPainter.COLOR_WARN.lerp(LightPainter.COLOR_HOT, smoothstep(0.5, 0.9, t)), half_width, t, 0.0)


func show_beams(stretches: Array[GlassLight.Stretch], half_width: float) -> void:
	_painter.paint(stretches, _boss.global_position.y, LightPainter.COLOR_HOT, half_width, 1.0, 1.0)
	if Engine.get_physics_frames() % 4 == 0 and not stretches.is_empty():
		var end := stretches[Engine.get_physics_frames() / 4 % stretches.size()].get_end()
		CentipedeFx.burst(_boss.get_parent(), end, CentipedeFx.SPARK, GOLD, 3, 5.0, 0.3, 0.2, 9.0)
		_shake(0.03)


## Short fans ahead of the rotor arms, showing which way they will turn.
func show_turn_arrow(side: float) -> void:
	var forward := _boss.movement.get_forward()
	_fan.show_fan(_boss, _boss.global_position + Vector3(0.0, SovereignGlasshouseBoss.LIGHT_HEIGHT, 0.0), forward, 0.0, side * 1.6, 5.0, 0.4, 0.0, LightPainter.COLOR_WARN)


func clear_light() -> void:
	_painter.clear()
	_fan.clear()


# --- Sunburst ---------------------------------------------------------------

func show_sunburst(progress: float) -> void:
	_sunburst.visible = true
	_sunburst.global_transform = Transform3D(Basis.IDENTITY, _boss.global_position + Vector3(0.0, 0.085, 0.0))
	_sunburst_material.set_shader_parameter(&"progress", progress)
	for i in SovereignGlasshouseBoss.SHIELD_COUNT:
		var out := _boss.get_shield_direction(i) if _boss.is_shield_intact(i) else Vector3.ZERO
		_sunburst_material.set_shader_parameter(StringName("shade%d" % i), Vector2(out.x, out.z))


func flash_sunburst() -> void:
	_flash = 1.0
	_shake(0.22)
	CentipedeFx.shockwave(_boss.get_parent(), _boss.global_position + Vector3(0.0, 3.0, 0.0), 4.0, GOLD, 0.3)


func clear_sunburst() -> void:
	_sunburst.visible = false


# --- Attacks ----------------------------------------------------------------

func warn_disc(at: Vector3, radius: float, duration: float) -> void:
	clear_warning()
	_warning = CentipedeFx.telegraph(_boss.get_parent(), Vector3(at.x, at.y + 0.075, at.z), radius, duration, LightPainter.COLOR_HOT)


func clear_warning() -> void:
	if is_instance_valid(_warning):
		_warning.queue_free()
	_warning = null


func _on_slammed() -> void:
	clear_warning()
	var at := _boss.global_position
	CentipedeFx.dust_ring(_boss.get_parent(), at + Vector3(0.0, 0.2, 0.0), 2.6, DUST, 18, 6.0, 1.2, 0.7)
	CentipedeFx.shockwave(_boss.get_parent(), at + Vector3(0.0, 0.1, 0.0), _boss.boss_data.slam_radius, LightPainter.COLOR_WARN, 0.4)
	_shake(0.5)


func squirt() -> void:
	CentipedeFx.burst(_boss.get_parent(), _boss.global_position + Vector3(0.0, 4.6, 0.0), CentipedeFx.DROP, SAP, 12, 8.0, 0.7, 0.32, 14.0, Vector3.UP, 28.0)
	_shake(0.12)


func stamp() -> void:
	CentipedeFx.dust_ring(_boss.get_parent(), _boss.global_position + Vector3(0.0, 0.2, 0.0), 2.4, DUST, 12, 3.5, 0.9, 0.6)
	CentipedeFx.shockwave(_boss.get_parent(), _boss.global_position + Vector3(0.0, 0.1, 0.0), 8.5, MAGENTA, 0.55, 0.12)
	_shake(0.3)


# --- Shields & roots --------------------------------------------------------

func _on_shield_damaged(index: int, ratio: float) -> void:
	var mat := _shell_materials[index]
	mat.set_shader_parameter(&"dull", 1.0 - ratio)
	CentipedeFx.tween_param(create_tween(), mat, &"turned", 1.0, 0.0, 0.25)
	var at := _boss.get_bone_position("Shield%d" % index) + Vector3(0.0, 0.8, 0.0) + _boss.get_shield_direction(index) * 0.4
	CentipedeFx.burst(_boss.get_parent(), at, CentipedeFx.SPARK, GOLD, 6, 6.0, 0.3, 0.25, 9.0)


func _on_shield_broken(index: int) -> void:
	_show(StringName("Sov_Shield%d" % index), false)
	var at := _boss.get_bone_position("Shield%d" % index) + Vector3(0.0, 0.8, 0.0)
	CentipedeFx.burst(_boss.get_parent(), at, CentipedeFx.SHARD, Color("#1FB07A"), 16, 8.0, 0.8, 0.45, 14.0)
	CentipedeFx.burst(_boss.get_parent(), at, CentipedeFx.STAR, GOLD, 6, 5.0, 0.6, 0.5, 4.0)
	_shake(0.45)


func _on_root_torn(at: Vector3) -> void:
	var host := _boss.get_parent()
	CentipedeFx.burst(host, at + Vector3(0.0, 0.8, 0.0), CentipedeFx.PETAL, MAGENTA, 12, 6.0, 0.8, 0.35, 8.0)
	CentipedeFx.arc(host, at + Vector3(0.0, 0.3, 0.0), _boss.global_position + Vector3(0.0, 0.8, 0.0), GOLD, 0.10, 0.22)
	CentipedeFx.burst(host, _boss.global_position + Vector3(0.0, 1.2, 0.0), CentipedeFx.SPARK, GOLD, 10, 8.0, 0.4, 0.3, 9.0)
	_shake(0.25)


# --- The dome ---------------------------------------------------------------

func crack_dome() -> void:
	CentipedeFx.tween_param(create_tween(), _glass_material, &"cracks", 0.0, 1.0, 0.5)
	CentipedeFx.burst(_boss.get_parent(), _boss.global_position + Vector3(0.0, 3.6, 0.0), CentipedeFx.SHARD, GLASS, 14, 6.0, 0.7, 0.3, 14.0)
	_drip.emitting = true
	stamp()


func shatter_dome() -> void:
	for gone: StringName in [&"Sov_Glass", &"Sov_Water", &"Sov_Ribs"]:
		_show(gone, false)
	_show(&"Sov_Broken", true)
	_show(&"Sov_Vines", true)
	_drip.emitting = false
	var host := _boss.get_parent()
	var at := _boss.global_position + Vector3(0.0, 3.2, 0.0)
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, GLASS, 40, 13.0, 1.3, 0.55, 13.0, Vector3.UP, 85.0)
	CentipedeFx.burst(host, at, CentipedeFx.SHARD, GOLD, 14, 9.0, 1.1, 0.4, 13.0)
	CentipedeFx.burst(host, at, CentipedeFx.DROP, MINT, 20, 9.0, 0.9, 0.4, 14.0)
	CentipedeFx.shockwave(host, _boss.global_position + Vector3(0.0, 0.1, 0.0), 11.0, GOLD, 0.7, 0.15)
	_shake(0.85)
	if DisplayServer.get_name() != "headless":
		TimeScaleCoordinator.request(_slow_motion_key(), SLOW_MOTION_SCALE, 50)
		_slow_until = Time.get_ticks_msec() + int(SLOW_MOTION_SECONDS * 1000.0)


func _slow_motion_key() -> StringName:
	return StringName("sovereign_slow_%d" % get_instance_id())


func _end_slow_motion() -> void:
	_slow_until = 0
	TimeScaleCoordinator.release(_slow_motion_key())


## The liberation: moss and lotuses over the machine, petals over the room, light on the freed seed.
func bloom() -> void:
	for gone: StringName in [&"Sov_Glass", &"Sov_Water", &"Sov_Ribs"]:
		_show(gone, false)
	_show(&"Sov_Broken", true)
	_show(&"Sov_Bloom", true)
	var host := _boss.get_parent()
	var at := _boss.global_position
	CentipedeFx.shockwave(host, at + Vector3(0.0, 0.1, 0.0), 13.0, SAP, 1.4, 0.12)
	CentipedeFx.shockwave(host, at + Vector3(0.0, 0.12, 0.0), 9.0, GOLD, 1.0, 0.12)
	CentipedeFx.burst(host, at + Vector3(0.0, 1.8, 0.0), CentipedeFx.PETAL, Color("#FFE9F0"), 40, 9.0, 2.4, 0.4, 2.2, Vector3.UP, 80.0)
	CentipedeFx.column(host, at, 2.0, 3.4, 9.0, GOLD, 1.0)
	var petals := CentipedeFx.make_particles(CentipedeFx.PETAL, Color("#FFF2F6"), 26, 0.6, 5.0, 0.32, 0.9)
	petals.explosiveness = 0.0
	petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	petals.emission_box_extents = Vector3(11.0, 0.5, 11.0)
	host.add_child(petals)
	petals.global_position = at + Vector3(0.0, 7.0, 0.0)
	petals.emitting = true
	_shake(0.6)


func clear_all() -> void:
	clear_light()
	clear_sunburst()
	clear_warning()
	_drip.emitting = false
	_steam.emitting = false


func _on_state_changed(_from: StringName, to: StringName) -> void:
	_steam.emitting = to == &"Vent_Winded" or to == &"Stagger"
	if to == &"Stagger":
		CentipedeFx.dust_ring(_boss.get_parent(), _boss.global_position + Vector3(0.0, 0.2, 0.0), 2.4, DUST, 12, 4.0, 1.0, 0.6)
		_shake(0.35)


# --- Tendrils (no controller of their own) -----------------------------------

static func crack_hatch(tendril: SovereignTendril, radius: float, duration: float) -> void:
	var quad := CentipedeFx.ground_quad(tendril, tendril.global_position + Vector3(0.0, 0.085, 0.0), radius, HATCH_SHADER)
	CentipedeFx.animate(quad, &"progress", 0.0, 1.0, duration, true)


static func burst_hatch(tendril: SovereignTendril) -> void:
	var host := tendril.get_parent()
	CentipedeFx.dust_ring(host, tendril.global_position + Vector3(0.0, 0.2, 0.0), 0.9, DUST, 10, 3.0, 0.8, 0.5)
	CentipedeFx.burst(host, tendril.global_position + Vector3(0.0, 0.3, 0.0), CentipedeFx.SHARD, Color("#B98A3A"), 8, 8.0, 0.7, 0.35, 16.0, Vector3.UP, 40.0)
	CentipedeFx.shockwave(host, tendril.global_position + Vector3(0.0, 0.09, 0.0), 2.2, MAGENTA, 0.35)


static func bite(tendril: SovereignTendril, at: Vector3) -> void:
	CentipedeFx.dust_ring(tendril.get_parent(), at + Vector3(0.0, 0.15, 0.0), 0.7, DUST, 8, 2.6, 0.7, 0.45)
	CentipedeFx.shockwave(tendril.get_parent(), at + Vector3(0.0, 0.09, 0.0), 1.5, MAGENTA, 0.28)


# --- Helpers ----------------------------------------------------------------

func _show(mesh_name: StringName, shown: bool) -> void:
	if _meshes.has(mesh_name):
		_meshes[mesh_name].visible = shown


func _shake(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group(&"main_camera") if is_inside_tree() else null
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)
