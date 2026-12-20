class_name SapSiphonEnemy
extends EnemyBase
## 07 — The Sap-Siphon (Floor 2 — Support / Buffer).
## Hovering lab drone that tethers frontline allies with a Bio-Mint (#2CF2B3) shield beam,
## flees from the player, cracks its bell-jar at 50% HP, and drops a Healing Mist on death.

signal ally_tether_started(ally: EnemyBase)
signal ally_tether_ended(ally: EnemyBase, broken_violently: bool)
signal glass_cracked
signal healing_mist_spawned(zone: SapHealingMistZone)

const COLOR_BIO_MINT := Color(0.172549, 0.94902, 0.701961, 1.0)
const COLOR_TETHER_CORE := Color(0.301961, 1.0, 0.745098, 0.9)
const COLOR_SHORT_CIRCUIT_YELLOW := Color(1.0, 0.882353, 0.301961, 1.0)
const COLOR_SHORT_CIRCUIT_CYAN := Color(0.25098, 0.768627, 1.0, 1.0)

@export var tether_data: SapSiphonTetherData
@export var free_on_death: bool = false

@onready var ai: SapSiphonAIController = $SapSiphonAIController
@onready var floor_spotlight: MeshInstance3D = $FloorSpotlight

var is_glass_cracked: bool = false
var tethered_ally: EnemyBase = null

var _tether_cooldown_remaining: float = 0.0
var _ally_original_damage_mult: float = 1.0
var _tether_beam_mesh: MeshInstance3D = null
var _ally_shield_ring: MeshInstance3D = null
var _mist_spawned: bool = false


func _on_enemy_ready() -> void:
	if tether_data == null:
		tether_data = SapSiphonTetherData.new()

	movement.set_use_gravity(false)
	health.threshold_ratios = [0.5]
	if not health.threshold_crossed.is_connected(_on_health_threshold_crossed):
		health.threshold_crossed.connect(_on_health_threshold_crossed)

	ai.setup(self)
	_setup_tether_beam_visual()


func _exit_tree() -> void:
	release_ally_tether(false)


func _process(delta: float) -> void:
	super._process(delta)
	if _tether_cooldown_remaining > 0.0:
		_tether_cooldown_remaining = maxf(_tether_cooldown_remaining - delta, 0.0)
	_update_tether_beam_visual()


func is_tether_ready() -> bool:
	return _tether_cooldown_remaining <= 0.0 and _state_delay_remaining <= 0.0


func start_tether_cooldown() -> void:
	_tether_cooldown_remaining = tether_data.tether_cooldown if tether_data != null else 1.8
	start_state_delay()


func clear_tether_cooldown() -> void:
	_tether_cooldown_remaining = 0.0
	_state_delay_remaining = 0.0


func get_speed_multiplier() -> float:
	return tether_data.cracked_speed_multiplier if is_glass_cracked else 1.0


func get_active_shield_multiplier() -> float:
	if tether_data == null:
		return 0.6
	return tether_data.cracked_ally_damage_multiplier if is_glass_cracked else tether_data.ally_damage_multiplier


func attach_ally_tether(ally: EnemyBase) -> bool:
	if ally == null or not is_instance_valid(ally) or ally == self or ally.health == null or ally.health.is_dead:
		return false
	release_ally_tether(false)

	tethered_ally = ally
	_ally_original_damage_mult = ally.health.damage_multiplier
	ally.health.damage_multiplier = _ally_original_damage_mult * get_active_shield_multiplier()
	_spawn_ally_shield_ring(ally)
	if _tether_beam_mesh != null:
		_tether_beam_mesh.visible = true
	_update_tether_beam_visual()
	ally_tether_started.emit(ally)
	return true


func release_ally_tether(broken_violently: bool) -> void:
	var prev := tethered_ally
	tethered_ally = null

	if is_instance_valid(_ally_shield_ring):
		_ally_shield_ring.queue_free()
	_ally_shield_ring = null

	if _tether_beam_mesh != null:
		_tether_beam_mesh.visible = false

	if is_instance_valid(prev) and prev.health != null:
		prev.health.damage_multiplier = _ally_original_damage_mult

	if prev != null:
		ally_tether_ended.emit(prev, broken_violently)


func tick_tether_regen(delta: float) -> void:
	if not is_instance_valid(tethered_ally) or tethered_ally.health == null or tethered_ally.health.is_dead:
		return
	if tether_data != null and tether_data.ally_regen_per_sec > 0.0:
		tethered_ally.health.heal(tether_data.ally_regen_per_sec * delta)


func spawn_healing_mist() -> SapHealingMistZone:
	if _mist_spawned or get_parent() == null:
		return null
	_mist_spawned = true
	var zone := SapHealingMistZone.spawn_at(
		get_parent(),
		global_position,
		tether_data.healing_mist_amount,
		tether_data.healing_mist_radius,
		tether_data.healing_mist_duration
	)
	healing_mist_spawned.emit(zone)
	return zone


func _setup_tether_beam_visual() -> void:
	_tether_beam_mesh = MeshInstance3D.new()
	_tether_beam_mesh.name = "BioMintTetherBeam"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.075
	cyl.bottom_radius = 0.075
	cyl.height = 1.0
	cyl.radial_segments = 10
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = COLOR_TETHER_CORE
	cyl.material = mat
	_tether_beam_mesh.mesh = cyl
	_tether_beam_mesh.visible = false
	_tether_beam_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tether_beam_mesh.top_level = true
	add_child(_tether_beam_mesh)


func _update_tether_beam_visual() -> void:
	if _tether_beam_mesh == null or not _tether_beam_mesh.visible:
		return
	if not is_instance_valid(tethered_ally) or not is_inside_tree():
		_tether_beam_mesh.visible = false
		return

	var start_pos := global_position + Vector3(0.0, 0.7, 0.0)
	var end_pos := tethered_ally.global_position + Vector3(0.0, 0.95, 0.0)
	var diff := end_pos - start_pos
	var dist := diff.length()
	if dist < 0.05:
		return

	var mid := (start_pos + end_pos) * 0.5
	var up_dir := diff / dist
	var ref := Vector3.FORWARD if absf(up_dir.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var right := ref.cross(up_dir).normalized()
	var fwd := up_dir.cross(right).normalized()
	_tether_beam_mesh.global_transform = Transform3D(Basis(right, up_dir, fwd), mid)
	_tether_beam_mesh.scale = Vector3(1.0, dist, 1.0)


func _spawn_ally_shield_ring(ally: EnemyBase) -> void:
	if is_instance_valid(_ally_shield_ring):
		_ally_shield_ring.queue_free()
	var ring := MeshInstance3D.new()
	ring.name = "SapSiphonShieldAura"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.02
	torus.rings = 6 # Hexagonal leaf-shield silhouette!
	torus.ring_segments = 8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(COLOR_BIO_MINT.r, COLOR_BIO_MINT.g, COLOR_BIO_MINT.b, 0.65)
	torus.material = mat
	ring.mesh = torus
	ring.position = Vector3(0.0, 0.12, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ally.add_child(ring)
	_ally_shield_ring = ring


func _on_health_threshold_crossed(ratio: float) -> void:
	if health.is_dead or is_glass_cracked or ratio > 0.51:
		return
	is_glass_cracked = true
	release_ally_tether(true)
	glass_cracked.emit()
	if state_machine.has_state(&"GlassCrack_Stagger"):
		state_machine.transition_to(&"GlassCrack_Stagger")


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)
