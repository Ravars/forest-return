extends EnemyState
## Low-ready stance between shots. Turns towards the player and decides whether to walk or aim.

const THINK_INTERVAL := 0.35

var rifleman: ThornRiflemanEnemy
var _think: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	rifleman = enemy as ThornRiflemanEnemy
	rifleman.movement.stop_horizontal()
	rifleman.anim_controller.play(&"Idle", 0.16)
	_think = 0.10


func physics_update(delta: float) -> void:
	if not rifleman.ai.is_engaged():
		return
	rifleman.movement.face_direction(rifleman.get_aim_direction(), delta)
	_think -= delta
	if _think > 0.0:
		return
	_think = THINK_INTERVAL
	rifleman.bank = rifleman.ai.find_bank()
	if rifleman.bank != null:
		state_machine.transition_to(&"Aim_LaserTrack")
		return
	if not rifleman.ai.is_position_good():
		var point := rifleman.ai.find_vantage_point()
		if point != Vector3.INF:
			state_machine.transition_to(&"Move_Reposition", {"point": point})
			return
	if rifleman.ai.should_start_aim():
		state_machine.transition_to(&"Aim_LaserTrack")
