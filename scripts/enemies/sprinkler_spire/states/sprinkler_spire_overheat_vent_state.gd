extends EnemyState
## 1.4s Overheat Vent punish window: exposed brass core takes bonus damage.

var spire: SprinklerSpireEnemy
var _timer: float = 0.0


func enter(_data: Dictionary = {}) -> void:
	spire = enemy as SprinklerSpireEnemy
	spire.is_overheated = true
	spire.movement.halt_immediately()
	_timer = spire.turret_data.overheat_duration
	spire.anim_controller.play(&"Overheat_Vent", 0.08)
	spire.overheat_started.emit()


func exit() -> void:
	if spire != null:
		spire.is_overheated = false


func physics_update(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		spire.start_attack_cooldown(spire.turret_data.attack_cooldown)
		state_machine.transition_to(&"Idle")
