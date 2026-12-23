class_name CentipedeMandibleSnapLungeState
extends CentipedeState
## Rears back over a lane on the floor, locks its aim late, then snaps forward.
## Chains more snaps in later phases. Missing into a wall ends in Wall_Crash.

const CLIP := &"Mandible_SnapLunge"
const CLIP_STRIKE := 0.25
const AIM_LOCK := 0.72
const CHAIN_DELAY := 0.55

var _dir: Vector3 = Vector3.FORWARD
var _snaps_left: int = 0
var _struck: bool = false


## Context: "snaps_left" continues a chain, "finisher" marks the end of a Slither Rush.
func _begin(context: Dictionary) -> void:
	_struck = false
	var windup: float = phase_value(data.mandible_windup)
	if context.has("snaps_left"):
		_snaps_left = context["snaps_left"]
		windup *= data.mandible_chain_windup_scale
	elif context.get("finisher", false):
		_snaps_left = 0
	else:
		_snaps_left = int(phase_value(data.mandible_chain)) - 1
		boss.ai.begin_attack(name, data.mandible_cooldown)
	_dir = aim_direction()
	boss.set_player_body_passthrough(true)
	boss.play_windup(CLIP, CLIP_STRIKE, windup)


func exit() -> void:
	boss.mandible_hitbox.deactivate()
	boss.set_player_body_passthrough(false)


func _tick(delta: float) -> void:
	var windup := boss.attack_windup
	if elapsed < windup:
		if elapsed < windup * AIM_LOCK:
			_dir = aim_direction()
		boss.movement.face_direction(_dir, delta, 2.6)
		return

	if not _struck:
		_struck = true
		_dir = boss.movement.get_forward()
		boss.play_strike(CLIP)
		boss.movement.apply_impulse(_dir * data.mandible_lunge_speed, 0.0, data.mandible_lunge_friction)
		boss.mandible_hitbox.activate(HitData.create(data.mandible_damage, HitData.HitStrength.HEAVY, 9.0, _dir, boss))

	var since := elapsed - windup
	if since < data.mandible_active_time:
		if boss.is_wall_ahead(_dir):
			state_machine.transition_to(&"Wall_Crash")
		return
	boss.mandible_hitbox.deactivate()
	if since < CHAIN_DELAY:
		return
	if _snaps_left > 0 and boss.sensor.has_valid_target():
		state_machine.transition_to(name, {"snaps_left": _snaps_left - 1}, true)
	else:
		boss.finish_attack()
