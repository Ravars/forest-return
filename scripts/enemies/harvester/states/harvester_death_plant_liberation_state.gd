class_name HarvesterDeathPlantLiberationState
extends EnemyState
## 2.60s Defeat & Floor 1 Plant Liberation Ending.
## Emits plant_liberated so the Boss Arena opens the Floor 2 elevator gate!

var _elapsed: float = 0.0
var _liberated: bool = false


func enter(_context: Dictionary = {}) -> void:
	var boss := enemy as HarvesterBoss
	_elapsed = 0.0
	_liberated = false
	boss.health.damage_multiplier = 1.0
	boss.movement.halt_immediately()
	boss.anim_controller.play_scaled_to_duration(
		&"Death_PlantLiberation",
		boss.boss_data.death_liberation_duration,
		0.06,
		true
	)
	boss.emit_vfx_event(&"harvester_death_plant_liberation", {
		"mist_color": Color.html("#5CE1E6"),
		"plant_color": Color.html("#2ECC71"),
	})


func physics_update(delta: float) -> void:
	if _liberated:
		return
	var boss := enemy as HarvesterBoss
	_elapsed += delta
	if _elapsed >= boss.boss_data.death_liberation_duration:
		_liberated = true
		boss.plant_liberated.emit(boss)
