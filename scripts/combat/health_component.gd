class_name HealthComponent
extends Node
## Manages enemy HP, damage application, threshold triggers (e.g. 50% glass-break / phase 2),
## and death state cleanly decoupled from AI and movement.

signal health_changed(current_health: float, max_health: float)
signal damaged(amount: float, hit_data: HitData)
signal threshold_crossed(threshold_ratio: float)
signal died(killing_hit: HitData)

@export var max_health: float = 40.0
@export var threshold_ratios: Array[float] = []

var current_health: float = 40.0
var damage_multiplier: float = 1.0
var is_dead: bool = false
var _crossed_thresholds: Dictionary = {}


func initialize(p_max_health: float) -> void:
	max_health = maxf(p_max_health, 1.0)
	current_health = max_health
	damage_multiplier = 1.0
	is_dead = false
	_crossed_thresholds.clear()
	health_changed.emit(current_health, max_health)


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
	var previous := current_health
	current_health = minf(current_health + amount, max_health)
	var gained := current_health - previous
	if gained > 0.0:
		health_changed.emit(current_health, max_health)
	return gained


func get_health_ratio() -> float:
	if max_health <= 0.0:
		return 0.0
	return current_health / max_health
