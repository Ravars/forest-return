class_name AcidMossPuddle
extends Area3D
## Ground area-denial hazard spawned by The Mulch-Spitter's lobbed sludge glob.
## Applies Slow to overlapping player targets and auto-expires after `duration`.

signal target_slow_started(target: Node, slow_multiplier: float)
signal target_slow_ended(target: Node)
signal puddle_expired(puddle: AcidMossPuddle)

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


func _ready() -> void:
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
	if target in _slowed_targets:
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
