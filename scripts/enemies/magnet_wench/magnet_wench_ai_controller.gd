class_name MagnetWenchAIController
extends Node
## AI decision controller for N3 The Magnet-Wench.
## Stationary grapple winch: tracks target angle and launches chain hook when target
## is within [min_hook_range, max_hook_range].

var enemy: MagnetWenchEnemy


func setup(p_enemy: MagnetWenchEnemy) -> void:
	enemy = p_enemy


func should_start_hook() -> bool:
	if enemy == null or enemy.health.is_dead:
		return false
	if not enemy.is_attack_ready():
		return false
	if not enemy.sensor.is_aggroed or not enemy.sensor.has_valid_target():
		return false
	var dist := enemy.sensor.get_distance_to_target()
	return dist >= enemy.hook_data.min_hook_range and dist <= enemy.hook_data.max_hook_range
