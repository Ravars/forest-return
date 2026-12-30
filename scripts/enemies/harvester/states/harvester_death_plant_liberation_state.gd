class_name HarvesterDeathPlantLiberationState
extends HarvesterState
## The machine dies, the dome opens and the plant rises out of it.
## Emits plant_liberated so the arena unlocks the Floor 2 elevator.

var _liberated: bool = false
var _duration: float = 0.0


func _begin(_context: Dictionary) -> void:
	_liberated = false
	boss.set_damage_bonus(1.0)
	boss.frees_plant = BossShutdown.is_first_victory(boss)
	_duration = data.death_liberation_duration if boss.frees_plant else BossShutdown.DURATION
	if not boss.frees_plant:
		BossShutdown.play(boss, &"Stagger_Overheat", 0.45, 3.0)
		return
	boss.anim_controller.play_scaled_to_duration(&"Death_PlantLiberation", data.death_liberation_duration, 0.05, true)


func _tick(_delta: float) -> void:
	if not _liberated and elapsed >= _duration:
		_liberated = true
		boss.plant_liberated.emit(boss)
