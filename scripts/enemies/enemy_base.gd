class_name EnemyBase
extends CharacterBody3D
## Thin coordinator node for all Forest Return enemies.
## Composes Stats, Health, Movement, AnimationController, TargetSensor,
## HitFlashController, Hurtbox3D, and EnemyStateMachine without monolithic logic.

signal combat_vfx_event(event_name: StringName, payload: Dictionary)
signal died(enemy: EnemyBase)

@export var stats: EnemyStats
@export var model_root_path: NodePath = ^"Visuals"

@onready var health: HealthComponent = $HealthComponent
@onready var movement: EnemyMovement = $EnemyMovement
@onready var anim_controller: EnemyAnimationController = $EnemyAnimationController
@onready var sensor: EnemyTargetSensor = $EnemyTargetSensor
@onready var hit_flash: HitFlashController = $HitFlashController
@onready var hurtbox: Hurtbox3D = $Hurtbox3D
@onready var state_machine: EnemyStateMachine = $EnemyStateMachine
@onready var body_collision: CollisionShape3D = $CollisionShape3D

var model_root: Node3D = null
var _attack_cooldown_remaining: float = 0.0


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
	if not health.died.is_connected(_on_health_died):
		health.died.connect(_on_health_died)

	_on_enemy_ready()
	state_machine.setup(self)


func _process(delta: float) -> void:
	if _attack_cooldown_remaining > 0.0:
		_attack_cooldown_remaining = maxf(_attack_cooldown_remaining - delta, 0.0)
	state_machine.update(delta)


func _physics_process(delta: float) -> void:
	if not health.is_dead:
		sensor.update_sensor()
	state_machine.physics_update(delta)
	movement.step_physics(delta)


func start_attack_cooldown(duration: float) -> void:
	_attack_cooldown_remaining = maxf(duration, 0.0)


func is_attack_ready() -> bool:
	return _attack_cooldown_remaining <= 0.0


func alert_pack(target: Node3D) -> void:
	if health.is_dead or target == null:
		return
	sensor.set_target(target, true)


func emit_vfx_event(event_name: StringName, payload: Dictionary = {}) -> void:
	combat_vfx_event.emit(event_name, payload)


func disable_combat_collisions() -> void:
	hurtbox.set_active(false)
	hurtbox.invulnerable = true
	# Keep World floor collision (layer 1) so dead enemies stay grounded instead of falling through the floor.
	collision_layer = 0
	collision_mask = 1
	for hitbox in _find_hitboxes(self):
		hitbox.deactivate()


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
	health.apply_damage(hit_data)
	if not health.is_dead:
		_handle_non_lethal_hit(hit_data)


func _on_health_died(killing_hit: HitData) -> void:
	disable_combat_collisions()
	if state_machine.has_state(&"Death"):
		state_machine.transition_to(&"Death", {"hit_data": killing_hit})
	died.emit(self)


func _find_hitboxes(node: Node) -> Array[Hitbox3D]:
	var result: Array[Hitbox3D] = []
	if node is Hitbox3D:
		result.append(node as Hitbox3D)
	for child in node.get_children():
		result.append_array(_find_hitboxes(child))
	return result
