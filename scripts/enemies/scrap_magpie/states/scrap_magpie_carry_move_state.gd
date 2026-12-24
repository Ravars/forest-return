class_name ScrapMagpieCarryMoveState
extends EnemyState
## Full beak: takes the scrap to a hungry Compactor, or to the player's head.
## Too heavy to swerve: flying into cover catches the magnet.

const FEED_REACH := 0.7

var _repath: float = 0.0
var _customer: CompactorEnemy = null


func enter(_context: Dictionary = {}) -> void:
	_repath = 0.0
	_customer = null
	(enemy as ScrapMagpieEnemy).fly()
	enemy.anim_controller.play(&"Carry_Move", 0.12)


func physics_update(delta: float) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	if not magpie.is_loaded:
		state_machine.transition_to(&"Fly_Move")
		return
	if not magpie.ai.should_pursue():
		state_machine.transition_to(&"Idle")
		return
	var metal := magpie.ai.find_caught_metal()
	if metal != null:
		state_machine.transition_to(&"Beak_Stuck", {"on_cover": true})
		return
	_repath -= delta
	if _repath <= 0.0 or not is_instance_valid(_customer) or _customer.health.is_dead or _customer.is_crammed:
		_repath = 0.4
		_customer = magpie.ai.find_customer()
	var speed := magpie.magpie_data.loaded_speed
	if _customer != null:
		var to_customer := (_customer.global_position - magpie.global_position) * Vector3(1, 0, 1)
		if to_customer.length() <= FEED_REACH:
			state_machine.transition_to(&"Feed_Drop", {"customer": _customer})
			return
		# Quick enough to catch one that is on the move.
		magpie.ai.steer(to_customer, maxf(speed, 1.0), delta, to_customer.length() < 1.6)
		return
	if magpie.ai.should_start_bomb():
		state_machine.transition_to(&"Bomb_Windup")
		return
	if magpie.sensor.get_distance_to_target() > magpie.magpie_data.bomb_range * 0.8:
		magpie.ai.steer(magpie.sensor.get_direction_to_target(), speed, delta)
	else:
		magpie.ai.steer(magpie.ai.compute_circle_direction(), speed, delta)
