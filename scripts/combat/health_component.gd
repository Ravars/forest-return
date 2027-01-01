class_name HealthComponent
extends Node
## Manages enemy HP, damage application, threshold triggers (e.g. 50% glass-break / phase 2),
## and death state cleanly decoupled from AI and movement.

signal health_changed(current_health: float, max_health: float)
signal damaged(amount: float, hit_data: HitData)
signal threshold_crossed(threshold_ratio: float)
## Healing that found no wound to close.
signal overhealed(amount: float)
signal died(killing_hit: HitData)

@export var max_health: float = 40.0
@export var threshold_ratios: Array[float] = []

var current_health: float = 40.0
## Damage taken. Setting it changes this enemy's own state bonus (stunned, exposed...);
## reading it gives that bonus times every modifier other things put on it.
var damage_multiplier: float:
	get:
		return _own_multiplier * _modifier_product()
	set(value):
		_own_multiplier = value
var _own_multiplier: float = 1.0
var _damage_modifiers: Dictionary = {} # source instance id -> {"kind", "value"}
## Share added to every heal.
var healing_bonus: float = 0.0
var is_dead: bool = false
var _crossed_thresholds: Dictionary = {}


func initialize(p_max_health: float) -> void:
	max_health = maxf(p_max_health, 1.0)
	current_health = max_health
	damage_multiplier = 1.0
	_damage_modifiers.clear()
	is_dead = false
	_crossed_thresholds.clear()
	health_changed.emit(current_health, max_health)


## A shield, acid or curse from outside. Each `source` holds one; of the same `kind` only the strongest counts.
func set_damage_modifier(source: Object, kind: StringName, value: float) -> void:
	_damage_modifiers[source.get_instance_id()] = {"kind": kind, "value": value}


func clear_damage_modifier(source: Object) -> void:
	_damage_modifiers.erase(source.get_instance_id())


func _modifier_product() -> float:
	var strongest: Dictionary = {}
	for entry: Dictionary in _damage_modifiers.values():
		var held: float = strongest.get(entry["kind"], 1.0)
		if absf(entry["value"] - 1.0) >= absf(held - 1.0):
			strongest[entry["kind"]] = entry["value"]
	var product := 1.0
	for value: float in strongest.values():
		product *= value
	return product


func apply_damage(hit_data: HitData) -> float:
	if is_dead or hit_data == null:
		return 0.0

	var amount := maxf(hit_data.damage * maxf(damage_multiplier, 0.0), 0.0)
	if amount <= 0.0:
		return 0.0

	var previous_ratio := get_health_ratio()
	current_health = maxf(current_health - amount, 0.0)
	var new_ratio := get_health_ratio()

	health_changed.emit(current_health, max_health)
	damaged.emit(amount, hit_data)

	for ratio in threshold_ratios:
		if not _crossed_thresholds.has(ratio) and previous_ratio > ratio and new_ratio <= ratio:
			_crossed_thresholds[ratio] = true
			threshold_crossed.emit(ratio)

	if current_health <= 0.0:
		is_dead = true
		died.emit(hit_data)

	return amount


func heal(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	amount *= 1.0 + healing_bonus
	var previous := current_health
	current_health = minf(current_health + amount, max_health)
	var gained := current_health - previous
	if gained > 0.0:
		health_changed.emit(current_health, max_health)
	if amount - gained > 0.01:
		overhealed.emit(amount - gained)
	return gained


func get_health_ratio() -> float:
	if max_health <= 0.0:
		return 0.0
	return current_health / max_health
