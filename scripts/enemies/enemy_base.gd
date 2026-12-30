class_name EnemyBase
extends CharacterBody3D
## Thin coordinator node for all Forest Return enemies.
## Composes Stats, Health, Movement, AnimationController, TargetSensor,
## HitFlashController, Hurtbox3D, and EnemyStateMachine without monolithic logic.

signal combat_vfx_event(event_name: StringName, payload: Dictionary)
signal died(enemy: EnemyBase)

## Open holes in the floor stop bodies, but shots, hooks and sight pass over them.
const HOLE_LAYER := 512
## How hard a blow shoves the model, by HitData.HitStrength.
const JOLT := {HitData.HitStrength.LIGHT: 2.6, HitData.HitStrength.MID: 3.8, HitData.HitStrength.HEAVY: 5.6}

@export var stats: EnemyStats
@export var model_root_path: NodePath = ^"Visuals"
@export var show_overhead_health_bar: bool = true
@export var show_floating_damage_numbers: bool = true
@export var enable_spatial_audio: bool = true

@onready var health: HealthComponent = $HealthComponent
@onready var movement: EnemyMovement = $EnemyMovement
@onready var anim_controller: EnemyAnimationController = $EnemyAnimationController
@onready var sensor: EnemyTargetSensor = $EnemyTargetSensor
@onready var hit_flash: HitFlashController = $HitFlashController
@onready var hurtbox: Hurtbox3D = $Hurtbox3D
@onready var state_machine: EnemyStateMachine = $EnemyStateMachine
@onready var body_collision: CollisionShape3D = $CollisionShape3D

var model_root: Node3D = null
## Bosses only: false once their plant was freed on an earlier run; then they just shut down.
var frees_plant: bool = true
## Set while the player has redirected this enemy's charge: it can now drive into a crusher pit.
var is_out_of_control: bool = false
var overhead_health_bar: EnemyHealthBar3D = null
var audio_controller: EnemyAudioController = null
var _attack_cooldown_remaining: float = 0.0
var _state_delay_remaining: float = 0.0
var _saved_collision_layer: int = -1
var _saved_collision_mask: int = -1
var _player_passthrough_active: bool = false
var _pending_passthrough_restore: bool = false


func _ready() -> void:
	add_to_group(&"enemies")

	if stats == null:
		stats = EnemyStats.new()

	model_root = get_node_or_null(model_root_path) as Node3D

	health.initialize(stats.max_health)
	movement.setup(self, stats)
	sensor.setup(self, stats)
	anim_controller.setup(model_root if model_root != null else self)
	hit_flash.setup(model_root if model_root != null else self)

	hurtbox.owner_entity = self
	if not hurtbox.hit_received.is_connected(_on_hurtbox_hit_received):
		hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	if not hurtbox.hit_deflected.is_connected(_on_hurtbox_hit_deflected_vfx):
		hurtbox.hit_deflected.connect(_on_hurtbox_hit_deflected_vfx)
	if not health.damaged.is_connected(_on_health_damaged_vfx):
		health.damaged.connect(_on_health_damaged_vfx)
	if not health.died.is_connected(_on_health_died):
		health.died.connect(_on_health_died)

	if collision_mask & 1:
		collision_mask |= HOLE_LAYER
	_on_enemy_ready()
	if show_overhead_health_bar:
		_setup_overhead_health_bar()
	if enable_spatial_audio:
		_setup_audio_controller()
	if not state_machine.state_changed.is_connected(_on_state_machine_changed):
		state_machine.state_changed.connect(_on_state_machine_changed)
	state_machine.setup(self)


func _process(delta: float) -> void:
	if _attack_cooldown_remaining > 0.0:
		_attack_cooldown_remaining = maxf(_attack_cooldown_remaining - delta, 0.0)
	if _state_delay_remaining > 0.0:
		_state_delay_remaining = maxf(_state_delay_remaining - delta, 0.0)
	state_machine.update(delta)


func _physics_process(delta: float) -> void:
	if not health.is_dead:
		sensor.update_sensor()
	state_machine.physics_update(delta)
	movement.step_physics(delta)
	if _pending_passthrough_restore:
		_try_finish_passthrough_restore(delta)


func start_attack_cooldown(duration: float) -> void:
	_attack_cooldown_remaining = maxf(duration, 0.0)
	start_state_delay()


func start_state_delay(duration: float = -1.0) -> void:
	var delay := stats.state_transition_delay if (duration < 0.0 and stats != null) else maxf(duration, 0.0)
	_state_delay_remaining = maxf(_state_delay_remaining, delay)


func is_attack_ready() -> bool:
	return _attack_cooldown_remaining <= 0.0 and _state_delay_remaining <= 0.0


func is_boss() -> bool:
	return stats != null and stats.is_boss


func is_immune_to_root_bind() -> bool:
	return is_boss() or (stats != null and stats.immune_to_root_bind)


func alert_pack(target: Node3D) -> void:
	if health.is_dead or target == null:
		return
	sensor.set_target(target, true)


func emit_vfx_event(event_name: StringName, payload: Dictionary = {}) -> void:
	combat_vfx_event.emit(event_name, payload)


func set_player_body_passthrough(enabled: bool) -> void:
	if health != null and health.is_dead:
		return
	if enabled:
		_pending_passthrough_restore = false
		if not _player_passthrough_active:
			_saved_collision_layer = collision_layer
			_saved_collision_mask = collision_mask
			_player_passthrough_active = true
		# Keep World floor/walls (bit 1), clear Player (bit 2) from mask and Enemy (bit 4) from layer
		# so CharacterBody3D capsules don't snag while Hitbox3D/Hurtbox3D (Area3D) remain 100% active.
		collision_mask = collision_mask & (~2)
		collision_layer = collision_layer & (~4)
	elif _player_passthrough_active:
		# Defer restoring solid collision until we are no longer overlapping the player's capsule
		# so Jolt Physics never snaps/teleports the enemy backward on re-enable.
		_pending_passthrough_restore = true
		_try_finish_passthrough_restore(0.0)


func _try_finish_passthrough_restore(delta: float) -> void:
	if not _player_passthrough_active or (health != null and health.is_dead):
		_pending_passthrough_restore = false
		return
	var target_player: Node3D = sensor.target if (sensor != null and sensor.has_valid_target()) else null
	if target_player == null and get_tree() != null:
		target_player = get_tree().get_first_node_in_group(&"player") as Node3D
	if target_player != null and is_instance_valid(target_player):
		var diff := global_position - target_player.global_position
		diff.y = 0.0
		var dist := diff.length()
		const MIN_CLEARANCE := 1.55
		if dist < MIN_CLEARANCE:
			if delta > 0.0:
				var push_dir := diff.normalized() if dist > 0.05 else movement.get_forward()
				global_position += push_dir * (3.5 * delta)
			return
	_pending_passthrough_restore = false
	_player_passthrough_active = false
	if _saved_collision_layer >= 0:
		collision_layer = _saved_collision_layer
	if _saved_collision_mask >= 0:
		collision_mask = _saved_collision_mask


func is_player_body_passthrough_active() -> bool:
	return _player_passthrough_active


func disable_combat_collisions() -> void:
	_player_passthrough_active = false
	_pending_passthrough_restore = false
	hurtbox.set_active(false)
	hurtbox.invulnerable = true
	# Keep World floor collision (layer 1) so dead enemies stay grounded instead of falling through the floor.
	collision_layer = 0
	collision_mask = 1 | HOLE_LAYER
	for hitbox in _find_hitboxes(self):
		hitbox.deactivate()


## Rolls or charges over other enemies instead of grinding to a halt against them.
func set_ally_body_passthrough(enabled: bool) -> void:
	if health.is_dead:
		return
	if enabled:
		collision_mask &= ~4
	else:
		collision_mask |= 4


## Living enemies touching a circle of `radius` around this one. With `direction` set, only those ahead.
func find_allies_within(radius: float, direction: Vector3 = Vector3.ZERO) -> Array[EnemyBase]:
	var found: Array[EnemyBase] = []
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as EnemyBase
		if other == null or other == self or other.health.is_dead:
			continue
		var offset := other.global_position - global_position
		if absf(offset.y) > 1.5:
			continue
		offset.y = 0.0
		if offset.length() <= radius and (direction == Vector3.ZERO or offset.dot(direction) >= 0.0):
			found.append(other)
	return found


## Virtual hook for enemy-specific initialization (e.g. wiring extra hitboxes).
func _on_enemy_ready() -> void:
	pass


## Virtual hook for enemy-specific hit reaction routing.
func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return


func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	if health.is_dead:
		return
	hit_flash.trigger_flash()
	hit_flash.jolt(hit_data.knockback_direction, JOLT[hit_data.hit_strength] * (0.35 if is_boss() else 1.0))
	health.apply_damage(hit_data)
	if not health.is_dead:
		_handle_non_lethal_hit(hit_data)


func _on_health_died(killing_hit: HitData) -> void:
	disable_combat_collisions()
	if state_machine.has_state(&"Death"):
		state_machine.transition_to(&"Death", {"hit_data": killing_hit})
	died.emit(self)


func _setup_overhead_health_bar() -> void:
	if overhead_health_bar != null:
		return
	overhead_health_bar = EnemyHealthBar3D.new()
	overhead_health_bar.name = "OverheadHealthBar3D"
	add_child(overhead_health_bar)
	overhead_health_bar.position = Vector3(0.0, _estimate_overhead_y(), 0.0)
	overhead_health_bar.bind_health(health)


func _setup_audio_controller() -> void:
	if audio_controller != null:
		return
	audio_controller = EnemyAudioController.new()
	audio_controller.name = "EnemyAudioController"
	add_child(audio_controller)
	audio_controller.setup(self)


func _estimate_overhead_y() -> float:
	if body_collision != null and body_collision.shape != null:
		var top_y := body_collision.position.y
		if body_collision.shape is CapsuleShape3D:
			top_y += (body_collision.shape as CapsuleShape3D).height * 0.5
		elif body_collision.shape is SphereShape3D:
			top_y += (body_collision.shape as SphereShape3D).radius
		elif body_collision.shape is BoxShape3D:
			top_y += (body_collision.shape as BoxShape3D).size.y * 0.5
		return top_y + 0.45
	return 1.6


func _on_health_damaged_vfx(amount: float, hit_data: HitData) -> void:
	if not show_floating_damage_numbers or get_parent() == null:
		return
	var spawn_pos := global_position + Vector3(0.0, _estimate_overhead_y() + 0.15, 0.0)
	var is_heavy := hit_data != null and hit_data.is_heavy()
	var is_bonus := health.damage_multiplier > 1.05
	FloatingDamageNumber3D.spawn_damage(get_parent(), spawn_pos, amount, is_heavy, is_bonus)


func _on_hurtbox_hit_deflected_vfx(_hit_data: HitData) -> void:
	if not show_floating_damage_numbers or get_parent() == null:
		return
	var spawn_pos := global_position + Vector3(0.0, _estimate_overhead_y() + 0.15, 0.0)
	FloatingDamageNumber3D.spawn_text(get_parent(), spawn_pos, "CLANG", Color.html("#E6F0FF"), 0.95)


func _on_state_machine_changed(from_state: StringName, to_state: StringName) -> void:
	if from_state.is_empty() or to_state.is_empty():
		return
	# Apply a brief breathing delay after finishing reactions, staggers, or recoveries
	# so enemies don't chain skills back-to-back instantaneously.
	if from_state in [
		&"Hit_React",
		&"Stagger_Knockback",
		&"DomeBreak_Stagger",
		&"Attack_Recovery",
		&"Attack_Reload",
		&"Charge_Brake",
		&"WallCrash_Recover",
		&"Uncurl_DizzyLoop",
		&"Nova_Recovery",
	]:
		start_state_delay()


func _find_hitboxes(node: Node) -> Array[Hitbox3D]:
	var result: Array[Hitbox3D] = []
	if node is Hitbox3D:
		result.append(node as Hitbox3D)
	for child in node.get_children():
		result.append_array(_find_hitboxes(child))
	return result
