class_name SprinklerSpireAIController
extends Node
## AI decision controller for N1 The Sprinkler-Spire.
## Stationary turret: watches for target in range, initiates 3-stream spiral spin,
## and respects cooldowns / state transition delays.

var enemy: SprinklerSpireEnemy


func setup(p_enemy: SprinklerSpireEnemy) -> void:
	enemy = p_enemy


func should_start_spin() -> bool:
	if enemy == null or enemy.health.is_dead:
		return false
	if not enemy.is_attack_ready():
		return false
	if not enemy.sensor.is_aggroed or not enemy.sensor.has_valid_target():
		return false
	return enemy.sensor.get_distance_to_target() <= enemy.turret_data.fire_range
