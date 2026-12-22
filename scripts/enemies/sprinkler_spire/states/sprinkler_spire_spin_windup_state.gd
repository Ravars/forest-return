extends EnemyState
## 0.7s Windup telegraph: nozzles rattle and 3 lime floor lines show starting fire angles.

var spire: SprinklerSpireEnemy
var _timer: float = 0.0


func enter(_data: Dictionary = {}) -> void:
	spire = enemy as SprinklerSpireEnemy
	spire.is_overheated = false
	spire.movement.halt_immediately()
	_timer = spire.turret_data.windup_duration
	if spire.sensor.has_valid_target():
		var dir: Vector3 = spire.sensor.get_direction_to_target()
		spire.current_spin_angle = atan2(dir.x, dir.z)
	spire.show_telegraph_lines(spire.current_spin_angle)
	spire.anim_controller.play(&"Spin_Windup", 0.08)


func exit() -> void:
	if spire != null:
		spire.clear_telegraph_lines()


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		state_machine.transition_to(&"Spin_FireLoop")
