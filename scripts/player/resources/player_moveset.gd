class_name PlayerMoveset
extends Resource
## What a weapon root replaces on its form: the swings, and what happens while the heavy attack is held.

@export var combo: Array[PlayerAttackData] = []
@export var dash: PlayerAttackData
@export var heavy: PlayerAttackData
## Strikes again and again while the heavy attack is held. Empty for most.
@export var hold: PlayerAttackData
## Further moves that only this root knows, found by their name.
@export var others: Array[PlayerAttackData] = []
## How far the swings look for an enemy to turn to. Zero keeps the form's own range.
@export_range(0.0, 12.0, 0.1) var aim_range: float = 0.0
