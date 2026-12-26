class_name AcidMossPuddle
extends Area3D
## Ground area-denial hazard spawned by The Mulch-Spitter's lobbed sludge glob.
## Applies Slow to overlapping player targets and auto-expires after `duration`.
## With `serves_player` (gold) it slows and eats at enemies instead. Isopods rolling through it and
## Weed-Wackers charging through it carry the sludge on: see SludgeCarrier.

signal target_slow_started(target: Node, slow_multiplier: float)
signal target_slow_ended(target: Node)
signal puddle_expired(puddle: AcidMossPuddle)

const GROUP := &"sludge_puddle"
const COLOR_SLUDGE := Color("#9BD12F")
const COLOR_OIL := Color("#2A3314")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_GOLD_OIL := Color("#6B5A1A")

@export var radius: float = 2.1
@export var duration: float = 6.0
@export_range(0.1, 1.0, 0.05) var slow_multiplier: float = 0.55
@export var tick_damage: float = 5.0
@export var tick_interval: float = 0.75

@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var puddle_mesh: MeshInstance3D = $PuddleMesh
@onready var rim_mesh: MeshInstance3D = $RimMesh

var _elapsed: float = 0.0
var _slowed_targets: Array[Node] = []
var _tick_timers: Dictionary = {}
## Drips are thin: they slow, but do not burn and do not stick to other enemies again.
var is_drip: bool = false
var serves_player: bool = false
var attack: MulchSpitterAttackData = null
## Instance id -> seconds to its next damage tick. Never keyed by the enemy itself: looping over a
## Dictionary that holds two freed objects as keys never ends.
var _slowed_enemies: Dictionary = {}


static func spawn(host: Node, at: Vector3, p_attack: MulchSpitterAttackData, p_radius: float, p_duration: float, p_serves_player: bool, p_is_drip: bool = false) -> AcidMossPuddle:
	if host == null or p_attack == null or p_attack.puddle_scene == null:
		return null
	var puddle := p_attack.puddle_scene.instantiate() as AcidMossPuddle
	puddle.configure(p_radius, p_duration, p_attack.puddle_slow_multiplier)
	puddle.attack = p_attack
	puddle.serves_player = p_serves_player
	puddle.is_drip = p_is_drip
	if p_is_drip:
		puddle.tick_damage = 0.0
	host.add_child(puddle)
	puddle.global_position = at
	puddle._draw_surface()
	return puddle


func _ready() -> void:
	add_to_group(GROUP)
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_apply_radius()


func configure(p_radius: float, p_duration: float, p_slow_multiplier: float) -> void:
	radius = maxf(p_radius, 0.25)
	duration = maxf(p_duration, 0.1)
	slow_multiplier = clampf(p_slow_multiplier, 0.1, 1.0)
	if is_inside_tree():
		_apply_radius()


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_process_damage_ticks(delta)
	_process_enemies(delta)
	if _elapsed >= duration:
		_clear_all_slows()
		puddle_expired.emit(self)
		queue_free()


func _process_damage_ticks(delta: float) -> void:
	if tick_damage <= 0.0 or _slowed_targets.is_empty():
		return
	for target in _slowed_targets.duplicate():
		if not is_instance_valid(target):
			_slowed_targets.erase(target)
			_tick_timers.erase(target)
			continue
		var t := float(_tick_timers.get(target, 0.35)) - delta
		if t <= 0.0:
			t = maxf(tick_interval, 0.2)
			var hb := target.get_node_or_null("Hurtbox3D") as Hurtbox3D
			if hb != null:
				var hit := HitData.create(tick_damage, HitData.HitStrength.LIGHT, 0.0, Vector3.ZERO, self)
				hb.receive_hit(hit)
		_tick_timers[target] = t


func covers(world_position: Vector3, margin: float = 0.0) -> bool:
	var offset := world_position - global_position
	return absf(offset.y) < 0.8 and Vector2(offset.x, offset.z).length() <= radius + margin


## Measured by distance: charging enemies leave their collision layer, so the area cannot see them.
func _process_enemies(delta: float) -> void:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.health.is_dead or _flies_over(enemy):
			continue
		var inside := covers(enemy.global_position)
		if inside and not is_drip and attack != null:
			SludgeCarrier.smear(enemy, self)
		if not serves_player:
			continue
		var id := enemy.get_instance_id()
		if not inside:
			if _slowed_enemies.erase(id):
				enemy.movement.remove_slow(self)
			continue
		if not _slowed_enemies.has(id):
			enemy.movement.apply_slow(slow_multiplier, self)
			_slowed_enemies[id] = tick_interval
		_slowed_enemies[id] -= delta
		if _slowed_enemies[id] <= 0.0 and not is_drip:
			_slowed_enemies[id] = tick_interval
			# Straight to its health: a tick must not make it flinch.
			enemy.health.apply_damage(HitData.create(attack.friendly_tick_damage, HitData.HitStrength.LIGHT, 0.0, Vector3.ZERO, self))


## These keep their body on the floor while only their model flies, so height cannot tell.
static func _flies_over(enemy: EnemyBase) -> bool:
	var script: Script = enemy.get_script() as Script
	if script == null:
		return false
	var cname := script.get_global_name()
	return cname == &"CrateDropperEnemy" or cname == &"GlasswingSkimmerEnemy"


func _exit_tree() -> void:
	for id: int in _slowed_enemies:
		var enemy := instance_from_id(id) as EnemyBase
		if enemy != null and enemy.movement != null:
			enemy.movement.remove_slow(self)
	_slowed_enemies.clear()


## Inked, bubbling surface in place of the scene's two flat discs.
func _draw_surface() -> void:
	puddle_mesh.visible = false
	rim_mesh.visible = false
	var surface := CentipedeFx.puddle(self, global_position, radius, duration, COLOR_GOLD if serves_player else COLOR_SLUDGE, COLOR_GOLD_OIL if serves_player else COLOR_OIL, 0.75 if is_drip else 1.0)
	surface.position.y = 0.05


func get_slowed_targets() -> Array[Node]:
	return _slowed_targets


func _apply_radius() -> void:
	if collision_shape != null and collision_shape.shape is CylinderShape3D:
		var cyl := collision_shape.shape.duplicate() as CylinderShape3D
		cyl.radius = radius
		collision_shape.shape = cyl
	if puddle_mesh != null:
		puddle_mesh.scale = Vector3(radius, 1.0, radius)
	if rim_mesh != null:
		rim_mesh.scale = Vector3(radius * 1.08, 1.0, radius * 1.08)


func _on_area_entered(area: Area3D) -> void:
	var target := _resolve_target(area)
	if target != null:
		_add_slow_target(target)


func _on_area_exited(area: Area3D) -> void:
	var target := _resolve_target(area)
	if target != null:
		_remove_slow_target(target)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group(&"player"):
		_add_slow_target(body)


func _on_body_exited(body: Node3D) -> void:
	if body in _slowed_targets:
		_remove_slow_target(body)


func _resolve_target(area: Area3D) -> Node:
	if area is Hurtbox3D:
		var owner_node := (area as Hurtbox3D).owner_entity
		if owner_node != null and owner_node.is_in_group(&"player"):
			return owner_node
	if area.get_parent() != null and area.get_parent().is_in_group(&"player"):
		return area.get_parent()
	return null


func _add_slow_target(target: Node) -> void:
	if serves_player or target in _slowed_targets:
		return
	_slowed_targets.append(target)
	_tick_timers[target] = 0.35
	if target.has_method(&"apply_slow"):
		target.call(&"apply_slow", slow_multiplier, self)
	target_slow_started.emit(target, slow_multiplier)


func _remove_slow_target(target: Node) -> void:
	if not (target in _slowed_targets):
		return
	_slowed_targets.erase(target)
	_tick_timers.erase(target)
	if is_instance_valid(target) and target.has_method(&"remove_slow"):
		target.call(&"remove_slow", self)
	target_slow_ended.emit(target)


func _clear_all_slows() -> void:
	var copy := _slowed_targets.duplicate()
	for target in copy:
		_remove_slow_target(target)
