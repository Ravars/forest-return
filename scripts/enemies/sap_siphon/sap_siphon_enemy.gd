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

@export var tether_data: SapSiphonTetherData
@export var free_on_death: bool = false

@onready var ai: SapSiphonAIController = $SapSiphonAIController
@onready var floor_spotlight: MeshInstance3D = $FloorSpotlight

var is_glass_cracked: bool = false
var tethered_ally: EnemyBase = null
var vfx: SapSiphonVfx = null

var _tether_cooldown_remaining: float = 0.0
var _is_tether_attached: bool = false
var _mist_spawned: bool = false


func _on_enemy_ready() -> void:
	if tether_data == null:
		tether_data = SapSiphonTetherData.new()

	movement.set_use_gravity(false)
	health.threshold_ratios = [0.5]
	if not health.threshold_crossed.is_connected(_on_health_threshold_crossed):
		health.threshold_crossed.connect(_on_health_threshold_crossed)

	ai.setup(self)
	vfx = SapSiphonVfx.new()
	vfx.name = "SapSiphonVfx"
	add_child(vfx)
	vfx.setup(self)


func _exit_tree() -> void:
	release_ally_tether(false)


func _process(delta: float) -> void:
	super._process(delta)
	if _tether_cooldown_remaining > 0.0:
		_tether_cooldown_remaining = maxf(_tether_cooldown_remaining - delta, 0.0)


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
	ally.health.set_damage_modifier(self, &"sap_shield", get_active_shield_multiplier())
	_is_tether_attached = true
	ally_tether_started.emit(ally)
	return true


func release_ally_tether(broken_violently: bool) -> void:
	if not _is_tether_attached:
		return
	_is_tether_attached = false
	# The ally may be gone already.
	var prev: EnemyBase = tethered_ally if is_instance_valid(tethered_ally) else null
	tethered_ally = null
	if prev != null and prev.health != null:
		prev.health.clear_damage_modifier(self)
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
