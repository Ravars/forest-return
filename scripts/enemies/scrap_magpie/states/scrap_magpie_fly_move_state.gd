class_name ScrapMagpieFlyMoveState
extends EnemyState
## Empty beak: heads for the nearest scrap. Finding none, circles for a moment and then digs some up.

const GRAB_REACH := 0.75
const WALL_CHECK := 0.6

var _without_scrap: float = 0.0
var _next_check: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_without_scrap = 0.0
	_next_check = WALL_CHECK
	(enemy as ScrapMagpieEnemy).fly()
	enemy.anim_controller.play(&"Fly_Move", 0.15)


func physics_update(delta: float) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	if magpie.is_loaded:
		state_machine.transition_to(&"Carry_Move")
		return
	if not magpie.ai.should_pursue():
		state_machine.transition_to(&"Idle")
		return
	var pile := magpie.ai.find_scrap()
	if pile != null:
		_without_scrap = 0.0
		var to_pile := (pile.global_position - magpie.global_position) * Vector3(1, 0, 1)
		if to_pile.length() <= GRAB_REACH:
			state_machine.transition_to(&"Swoop_Grab", {"pile": pile})
			return
		magpie.ai.steer(to_pile, 1.0, delta, to_pile.length() < 1.6)
		return
	_without_scrap += delta
	if _without_scrap >= magpie.magpie_data.scratch_after and magpie.is_attack_ready() and magpie.ai.has_floor_to_scratch():
		state_machine.transition_to(&"Scratch")
		return
	_next_check -= delta
	if _next_check <= 0.0:
		_next_check = WALL_CHECK
		magpie.ai.notice_wall()
	magpie.ai.steer(magpie.ai.compute_circle_direction(), 0.8, delta)
