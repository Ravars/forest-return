extends EnemyState
## Active rotating bullet-fan: spins ~2 full rotations firing 3 staggered spiraling lime streams.

var spire: SprinklerSpireEnemy
var _remaining: float = 0.0
var _shot_timer: float = 0.0


func enter(_data: Dictionary = {}) -> void:
	spire = enemy as SprinklerSpireEnemy
	spire.movement.halt_immediately()
	_remaining = spire.turret_data.fire_duration
	_shot_timer = 0.0
	spire.anim_controller.play(&"Spin_FireLoop", 0.08)


func physics_update(delta: float) -> void:
	spire.current_spin_angle = fmod(spire.current_spin_angle + spire.turret_data.spin_speed_rad * delta, TAU)
	if spire.model_root != null:
		spire.model_root.rotation.y = spire.current_spin_angle

	_shot_timer -= delta
	if _shot_timer <= 0.0:
		_shot_timer = maxf(spire.turret_data.shot_interval, 0.08)
		spire.fire_nozzle_volley()

	_remaining -= delta
	if _remaining <= 0.0:
		state_machine.transition_to(&"Overheat_Vent")
