class_name EnemyWaveConfig
extends Resource
## Defines a single wave of enemies within a room encounter.

@export var wave_name: String = "Wave"
@export var entries: Array[EnemyWaveEntry] = []
@export_range(0.0, 3.0, 0.05) var delay_before_wave: float = 0.45
