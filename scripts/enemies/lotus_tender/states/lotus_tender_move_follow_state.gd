class_name LotusTenderMoveFollowState
extends EnemyState
## Walks to a wounded friend and stands behind it, then opens the ring there. Alone it backs away from the player.

var _walked: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	_walked = 0.0
	enemy.anim_controller.play(&"Move_SpiderWalk", 0.15)


func exit() -> void:
	enemy.movement.stop_horizontal()


func physics_update(delta: float) -> void:
	var tender := enemy as LotusTenderEnemy
	var data := tender.tender_data
	_walked += delta
	if not tender.is_engaged():
		state_machine.transition_to(&"Idle")
		return
	if tender.wants_swipe():
		state_machine.transition_to(&"Pollen_Swipe")
		return
	var player := tender.sensor.target.global_position
	var ward := tender.find_ward()
	var goal := tender.global_position
	if ward != null:
		var behind := ward.global_position - player
		behind.y = 0.0
		goal = ward.global_position + behind.normalized() * data.follow_distance * 0.6
	elif tender.sensor.get_distance_to_target() < data.player_distance:
		goal = tender.global_position - tender.sensor.get_direction_to_target() * 2.0
	var to_goal := goal - tender.global_position
	to_goal.y = 0.0
	var arrived := to_goal.length() < 0.7 or (ward != null and tender._flat_distance(ward) <= data.follow_distance)
	if tender.is_attack_ready() and (arrived or _walked >= data.max_walk_time):
		state_machine.transition_to(&"Sanctuary_Open")
		return
	if to_goal.length() < 0.4:
		tender.movement.stop_horizontal()
		tender.anim_controller.play(&"Idle", 0.2)
	else:
		tender.anim_controller.play(&"Move_SpiderWalk", 0.15)
		tender.movement.set_move_direction(to_goal.normalized() + tender.movement.compute_pack_separation() * 0.4)
	tender.movement.face_direction(tender.sensor.get_direction_to_target(), delta)
