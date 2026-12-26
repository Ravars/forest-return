class_name TankAuraController
extends Node3D
## Living light on the Tank: chest runes, sap cracks and eyes react to charge, hits, low health
## and death. Also owns the charge ring, the motes around the maul head and footfall dust.

const RING_SHADER := preload("res://assets/vfx/tank/shaders/fx_charge_ring.gdshader")
const HAMMER_BONE := "Weapon"
const RUNE_IDLE := 1.0
const RUNE_FULL_CHARGE := 6.0
const LOW_HEALTH_RATIO := 0.3

## Form look: where the weapon glows and which colours the lights use.
var tip_offset := Vector3(0.0, 0.86, 0.0)
var charge_color := TankFx.CYAN
var accent_color := TankFx.EMERALD
var step_color := TankFx.LEAF

var _player: PlayerBase = null
var _materials: Dictionary = {}
var _skeleton: Skeleton3D = null
var _head: BoneAttachment3D = null
var _motes: CPUParticles3D = null
var _counter_motes: CPUParticles3D = null
var _ring: MeshInstance3D = null
var _ring_material: ShaderMaterial = null
var _charge: float = 0.0
var _flash: float = 0.0
var _life: float = 1.0
var _ready_left: float = 0.0
var _last_step: int = -1


func setup(player: PlayerBase) -> void:
	_player = player
	var skeletons := player.visuals.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		_skeleton = skeletons[0] as Skeleton3D
	_claim_glow_materials()
	_build_hammer_motes()
	_build_ring()
	player.charge_progress_changed.connect(_on_charge_changed)
	player.state_machine.state_changed.connect(_on_state_changed)
	if player.state_machine.get_current_state_name() == &"Rebirth_Rise":
		_life = 0.0


## Brief surge of every rune, e.g. when a slam lands.
func flash(amount: float) -> void:
	_flash = maxf(_flash, amount)


func hammer_position() -> Vector3:
	return _head.to_global(tip_offset) if _head != null else _player.global_position + Vector3.UP


func _process(delta: float) -> void:
	if _player == null:
		return
	var state := _player.state_machine.get_current_state_name()
	var alive := state != &"Death_Collapse"
	if state == &"Rebirth_Rise":
		_life = move_toward(_life, 1.0, delta / maxf(_player.stats.rebirth_duration * 0.7, 0.1))
	else:
		_life = move_toward(_life, 1.0 if alive else 0.0, delta * (4.0 if alive else 1.6))
	_flash = move_toward(_flash, 0.0, delta * 14.0)

	var pulse := 0.0
	var health := _player.health
	if alive and health.current_health < health.max_health * LOW_HEALTH_RATIO:
		pulse = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.009)
	var charge := lerpf(RUNE_IDLE, RUNE_FULL_CHARGE, _charge * _charge)
	_set_glow(&"rune", (charge + _flash) * _life * (1.0 - pulse * 0.75))
	_set_glow(&"sap", (1.0 + _charge * 2.5 + _flash * 0.6) * _life * (1.0 - pulse * 0.75))
	_set_glow(&"eye", (1.6 + _flash * 0.3) * _life)

	_counter_motes.emitting = alive and _player.has_counter_ready()
	if _ready_left > 0.0:
		_ready_left = maxf(_ready_left - delta, 0.0)
		_ring_material.set_shader_parameter(&"ready", _ready_left / maxf(_player.stats.perfect_release_window, 0.01))
	if state == &"Move_Run":
		_update_footfalls()
	else:
		_last_step = -1


func _on_charge_changed(ratio: float) -> void:
	if ratio >= 0.999 and _charge < 0.999:
		_ready_left = _player.stats.perfect_release_window
		flash(6.0)
		var at := hammer_position()
		var host := _player.get_parent()
		CentipedeFx.burst(host, at, CentipedeFx.STAR, Color.WHITE, 1, 0.0, 0.16, 2.6, 0.0)
		CentipedeFx.burst(host, at, CentipedeFx.SPARK, charge_color, 14, 8.0, 0.3, 0.36, 3.0, Vector3.UP, 180.0)
	_charge = ratio
	_ring.visible = ratio > 0.01
	_ring_material.set_shader_parameter(&"fill", ratio)
	if ratio <= 0.01:
		_ready_left = 0.0
		_ring_material.set_shader_parameter(&"ready", 0.0)
	_motes.emitting = ratio > 0.05
	_motes.speed_scale = lerpf(0.8, 1.8, ratio)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	if to == &"Rebirth_Rise":
		_life = 0.0


func _set_glow(key: StringName, energy: float) -> void:
	for mat: StandardMaterial3D in _materials.get(key, []):
		mat.emission_energy_multiplier = energy
		mat.albedo_color = Color.BLACK.lerp(mat.emission, 0.15 + 0.15 * minf(energy, 1.0))


## Each player needs private copies, otherwise co-op partners would light up together.
func _claim_glow_materials() -> void:
	for node in _player.visuals.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in range(mi.mesh.get_surface_count()):
			var source := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if source == null:
				continue
			var key := &""
			if source.resource_name.contains("RuneGlow"):
				key = &"rune"
			elif source.resource_name.contains("SapGlow"):
				key = &"sap"
			elif source.resource_name.contains("EyeGlow"):
				key = &"eye"
			if key.is_empty():
				continue
			var copy := source.duplicate() as StandardMaterial3D
			mi.set_surface_override_material(i, copy)
			if not _materials.has(key):
				_materials[key] = []
			_materials[key].append(copy)


func _build_hammer_motes() -> void:
	if _skeleton != null and _skeleton.find_bone(HAMMER_BONE) >= 0:
		_head = BoneAttachment3D.new()
		_head.bone_name = HAMMER_BONE
		_skeleton.add_child(_head)
	_motes = _make_motes(charge_color, 16)
	_counter_motes = _make_motes(accent_color, 10)


func _make_motes(color: Color, amount: int) -> CPUParticles3D:
	var p := CentipedeFx.make_particles(CentipedeFx.GLOW, color, amount, 0.8, 0.5, 0.26, -3.0)
	p.explosiveness = 0.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.5
	p.local_coords = false
	if _head != null:
		_head.add_child(p)
		p.position = tip_offset
	else:
		add_child(p)
	return p


func _build_ring() -> void:
	_ring = CentipedeFx.ground_quad(self, _player.global_position + Vector3(0.0, 0.05, 0.0), 1.5, RING_SHADER)
	_ring_material = _ring.material_override as ShaderMaterial
	_ring_material.set_shader_parameter(&"color", charge_color)
	_ring_material.set_shader_parameter(&"sap", accent_color)
	_ring.visible = false


## Dust and a few leaves exactly when a foot plants in the run cycle.
func _update_footfalls() -> void:
	var anim := _player.anim_controller._player
	if anim == null or not anim.is_playing() or anim.current_animation_length <= 0.0:
		return
	var step := int(anim.current_animation_position / anim.current_animation_length * 2.0) % 2
	if step == _last_step:
		return
	_last_step = step
	var side := -0.2 if step == 0 else 0.2
	var at := _player.to_global(Vector3(side, 0.08, -0.25))
	var host := _player.get_parent()
	CentipedeFx.burst(host, at, CentipedeFx.PUFF, TankFx.DUST, 3, 1.4, 0.36, 0.42, -0.5)
	if randf() < 0.5:
		CentipedeFx.burst(host, at, CentipedeFx.PETAL, step_color, 2, 2.2, 0.6, 0.15, 5.0)
