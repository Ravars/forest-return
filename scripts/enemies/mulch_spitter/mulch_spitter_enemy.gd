class_name MulchSpitterEnemy
extends EnemyBase
## 03 — The Mulch-Spitter (Ranged / Area Denial).
## Thin scene coordinator wiring LobAttackData, predictive landing reticle,
## 50% HP glass-dome shatter state change, MulchSpitterVfx and MulchSpitterAIController.

signal dome_broken
signal projectile_launched(projectile: SludgeGlobProjectile)

@export var lob_attack: MulchSpitterAttackData
@export var free_on_death: bool = false

@onready var ai: MulchSpitterAIController = $MulchSpitterAIController
@onready var lob_muzzle: Marker3D = $LobMuzzle
@onready var landing_reticle: MeshInstance3D = $LandingReticle

var is_dome_broken: bool = false
var _last_drip: Vector3 = Vector3.ZERO
var _glass_dome_node: Node3D = null
var _dome_crack_node: Node3D = null
var _last_target_pos: Vector3 = Vector3.ZERO
var _has_last_target_pos: bool = false
var _estimated_target_velocity: Vector3 = Vector3.ZERO


func _on_enemy_ready() -> void:
	if lob_attack == null:
		lob_attack = MulchSpitterAttackData.new()

	health.threshold_ratios = [lob_attack.dome_break_hp_ratio]
	health.initialize(stats.max_health)
	if not health.threshold_crossed.is_connected(_on_health_threshold_crossed):
		health.threshold_crossed.connect(_on_health_threshold_crossed)

	if model_root != null:
		_glass_dome_node = model_root.find_child("MulchSpitter_GlassDome", true, false) as Node3D
		_dome_crack_node = model_root.find_child("MulchSpitter_DomeCrack", true, false) as Node3D

	if landing_reticle != null:
		landing_reticle.top_level = true
		landing_reticle.visible = false

	ai.setup(self)
	var vfx := MulchSpitterVfx.new()
	vfx.name = "MulchSpitterVfx"
	add_child(vfx)
	vfx.setup(self)


func _physics_process(delta: float) -> void:
	_update_target_velocity_estimate(delta)
	super._physics_process(delta)


func get_estimated_target_velocity() -> Vector3:
	return _estimated_target_velocity


func show_landing_reticle(world_position: Vector3) -> void:
	if landing_reticle == null:
		return
	var r := lob_attack.puddle_radius if lob_attack != null else 2.0
	landing_reticle.scale = Vector3(r, 1.0, r)
	landing_reticle.global_position = Vector3(world_position.x, world_position.y + 0.04, world_position.z)
	landing_reticle.visible = true


func hide_landing_reticle() -> void:
	if landing_reticle != null:
		landing_reticle.visible = false


func shatter_dome() -> void:
	if is_dome_broken:
		return
	is_dome_broken = true
	if _glass_dome_node != null:
		_glass_dome_node.visible = false
	if _dome_crack_node != null:
		_dome_crack_node.visible = false
	dome_broken.emit()
	emit_vfx_event(&"dome_shatter", {
		"glass_color": Color.WHITE,
		"moss_color": Color.html("#8BD42A"),
	})


func trigger_dome_break_stagger(hit_data: HitData = null) -> void:
	if is_dome_broken or health.is_dead:
		return
	shatter_dome()
	hide_landing_reticle()
	state_machine.transition_to(&"DomeBreak_Stagger", {"hit_data": hit_data}, true)


## Its broken dome leaks: call while it moves.
func leak_trail() -> void:
	if global_position.distance_to(_last_drip) < lob_attack.drip_spacing:
		return
	_last_drip = global_position
	AcidMossPuddle.spawn(get_parent(), global_position, lob_attack, lob_attack.drip_radius, lob_attack.drip_duration, false, true)


func spawn_sludge_projectile(target_pos: Vector3, small: bool = false) -> SludgeGlobProjectile:
	if lob_attack == null or lob_attack.projectile_scene == null or get_parent() == null:
		return null
	var proj := lob_attack.projectile_scene.instantiate() as SludgeGlobProjectile
	if proj == null:
		return null
	get_parent().add_child(proj)
	var start_pos := lob_muzzle.global_position if lob_muzzle != null else (global_position + Vector3(0.0, 0.9, 0.0))
	proj.launch(start_pos, target_pos, lob_attack, self, small)
	projectile_launched.emit(proj)
	return proj


func _on_health_threshold_crossed(_ratio: float) -> void:
	if not is_dome_broken and not health.is_dead:
		trigger_dome_break_stagger(null)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)


func _update_target_velocity_estimate(delta: float) -> void:
	if not sensor.has_valid_target() or delta <= 0.0:
		_has_last_target_pos = false
		_estimated_target_velocity = Vector3.ZERO
		return
	var current_pos := sensor.target.global_position
	if _has_last_target_pos:
		var vel := (current_pos - _last_target_pos) / delta
		vel.y = 0.0
		_estimated_target_velocity = vel
	_last_target_pos = current_pos
	_has_last_target_pos = true
