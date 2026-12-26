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
signal perfect_dodge_performed
## Any of the player's own swings connected. Run powers build on this.
signal attack_landed(hurtbox: Hurtbox3D, hit_data: HitData)

@export var stats: PlayerStats
@export var combo_attacks: Array[PlayerAttackData] = []
@export var dash_attack: PlayerAttackData
@export var heavy_attack: PlayerAttackData
@export var special_attack: PlayerAttackData
@export var start_with_rebirth: bool = false
@export var player_index: int = 0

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
var _coop_ring: MeshInstance3D = null
var _counter_remaining: float = 0.0
var _perfect_dodge_used: bool = false
var _spared_remaining: float = 0.0
var _shockwave_hitbox: Hitbox3D = null
var _shockwave_hit: HitData = null
var _shockwave_delay: float = 0.0
var _ghosting: bool = false
var _ghost_time: float = 0.0

## What a body bumps into, and what is left of that while it slips past enemies.
const BODY_MASK := 5
const GHOST_MASK := 1
const MAX_GHOST_TIME := 0.5
const SHOCKWAVE_SIZE := Vector3(2.6, 1.4, 2.6)
## The maul lands first; the wave follows so close enemies always take the full hit.
const SHOCKWAVE_DELAY := 0.05
const SHOCKWAVE_CENTER := Vector3(0.0, 0.8, -3.55)
## A Phoenix Seed brings the player back with this much health, and nothing hurts them for a moment.
const SECOND_LIFE_HEALTH := 0.5
const SECOND_LIFE_SAFE_TIME := 2.0
## Enemies at or below this much max health are popped off the ground by the dash uppercut.
const LAUNCH_MAX_HEALTH := 90.0


func _ready() -> void:
	add_to_group(&"player")
	# Levels are authored with the Tank in place; the chosen form takes over before the UI binds.
	PlayerForms.replace_placeholder(self)

	if stats == null:
		stats = PlayerStats.new()

	health.initialize(stats.max_health + RunPowers.bonus_health(player_index))
	movement.setup(self, stats)
	input_controller.player_index = player_index
	input_controller.setup(self, stats.input_buffer_duration)
	anim_controller.setup(visuals if visuals != null else self)
	hit_flash.setup(visuals if visuals != null else self)

	hurtbox.owner_entity = self
	maul_hitbox.owner_entity = self
	radial_slam_hitbox.owner_entity = self
	_ensure_local_maul_shape()
	_build_shockwave_hitbox()
	maul_hitbox.deactivate()
	radial_slam_hitbox.deactivate()

	if not hurtbox.hit_received.is_connected(_on_hurtbox_hit_received):
		hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	if not hurtbox.hit_evaded.is_connected(_on_hurtbox_hit_evaded):
		hurtbox.hit_evaded.connect(_on_hurtbox_hit_evaded)
	if not health.died.is_connected(_on_health_died):
		health.died.connect(_on_health_died)
	if not maul_hitbox.hit_landed.is_connected(_on_attack_hit_landed):
		maul_hitbox.hit_landed.connect(_on_attack_hit_landed)
	if not radial_slam_hitbox.hit_landed.is_connected(_on_attack_hit_landed):
		radial_slam_hitbox.hit_landed.connect(_on_attack_hit_landed)

	state_machine.setup(self)
	add_child(PlayerPowers.new())
	if start_with_rebirth and state_machine.has_state(&"Rebirth_Rise"):
		state_machine.transition_to(&"Rebirth_Rise", {}, true)
	refresh_coop_indicator()


func refresh_coop_indicator() -> void:
	var csm := get_tree().root.get_node_or_null("CoopSessionManager") if get_tree() != null else null
	var show_ring := csm != null and csm.has_method(&"is_coop_enabled") and bool(csm.call(&"is_coop_enabled"))
	if not show_ring:
		if _coop_ring != null and is_instance_valid(_coop_ring):
			_coop_ring.visible = false
		return

	var ring_color: Color = csm.call(&"get_slot_ring_color", player_index) as Color
	if _coop_ring == null or not is_instance_valid(_coop_ring):
		_coop_ring = MeshInstance3D.new()
		_coop_ring.name = "CoopIndicatorRing"
		_coop_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var torus := TorusMesh.new()
		torus.inner_radius = 0.72
		torus.outer_radius = 0.86
		_coop_ring.mesh = torus
		_coop_ring.position = Vector3(0.0, 0.04, 0.0)
		add_child(_coop_ring)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(ring_color.r, ring_color.g, ring_color.b, 0.78)
	_coop_ring.material_override = mat
	_coop_ring.visible = true


func revive_at(pos: Vector3, hp_ratio: float = 0.5) -> void:
	if health == null:
		return
	_ghosting = false
	_ghost_time = 0.0
	health.is_dead = false
	health.current_health = clampf(health.max_health * hp_ratio, 1.0, health.max_health)
	health.health_changed.emit(health.current_health, health.max_health)
	collision_layer = 2
	collision_mask = 5
	global_position = pos
	velocity = Vector3.ZERO
	if hurtbox != null:
		hurtbox.set_active(true)
		hurtbox.invulnerable = false
	if state_machine != null and state_machine.has_state(&"Idle_Combat"):
		state_machine.transition_to(&"Idle_Combat", {}, true)


func _process(delta: float) -> void:
	if _dash_cooldown_remaining > 0.0:
		_dash_cooldown_remaining = maxf(_dash_cooldown_remaining - delta, 0.0)
	if _special_cooldown_remaining > 0.0:
		_special_cooldown_remaining = maxf(_special_cooldown_remaining - delta, 0.0)
	if _counter_remaining > 0.0:
		_counter_remaining = maxf(_counter_remaining - delta, 0.0)
	_spared_remaining = maxf(_spared_remaining - delta, 0.0)
	if _light_flinch_remaining > 0.0:
		_light_flinch_remaining = maxf(_light_flinch_remaining - delta, 0.0)

	input_controller.update_inputs(delta)
	state_machine.update(delta)


func _physics_process(delta: float) -> void:
	state_machine.physics_update(delta)
	_update_shockwave(delta)
	movement.step_physics(delta)
	_update_ghosting(delta)


## While ghosting, a form passes through enemies. Walls still stop it.
func set_ghosting(enabled: bool) -> void:
	_ghosting = enabled
	if health.is_dead:
		return
	if enabled:
		collision_mask = GHOST_MASK
	else:
		_ghost_time = MAX_GHOST_TIME


func _update_ghosting(delta: float) -> void:
	if _ghost_time <= 0.0 or _ghosting:
		return
	_ghost_time -= delta
	if _ghost_time <= 0.0 or not _touches_enemy():
		_ghost_time = 0.0
		if not health.is_dead:
			collision_mask = BODY_MASK


func _touches_enemy() -> bool:
	collision_mask = BODY_MASK & ~GHOST_MASK
	var touching := test_move(global_transform, Vector3.ZERO)
	collision_mask = GHOST_MASK
	return touching


## Gives the weapon the reach of `attack`, when that attack has its own.
func fit_hitbox(attack: PlayerAttackData) -> void:
	if attack.hitbox_size == Vector3.ZERO:
		return
	var shape := maul_hitbox.get_child(0) as CollisionShape3D
	(shape.shape as BoxShape3D).size = attack.hitbox_size
	shape.position = Vector3(0.0, 0.0, -attack.hitbox_size.z * 0.5)


func _ensure_local_maul_shape() -> void:
	if maul_hitbox == null or maul_hitbox.get_child_count() == 0:
		return
	var col := maul_hitbox.get_child(0) as CollisionShape3D
	if col != null and col.shape is BoxShape3D:
		col.shape = col.shape.duplicate()


## How fast a swing carries the player forward.
func lunge_speed(attack: PlayerAttackData, _direction: Vector3) -> float:
	return attack.forward_lunge_speed


## What the player's own hits are multiplied by.
func damage_bonus() -> float:
	return 1.0 + RunPowers.charm_bonus(player_index, RunCharms.WHETSTONE)


func can_dash() -> bool:
	return _dash_cooldown_remaining <= 0.0


## Dash pips shown on the HUD: x = ready, y = total.
func get_dash_pips() -> Vector2i:
	return Vector2i(3 if can_dash() else 1, 3)


func start_dash_cooldown() -> void:
	_perfect_dodge_used = false
	_dash_cooldown_remaining = stats.dash_cooldown


func can_use_special() -> bool:
	return _special_cooldown_remaining <= 0.0 and special_attack != null


func get_special_cooldown_remaining() -> float:
	return _special_cooldown_remaining


func start_special_cooldown() -> void:
	_special_cooldown_remaining = stats.special_cooldown


func refund_special_cooldown(seconds: float) -> bool:
	if seconds <= 0.0 or _special_cooldown_remaining <= 0.0:
		return false
	_special_cooldown_remaining = maxf(_special_cooldown_remaining - seconds, 0.0)
	return true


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
	_shockwave_hit = null
	if _shockwave_hitbox != null:
		_shockwave_hitbox.deactivate()


## Bends `raw_direction` onto the best enemy in front so heavy swings do not whiff past targets.
func get_assisted_aim(raw_direction: Vector3) -> Vector3:
	var flat := Vector3(raw_direction.x, 0.0, raw_direction.z)
	if flat.length_squared() < 0.0001 or stats.aim_assist_range <= 0.0:
		return raw_direction
	flat = flat.normalized()
	var best := flat
	var best_score := INF
	var max_angle := deg_to_rad(stats.aim_assist_half_angle)
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.health == null or enemy.health.is_dead or enemy.hurtbox.invulnerable:
			continue
		var offset := enemy.global_position - global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance > stats.aim_assist_range or distance < 0.05:
			continue
		var angle := flat.angle_to(offset / distance)
		if angle > max_angle:
			continue
		var score := angle / max_angle + distance / stats.aim_assist_range * 0.6
		if score < best_score:
			best_score = score
			best = offset / distance
	return best


func has_counter_ready() -> bool:
	return _counter_remaining > 0.0


## Spends the perfect-dodge bonus. Returns the damage multiplier for this swing.
func consume_counter() -> float:
	if _counter_remaining <= 0.0:
		return 1.0
	_counter_remaining = 0.0
	return stats.counter_damage_multiplier


## Ground shockwave that carries a slam past the reach of the maul head.
## Enemies already struck by the maul itself are skipped.
func activate_shockwave(attack: PlayerAttackData, direction: Vector3, damage_scale: float) -> void:
	_shockwave_hit = attack.build_hit_data(direction, self, damage_scale)
	_shockwave_hit.hit_stop_duration *= 0.5
	_shockwave_delay = SHOCKWAVE_DELAY


func _update_shockwave(delta: float) -> void:
	if _shockwave_hit == null:
		return
	_shockwave_delay -= delta
	if _shockwave_delay > 0.0:
		return
	var struck: Array[Hurtbox3D] = maul_hitbox._already_hit.duplicate()
	_shockwave_hitbox.activate(_shockwave_hit)
	_shockwave_hitbox._already_hit.append_array(struck)
	_shockwave_hit = null


func _build_shockwave_hitbox() -> void:
	_shockwave_hitbox = Hitbox3D.new()
	_shockwave_hitbox.name = "ShockwaveHitbox3D"
	_shockwave_hitbox.owner_entity = self
	_shockwave_hitbox.collision_layer = maul_hitbox.collision_layer
	_shockwave_hitbox.collision_mask = maul_hitbox.collision_mask
	_shockwave_hitbox.monitorable = false
	_shockwave_hitbox.position = SHOCKWAVE_CENTER
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = SHOCKWAVE_SIZE
	shape.shape = box
	_shockwave_hitbox.add_child(shape)
	add_child(_shockwave_hitbox)
	_shockwave_hitbox.hit_landed.connect(_on_attack_hit_landed)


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


func _on_attack_hit_landed(target_hurtbox: Hurtbox3D, hit_data: HitData) -> void:
	_apply_hit_rewards(target_hurtbox)
	attack_landed.emit(target_hurtbox, hit_data)
	if hit_data != null and hit_data.hit_stop_duration > 0.0:
		hit_stop_requested.emit(hit_data.hit_stop_duration)
	emit_vfx_event(&"maul_impact", {
		"strength": hit_data.hit_strength if hit_data != null else HitData.HitStrength.MID,
		"position": hit_data.hit_position if hit_data != null else global_position,
	})


func _apply_hit_rewards(target_hurtbox: Hurtbox3D) -> void:
	var enemy := target_hurtbox.owner_entity as EnemyBase if target_hurtbox != null else null
	if state_machine.get_current_state_name() == &"Special_RootSlam":
		RootBindEffect.apply(enemy, stats.root_bind_duration)
		return
	_special_cooldown_remaining = maxf(_special_cooldown_remaining - stats.special_refund_per_hit, 0.0)

	var combo_state := state_machine.current_state as TankComboAttackState
	if combo_state == null or not combo_state.is_dash_attack() or enemy == null or enemy.health.is_dead:
		return
	if enemy.stats.max_health <= LAUNCH_MAX_HEALTH and enemy.is_on_floor():
		enemy.movement.apply_impulse(movement.get_forward() * 3.0, 6.0, 9.0)


## Dashing through a real attack refunds the dash and empowers the next swing.
func _on_hurtbox_hit_evaded(hit_data: HitData) -> void:
	if _perfect_dodge_used or state_machine.get_current_state_name() != &"Dash_RootStep":
		return
	if hit_data.hit_strength == HitData.HitStrength.LIGHT and hit_data.damage < 8.0:
		return
	_perfect_dodge_used = true
	_dash_cooldown_remaining = minf(_dash_cooldown_remaining, stats.dash_duration)
	_counter_remaining = stats.counter_window
	perfect_dodge_performed.emit()
	emit_vfx_event(&"perfect_dodge", {})


func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	if health.is_dead or _spared_remaining > 0.0:
		return
	hit_flash.trigger_flash()
	health.apply_damage(hit_data)
	if health.is_dead or _spared_remaining > 0.0:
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


func _use_second_life() -> void:
	RunPowers.add_charm(player_index, RunCharms.SECOND_LIFE, -1)
	_spared_remaining = SECOND_LIFE_SAFE_TIME
	deactivate_all_hitboxes()
	revive_at(global_position, SECOND_LIFE_HEALTH)
	var color: Color = RunCharms.INFO[RunCharms.SECOND_LIFE]["color"]
	emit_vfx_event(&"second_life_revive", {"color": color})


func _on_health_died(killing_hit: HitData) -> void:
	if RunPowers.charm_count(player_index, RunCharms.SECOND_LIFE) > 0:
		_use_second_life()
		return
	deactivate_all_hitboxes()
	hurtbox.set_active(false)
	hurtbox.invulnerable = true
	# Keep World floor collision (layer 1) so the body stays grounded instead of falling through the floor,
	# while clearing our own collision_layer so enemies don't get blocked by the fallen body.
	collision_layer = 0
	collision_mask = 1
	state_machine.transition_to(&"Death_Collapse", {"hit_data": killing_hit}, true)
	_announce_death()


func _announce_death() -> void:
	player_died.emit()
