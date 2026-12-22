class_name PlayerTank
extends CharacterBody3D
## Playable Form #1: The Tank ("Strong Form" — Rootbound Maul Bruiser).
## Thin coordinator composing PlayerStats, HealthComponent, PlayerMovement,
## PlayerInputController, EnemyAnimationController, HitFlashController,
## Hurtbox3D, MaulHitbox3D, RadialSlamHitbox3D, and PlayerStateMachine.

signal combat_vfx_event(event_name: StringName, payload: Dictionary)
signal hit_stop_requested(duration: float)
@warning_ignore("unused_signal")
signal charge_progress_changed(ratio: float)
signal player_died

@export var stats: PlayerStats
@export var combo_attacks: Array[PlayerAttackData] = []
@export var dash_attack: PlayerAttackData
@export var heavy_attack: PlayerAttackData
@export var special_attack: PlayerAttackData
@export var start_with_rebirth: bool = false

@onready var health: HealthComponent = $HealthComponent
@onready var movement: PlayerMovement = $PlayerMovement
@onready var input_controller: PlayerInputController = $PlayerInputController
@onready var anim_controller: EnemyAnimationController = $PlayerAnimationController
@onready var hit_flash: HitFlashController = $HitFlashController
@onready var hurtbox: Hurtbox3D = $Hurtbox3D
@onready var maul_hitbox: Hitbox3D = $MaulHitbox3D
@onready var radial_slam_hitbox: Hitbox3D = $RadialSlamHitbox3D
@onready var state_machine: PlayerStateMachine = $PlayerStateMachine
@onready var body_collision: CollisionShape3D = $CollisionShape3D
@onready var visuals: Node3D = $Visuals

var _dash_cooldown_remaining: float = 0.0
var _special_cooldown_remaining: float = 0.0
var _light_flinch_remaining: float = 0.0


func _ready() -> void:
	add_to_group(&"player")

	if stats == null:
		stats = PlayerStats.new()

	health.initialize(stats.max_health)
	movement.setup(self, stats)
	input_controller.setup(self, stats.input_buffer_duration)
	anim_controller.setup(visuals if visuals != null else self)
	hit_flash.setup(visuals if visuals != null else self)

	hurtbox.owner_entity = self
	maul_hitbox.owner_entity = self
	radial_slam_hitbox.owner_entity = self
	maul_hitbox.deactivate()
	radial_slam_hitbox.deactivate()

	if not hurtbox.hit_received.is_connected(_on_hurtbox_hit_received):
		hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	if not health.died.is_connected(_on_health_died):
		health.died.connect(_on_health_died)
	if not maul_hitbox.hit_landed.is_connected(_on_attack_hit_landed):
		maul_hitbox.hit_landed.connect(_on_attack_hit_landed)
	if not radial_slam_hitbox.hit_landed.is_connected(_on_attack_hit_landed):
		radial_slam_hitbox.hit_landed.connect(_on_attack_hit_landed)

	state_machine.setup(self)
	if start_with_rebirth and state_machine.has_state(&"Rebirth_Rise"):
		state_machine.transition_to(&"Rebirth_Rise", {}, true)


func _process(delta: float) -> void:
	if _dash_cooldown_remaining > 0.0:
		_dash_cooldown_remaining = maxf(_dash_cooldown_remaining - delta, 0.0)
	if _special_cooldown_remaining > 0.0:
		_special_cooldown_remaining = maxf(_special_cooldown_remaining - delta, 0.0)
	if _light_flinch_remaining > 0.0:
		_light_flinch_remaining = maxf(_light_flinch_remaining - delta, 0.0)

	input_controller.update_inputs(delta)
	state_machine.update(delta)


func _physics_process(delta: float) -> void:
	state_machine.physics_update(delta)
	movement.step_physics(delta)


func can_dash() -> bool:
	return _dash_cooldown_remaining <= 0.0


func start_dash_cooldown() -> void:
	_dash_cooldown_remaining = stats.dash_cooldown


func can_use_special() -> bool:
	return _special_cooldown_remaining <= 0.0 and special_attack != null


func start_special_cooldown() -> void:
	_special_cooldown_remaining = stats.special_cooldown


func apply_slow(slow_multiplier: float, source: Object) -> void:
	movement.apply_slow(slow_multiplier, source)


func remove_slow(source: Object) -> void:
	movement.remove_slow(source)


## Applies a strong external launch/shove impulse (e.g., from heavy ramming/rolling enemies)
## so the player is cleanly knocked out of the enemy's lane instead of wedging against it.
func apply_external_launch(direction: Vector3, force: float, friction: float = 9.0) -> void:
	if health == null or health.is_dead:
		return
	var current := state_machine.current_state
	if current != null and current.has_super_armor():
		return
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	movement.apply_impulse(flat.normalized() * force, 0.0, friction)


func get_combo_attack(step_index: int) -> PlayerAttackData:
	if step_index >= 0 and step_index < combo_attacks.size():
		return combo_attacks[step_index]
	return null


func emit_vfx_event(event_name: StringName, payload: Dictionary = {}) -> void:
	combat_vfx_event.emit(event_name, payload)


func deactivate_all_hitboxes() -> void:
	maul_hitbox.deactivate()
	radial_slam_hitbox.deactivate()


func try_transition_to_action_from_neutral() -> bool:
	if input_controller.consume_buffer(&"dash") and can_dash():
		state_machine.transition_to(&"Dash_RootStep")
		return true
	if input_controller.consume_buffer(&"special") and can_use_special():
		state_machine.transition_to(&"Special_RootSlam")
		return true
	if input_controller.consume_buffer(&"attack_heavy") or input_controller.is_action_held(&"attack_heavy"):
		if heavy_attack != null:
			state_machine.transition_to(&"Heavy_Charge")
			return true
	if input_controller.consume_buffer(&"attack_light") and get_combo_attack(0) != null:
		state_machine.transition_to(&"Combo_Attack", {"combo_index": 0}, true)
		return true
	return false


func _on_attack_hit_landed(_target_hurtbox: Hurtbox3D, hit_data: HitData) -> void:
	if hit_data != null and hit_data.hit_stop_duration > 0.0:
		hit_stop_requested.emit(hit_data.hit_stop_duration)
	emit_vfx_event(&"maul_impact", {
		"strength": hit_data.hit_strength if hit_data != null else HitData.HitStrength.MID,
		"position": hit_data.hit_position if hit_data != null else global_position,
	})


func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	if health.is_dead:
		return
	hit_flash.trigger_flash()
	health.apply_damage(hit_data)
	if health.is_dead:
		return

	# Respect Super Armor during Charged Heavy and Special Root-Slam!
	var current := state_machine.current_state
	if current != null and current.has_super_armor():
		emit_vfx_event(&"super_armor_absorb", {})
		return

	if hit_data.is_heavy():
		state_machine.transition_to(&"Hit_Heavy", {"hit_data": hit_data}, true)
	else:
		# Stoic light flinch — Tank barely budges without interrupting neutral flow.
		_light_flinch_remaining = stats.hit_light_duration
		movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force * 0.25, 22.0)
		emit_vfx_event(&"hit_light_flinch", {})


func _on_health_died(killing_hit: HitData) -> void:
	deactivate_all_hitboxes()
	hurtbox.set_active(false)
	hurtbox.invulnerable = true
	# Keep World floor collision (layer 1) so the body stays grounded instead of falling through the floor,
	# while clearing our own collision_layer so enemies don't get blocked by the fallen body.
	collision_layer = 0
	collision_mask = 1
	state_machine.transition_to(&"Death_Collapse", {"hit_data": killing_hit}, true)
	player_died.emit()
