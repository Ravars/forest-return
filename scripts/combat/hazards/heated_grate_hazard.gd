class_name HeatedGrateHazard
extends Node3D
## Phase 2 heated floor vent hazard controller attached to room_boss_harvester's HeatedGrate tiles.
## Cycles: IDLE -> WARNING (#FF4D00 telegraph) -> ERUPTING (active Hitbox3D) -> IDLE.

enum Phase {
	IDLE,
	WARNING,
	ERUPTING,
}

const GRATE_SHADER := preload("res://assets/vfx/harvester/shaders/hv_grate.gdshader")

signal phase_changed(new_phase: Phase)

@export var grate_size: Vector3 = Vector3(3.6, 1.2, 3.6)

var enabled: bool = false
var current_phase: Phase = Phase.IDLE

var _cooldown_duration: float = 2.8
var _warn_duration: float = 0.90
var _active_duration: float = 1.30
var _damage: float = 12.0
var _owner_entity: Node = null
var _timer: float = 0.0

var _hitbox: Hitbox3D = null
var _glow_mesh: MeshInstance3D = null
var _glow_material: ShaderMaterial = null
var _flames: CPUParticles3D = null
var _embers: CPUParticles3D = null
var _warn_tween: Tween = null
var _hit_player_this_eruption: bool = false


func _ready() -> void:
	_build_hitbox()
	_build_glow_visual()
	set_enabled(false)


func configure(
	p_cooldown: float,
	p_warn: float,
	p_active: float,
	p_damage: float,
	p_owner: Node,
	initial_delay: float = 0.0
) -> void:
	_cooldown_duration = maxf(p_cooldown, 0.4)
	_warn_duration = maxf(p_warn, 0.2)
	_active_duration = maxf(p_active, 0.2)
	_damage = maxf(p_damage, 1.0)
	_owner_entity = p_owner
	if _hitbox != null:
		_hitbox.owner_entity = _owner_entity
	_timer = maxf(initial_delay, 0.0)


func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		_set_phase(Phase.IDLE)
		if _glow_mesh != null:
			_glow_mesh.visible = false


func _physics_process(delta: float) -> void:
	if not enabled:
		return

	if current_phase == Phase.ERUPTING and not _hit_player_this_eruption:
		_check_standing_player_hit()

	_timer -= delta
	if _timer > 0.0:
		return

	match current_phase:
		Phase.IDLE:
			_set_phase(Phase.WARNING)
			_timer = _warn_duration
		Phase.WARNING:
			_set_phase(Phase.ERUPTING)
			_timer = _active_duration
		Phase.ERUPTING:
			_set_phase(Phase.IDLE)
			_timer = _cooldown_duration


func _set_phase(new_phase: Phase) -> void:
	current_phase = new_phase
	_hit_player_this_eruption = false
	if _hitbox != null:
		if new_phase == Phase.ERUPTING:
			var hit_data := HitData.create(_damage, HitData.HitStrength.MID, 6.0, Vector3.ZERO, _owner_entity)
			_hitbox.activate(hit_data)
			_check_standing_player_hit()
		else:
			_hitbox.deactivate()

	if _glow_mesh != null:
		_glow_mesh.visible = new_phase != Phase.IDLE
		_flames.emitting = new_phase == Phase.ERUPTING
		_embers.emitting = new_phase == Phase.WARNING
		_glow_material.set_shader_parameter(&"active", 1.0)
		_glow_material.set_shader_parameter(&"erupt", 1.0 if new_phase == Phase.ERUPTING else 0.0)
		if _warn_tween != null:
			_warn_tween.kill()
		if new_phase == Phase.WARNING:
			_warn_tween = create_tween()
			CentipedeFx.tween_param(_warn_tween, _glow_material, &"warn", 0.0, 1.0, _warn_duration)
		elif new_phase == Phase.ERUPTING and is_inside_tree():
			CentipedeFx.burst(self, global_position + Vector3(0.0, 0.3, 0.0), CentipedeFx.SPARK, HarvesterFx.HOT, 10, 7.0, 0.4, 0.34, 12.0)

	phase_changed.emit(new_phase)


func _check_standing_player_hit() -> void:
	if _hit_player_this_eruption or get_tree() == null:
		return
	var half_x := grate_size.x * 0.5
	var half_z := grate_size.z * 0.5
	for node in get_tree().get_nodes_in_group(&"player"):
		if not (node is Node3D):
			continue
		var p := node as Node3D
		var local_delta := p.global_position - global_position
		if absf(local_delta.x) <= half_x and absf(local_delta.z) <= half_z and local_delta.y >= -0.2 and local_delta.y <= grate_size.y + 0.5:
			var hurtbox := p.get_node_or_null("Hurtbox3D") as Hurtbox3D
			if hurtbox != null and not hurtbox.invulnerable:
				var push_dir := Vector3(local_delta.x, 0.0, local_delta.z)
				push_dir = push_dir.normalized() if push_dir.length_squared() > 0.001 else Vector3.BACK
				var hd := HitData.create(_damage, HitData.HitStrength.MID, 6.0, push_dir, _owner_entity)
				if hurtbox.receive_hit(hd):
					_hit_player_this_eruption = true
					if _hitbox != null:
						_hitbox.deactivate()
					return


func _build_hitbox() -> void:
	_hitbox = Hitbox3D.new()
	_hitbox.name = "GrateHitbox3D"
	_hitbox.collision_layer = 32
	_hitbox.collision_mask = 16
	_hitbox.monitoring = false
	_hitbox.monitorable = false
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = grate_size
	col.shape = box
	col.position = Vector3(0.0, grate_size.y * 0.5, 0.0)
	_hitbox.add_child(col)
	_hitbox.hit_landed.connect(func(_hb: Hurtbox3D, _hd: HitData) -> void:
		_hit_player_this_eruption = true
	)
	add_child(_hitbox)


func _build_glow_visual() -> void:
	_glow_mesh = MeshInstance3D.new()
	_glow_mesh.name = "HeatGlowOverlay"
	_glow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(grate_size.x, grate_size.z)
	_glow_material = ShaderMaterial.new()
	_glow_material.shader = GRATE_SHADER
	_glow_mesh.mesh = mesh
	_glow_mesh.material_override = _glow_material
	_glow_mesh.position = Vector3(0.0, 0.06, 0.0)
	_flames = _build_emitter(CentipedeFx.PUFF, HarvesterFx.FIRE, 26, 4.2, 0.5, 0.95)
	_embers = _build_emitter(CentipedeFx.PUFF, HarvesterFx.SMOKE, 8, 1.2, 0.7, 0.6)
	_glow_mesh.visible = false
	add_child(_glow_mesh)


func _build_emitter(tex: Texture2D, color: Color, amount: int, speed: float, life: float, size: float) -> CPUParticles3D:
	var p := CentipedeFx.make_particles(tex, color, amount, speed, life, size, -2.0)
	p.explosiveness = 0.0
	p.spread = 8.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(grate_size.x * 0.42, 0.05, grate_size.z * 0.42)
	p.position = Vector3(0.0, 0.15, 0.0)
	add_child(p)
	return p
