class_name PlayerBase
extends CharacterBody3D
## Shared base class for all playable forms (Tank, Sprout, Briar Rose, Bamboo Stalker).
## Coordinates PlayerStats, HealthComponent, PlayerMovement, PlayerInputController,
## EnemyAnimationController, HitFlashController, Hurtbox3D, Hitbox3D, and PlayerStateMachine.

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
var _second_step_remaining: float = 0.0 # the extra dash of the ring Second Step
var _special_cooldown_remaining: float = 0.0
var _light_flinch_remaining: float = 0.0
var _coop_ring: MeshInstance3D = null
var _counter_remaining: float = 0.0
var _perfect_dodge_used: bool = false
var _spared_remaining: float = 0.0
var _mercy_remaining: float = 0.0
var _shockwave_hitbox: Hitbox3D = null
var _shockwave_hit: HitData = null
var _shockwave_delay: float = 0.0
var _ghosting: bool = false
var _ghost_time: float = 0.0
var _ignoring: Array = [] # enemies that do not bump into the player right now
## The weapon root this body was grown with, see WeaponRoots. Empty for the one the form was born with.
var root: StringName = &""
var root_weapon: RootWeapon = null
var _moves: PlayerMoveset = null
var _radial_reach: float = 0.0

## What a body bumps into, and what is left of that while it slips past enemies.
## World, enemies and the open holes in the floor.
const BODY_MASK := 5 | EnemyBase.HOLE_LAYER
const GHOST_MASK := 1 | EnemyBase.HOLE_LAYER
const MAX_GHOST_TIME := 0.5
const SHOCKWAVE_SIZE := Vector3(2.6, 1.4, 2.6)
## The weapon lands first; the wave follows so close enemies always take the full hit.
const SHOCKWAVE_DELAY := 0.05
const SHOCKWAVE_CENTER := Vector3(0.0, 0.8, -3.55)
## A Phoenix Seed brings the player back with this much health, and nothing hurts them for a moment.
const SECOND_LIFE_HEALTH := 0.5
const SECOND_LIFE_SAFE_TIME := 2.0
## What a hit costs, as a part of the form's own health: five strong hits or ten light ones, whatever the form.
## Enemies keep their own damage numbers; those only decide which kind of hit it is.
const STRONG_HIT_DAMAGE := 16.0
const LIGHT_HIT_DAMAGE := 8.0
const STRONG_HIT_SHARE := 0.20
const LIGHT_HIT_SHARE := 0.10
## Burns, puddles and other ticks below a light hit cost this much per point of damage.
const TICK_SHARE_PER_POINT := 1.0 / 140.0
## Damage this high is meant to kill outright and is passed on as it is.
const LETHAL_DAMAGE := 500.0
## After a strong hit nothing else lands for a moment, so a crowd cannot take two fifths at once.
const STRONG_HIT_MERCY := 0.4


func _ready() -> void:
	add_to_group(&"player")
	collision_mask = BODY_MASK

	if stats == null:
		stats = PlayerStats.new()
	_grow_weapon()

	health.initialize(stats.max_health + RunPowers.bonus_health(player_index))
	var carried_hp := RunPowers.take_carried_health(player_index)
	if carried_hp > 0.0:
		health.current_health = clampf(carried_hp, 1.0, health.max_health)
		health.health_changed.emit(health.current_health, health.max_health)
	movement.setup(self, stats)
	input_controller.player_index = player_index
	input_controller.setup(self, stats.input_buffer_duration)
	anim_controller.setup(visuals if visuals != null else self)
	hit_flash.setup(visuals if visuals != null else self)

	hurtbox.owner_entity = self
	maul_hitbox.owner_entity = self
	radial_slam_hitbox.owner_entity = self
	_ensure_local_maul_shape()
	if _supports_shockwave():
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
	if WeaponRoots.has_roots(stats.form_id):
		add_child(RootFeats.new())
	if start_with_rebirth and state_machine.has_state(&"Rebirth_Rise"):
		state_machine.transition_to(&"Rebirth_Rise", {}, true)
	refresh_coop_indicator()


func _supports_shockwave() -> bool:
	return false


## Before everything else reads the swings or looks for meshes.
func _grow_weapon() -> void:
	root = WeaponRoots.worn(player_index, stats.form_id)
	if root == &"":
		return
	_moves = WeaponRoots.moves(root)
	combo_attacks = _moves.combo
	dash_attack = _moves.dash
	heavy_attack = _moves.heavy
	root_weapon = RootWeapon.put_on(self, root)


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
	_ignore_enemies(false)
	_ghost_time = 0.0
	health.is_dead = false
	health.current_health = clampf(health.max_health * hp_ratio, 1.0, health.max_health)
	health.health_changed.emit(health.current_health, health.max_health)
	collision_layer = 2
	collision_mask = BODY_MASK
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
	_second_step_remaining = maxf(_second_step_remaining - delta, 0.0)
	if _special_cooldown_remaining > 0.0:
		_special_cooldown_remaining = maxf(_special_cooldown_remaining - delta, 0.0)
	if _counter_remaining > 0.0:
		_counter_remaining = maxf(_counter_remaining - delta, 0.0)
	_spared_remaining = maxf(_spared_remaining - delta, 0.0)
	_mercy_remaining = maxf(_mercy_remaining - delta, 0.0)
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
	_ignore_enemies(enabled)
	if health.is_dead:
		return
	if enabled:
		collision_mask = GHOST_MASK
	else:
		_ghost_time = MAX_GHOST_TIME


## Without this the enemies would still bump into the player, and slide along in front.
func _ignore_enemies(enabled: bool) -> void:
	for body in _ignoring:
		if is_instance_valid(body):
			(body as PhysicsBody3D).remove_collision_exception_with(self)
	_ignoring.clear()
	if not enabled:
		return
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var body := node as PhysicsBody3D
		if body != null:
			body.add_collision_exception_with(self)
			_ignoring.append(body)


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
	if attack.use_radial_hitbox:
		_set_radial_reach(attack.hitbox_size.x * 0.5 if attack.hitbox_size != Vector3.ZERO else _radial_reach)
		return
	if attack.hitbox_size == Vector3.ZERO:
		return
	var shape := maul_hitbox.get_child(0) as CollisionShape3D
	(shape.shape as BoxShape3D).size = attack.hitbox_size
	shape.position = Vector3(0.0, 0.0, -attack.hitbox_size.z * 0.5 - maul_hitbox.position.z)


## The specials use the radial hitbox too, so a swing gives it back as it was.
func rest_hitbox() -> void:
	_set_radial_reach(_radial_reach)


func _set_radial_reach(reach: float) -> void:
	((radial_slam_hitbox.get_child(0) as CollisionShape3D).shape as CylinderShape3D).radius = reach


func _ensure_local_maul_shape() -> void:
	if maul_hitbox == null or maul_hitbox.get_child_count() == 0:
		return
	var col := maul_hitbox.get_child(0) as CollisionShape3D
	if col != null and col.shape is BoxShape3D:
		col.shape = col.shape.duplicate()
	var around := radial_slam_hitbox.get_child(0) as CollisionShape3D
	around.shape = around.shape.duplicate()
	_radial_reach = (around.shape as CylinderShape3D).radius


## How fast a swing carries the player forward.
func lunge_speed(attack: PlayerAttackData, _direction: Vector3) -> float:
	return attack.forward_lunge_speed


## What the player's own hits are multiplied by.
func damage_bonus() -> float:
	var form := stats.form_id if stats != null else &""
	return 1.0 + RunPowers.charm_bonus(player_index, RunCharms.WHETSTONE) + HubGarden.weapon_damage_bonus(form) + _ring_damage()


func _ring_damage() -> float:
	var bonus := 0.0
	if state_machine.get_current_state_name() == &"Special_RootSlam" and TreeRings.is_worn(player_index, TreeRings.RICH_SAP):
		bonus += TreeRings.RICH_DAMAGE
	if health.get_health_ratio() < TreeRings.THORNS_BELOW and TreeRings.is_worn(player_index, TreeRings.BARE_THORNS):
		bonus += TreeRings.THORNS_DAMAGE
	return bonus


func has_second_step() -> bool:
	return TreeRings.is_worn(player_index, TreeRings.SECOND_STEP)


func can_dash() -> bool:
	return _dash_cooldown_remaining <= 0.0 or (has_second_step() and _second_step_remaining <= 0.0)


## Dash pips shown on the HUD: x = ready, y = total.
func get_dash_pips() -> Vector2i:
	if has_second_step():
		return Vector2i(int(_dash_cooldown_remaining <= 0.0) + int(_second_step_remaining <= 0.0), 2)
	return Vector2i(3 if can_dash() else 1, 3)


func start_dash_cooldown() -> void:
	_perfect_dodge_used = false
	if not has_second_step():
		_dash_cooldown_remaining = stats.dash_cooldown
	# The two come back one after the other, not together.
	elif _dash_cooldown_remaining <= 0.0:
		_dash_cooldown_remaining = stats.dash_cooldown + _second_step_remaining
	else:
		_second_step_remaining = stats.dash_cooldown + _dash_cooldown_remaining


func can_use_special() -> bool:
	return _special_cooldown_remaining <= 0.0 and special_attack != null


func get_special_cooldown_remaining() -> float:
	return _special_cooldown_remaining


func start_special_cooldown() -> void:
	_special_cooldown_remaining = stats.special_cooldown * (TreeRings.QUICK_COOLDOWN if TreeRings.is_worn(player_index, TreeRings.QUICK_SAP) else 1.0)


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


## The last swing of the combo; some powers and grafts wait for it.
func is_finisher(attack: PlayerAttackData) -> bool:
	# By name, because some roots and grafts swing a changed copy.
	return not combo_attacks.is_empty() and attack != null and attack.attack_name == combo_attacks.back().attack_name


## Called when the last swing of a combo comes down.
func on_finisher(_direction: Vector3) -> void:
	pass


## Called as a swing begins and as it ends.
func on_swing(_is_starting: bool) -> void:
	pass


## Called every frame while the heavy attack is held, and once when it is let go or given up.
func on_charge(_elapsed: float, _delta: float) -> void:
	pass


func on_charge_end() -> void:
	pass


## Seconds between two hits of a root that strikes while the heavy attack is held.
func root_hold_interval() -> float:
	return _moves.hold.total_duration if _moves != null and _moves.hold != null else 1.0


## The longest the heavy attack can be held.
func charge_limit() -> float:
	return INF


func charge_walk() -> float:
	return stats.charge_move_speed_multiplier


func charge_clip(part: StringName) -> StringName:
	return StringName("Heavy_Charge" + part)


## What the heavy attack is multiplied by on top of its charge.
func heavy_bonus() -> float:
	return 1.0


## Seconds of charging the heavy attack can skip.
func charge_head_start() -> float:
	return 0.0


func has_graft(id: StringName) -> bool:
	return RunPowers.level_of(player_index, id) > 0


func note_graft(id: StringName) -> void:
	PlayerPowers.of(self).power_triggered.emit(id)


func emit_vfx_event(event_name: StringName, payload: Dictionary = {}) -> void:
	combat_vfx_event.emit(event_name, payload)


func deactivate_all_hitboxes() -> void:
	maul_hitbox.deactivate()
	radial_slam_hitbox.deactivate()
	_shockwave_hit = null
	if _shockwave_hitbox != null:
		_shockwave_hitbox.deactivate()


## The picture of the heavy attack's button.
func heavy_icon() -> Texture2D:
	return WeaponRoots.info(stats.form_id, root)["icon"] if root != &"" else stats.heavy_icon


func aim_range() -> float:
	return _moves.aim_range if _moves != null and _moves.aim_range > 0.0 else stats.aim_assist_range


## Bends `raw_direction` onto the best enemy in front so heavy swings do not whiff past targets.
func get_assisted_aim(raw_direction: Vector3) -> Vector3:
	var flat := Vector3(raw_direction.x, 0.0, raw_direction.z)
	if flat.length_squared() < 0.0001 or stats.aim_assist_range <= 0.0:
		return raw_direction
	var reach := aim_range()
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
		if distance > reach or distance < 0.05:
			continue
		var angle := flat.angle_to(offset / distance)
		if angle > max_angle:
			continue
		var score := angle / max_angle + distance / reach * 0.6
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


## Ground shockwave that carries a slam past the reach of the weapon head.
## Enemies already struck by the weapon itself are skipped.
func activate_shockwave(attack: PlayerAttackData, direction: Vector3, damage_scale: float) -> void:
	if _shockwave_hitbox == null:
		return
	_shockwave_hit = attack.build_hit_data(direction, self, damage_scale)
	_shockwave_hit.hit_stop_duration *= 0.5
	_shockwave_delay = SHOCKWAVE_DELAY


func _update_shockwave(delta: float) -> void:
	if _shockwave_hit == null or _shockwave_hitbox == null:
		return
	_shockwave_delay -= delta
	if _shockwave_delay > 0.0:
		return
	var swung := radial_slam_hitbox if _shockwave_hit.attack != null and _shockwave_hit.attack.use_radial_hitbox else maul_hitbox
	var struck: Array[Hurtbox3D] = swung._already_hit.duplicate()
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
	if can_dash() and input_controller.consume_buffer(&"dash"):
		state_machine.transition_to(&"Dash_RootStep")
		return true
	if can_use_special() and input_controller.consume_buffer(&"special"):
		state_machine.transition_to(&"Special_RootSlam")
		return true
	if input_controller.consume_buffer(&"attack_heavy") or input_controller.is_action_held(&"attack_heavy"):
		if heavy_attack != null:
			state_machine.transition_to(&"Heavy_Charge")
			return true
	if get_combo_attack(0) != null and (input_controller.consume_buffer(&"attack_light") or input_controller.wants_repeat_attack()):
		state_machine.transition_to(&"Combo_Attack", {"combo_index": 0}, true)
		return true
	return false


func _on_attack_hit_landed(target_hurtbox: Hurtbox3D, hit_data: HitData) -> void:
	_apply_hit_rewards(target_hurtbox)
	attack_landed.emit(target_hurtbox, hit_data)
	var struck := target_hurtbox.owner_entity as EnemyBase
	var killed := struck != null and struck.health.is_dead
	if hit_data != null and hit_data.hit_stop_duration > 0.0:
		hit_stop_requested.emit(hit_data.hit_stop_duration + (0.035 if killed else 0.0))
	if killed:
		emit_vfx_event(&"kill_blow", {"position": struck.global_position})
	emit_vfx_event(&"maul_impact", {
		"strength": hit_data.hit_strength if hit_data != null else HitData.HitStrength.MID,
		"position": hit_data.hit_position if hit_data != null else global_position,
	})


func _apply_hit_rewards(_target_hurtbox: Hurtbox3D) -> void:
	if state_machine.get_current_state_name() == &"Special_RootSlam":
		return
	refund_special_cooldown(stats.special_refund_per_hit)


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
	if _mercy_remaining > 0.0 and hit_data.damage < LETHAL_DAMAGE:
		return
	hit_flash.trigger_flash()
	var rated := rate_hit(hit_data)
	if hit_data.damage < LETHAL_DAMAGE:
		rated.damage *= PlayerPowers.of(self).soften_hit()
	health.apply_damage(rated)
	if health.is_dead or _spared_remaining > 0.0:
		return
	if hit_data.damage >= STRONG_HIT_DAMAGE:
		_mercy_remaining = STRONG_HIT_MERCY

	# Respect Super Armor during Charged Heavy and Special!
	var current := state_machine.current_state
	if current != null and current.has_super_armor():
		emit_vfx_event(&"super_armor_absorb", {})
		return

	if hit_data.is_heavy():
		state_machine.transition_to(&"Hit_Heavy", {"hit_data": hit_data}, true)
	else:
		# Light flinch without interrupting neutral flow.
		_light_flinch_remaining = stats.hit_light_duration
		movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force * 0.25, 22.0)
		emit_vfx_event(&"hit_light_flinch", {"tick": hit_data.damage < LIGHT_HIT_DAMAGE})


## Health this form loses to an enemy hit of `damage`, before armour and curses.
func damage_taken_from(damage: float) -> float:
	if damage >= LETHAL_DAMAGE:
		return damage
	if damage >= STRONG_HIT_DAMAGE:
		return stats.max_health * STRONG_HIT_SHARE
	if damage >= LIGHT_HIT_DAMAGE:
		return stats.max_health * LIGHT_HIT_SHARE
	return stats.max_health * TICK_SHARE_PER_POINT * maxf(damage, 0.0)


func rate_hit(hit_data: HitData) -> HitData:
	var rated := hit_data.duplicate_for_delivery(hit_data.knockback_direction, hit_data.source, hit_data.hit_position)
	rated.damage = damage_taken_from(hit_data.damage)
	return rated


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
	collision_mask = GHOST_MASK
	state_machine.transition_to(&"Death_Collapse", {"hit_data": killing_hit}, true)
	_announce_death()


func _announce_death() -> void:
	player_died.emit()
