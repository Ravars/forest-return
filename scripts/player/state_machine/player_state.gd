class_name PlayerState
extends Node
## Base class for modular Player Tank combat and locomotion states.

var state_machine: PlayerStateMachine
var player: PlayerTank


func enter(_context: Dictionary = {}) -> void:
	pass


func exit() -> void:
	pass


func update(_delta: float) -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


func has_super_armor() -> bool:
	return false
