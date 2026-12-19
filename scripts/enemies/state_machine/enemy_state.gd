class_name EnemyState
extends Node
## Base class for modular enemy AI states.
## Each state encapsulates one animation-driven combat phase.

var state_machine: EnemyStateMachine
var enemy: EnemyBase


func enter(_context: Dictionary = {}) -> void:
	pass


func exit() -> void:
	pass


func update(_delta: float) -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


## Override to customize how this state reacts to incoming hits.
## Return true if this state handled the hit (preventing default AI routing).
func on_hit_received(_hit_data: HitData) -> bool:
	return false


func can_be_interrupted_by_light_hit() -> bool:
	return true


func can_be_interrupted_by_heavy_hit() -> bool:
	return true
