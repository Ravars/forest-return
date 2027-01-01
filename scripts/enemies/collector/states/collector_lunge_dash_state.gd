class_name CollectorLungeDashState
extends CollectorState
## Down the lane, saw first. Ends at a wall or at the end of the lane.

const SPEED := 19.0
const DAMAGE := 18.0

var _travelled: float = 0.0
var _last: Vector3 = Vector3.ZERO


func _begin(_context: Dictionary) -> void:
	_travelled = 0.0
	_last = collector.global_position
	collector.lunges_left -= 1
	play(&"Lunge_Dash", 0.04)
	collector.set_player_body_passthrough(true)
	collector.lunge_hitbox.activate(HitData.create(DAMAGE, HitData.HitStrength.HEAVY, 9.0, collector.lunge_direction, collector))
	SharedFx.dust_ring(host(), ground(), 0.6, Color(0.66, 0.6, 0.52, 0.7), 8, 2.5)


func exit() -> void:
	collector.lunge_hitbox.deactivate()
	collector.set_player_body_passthrough(false)
	collector.movement.halt_immediately()


func _tick(_delta: float) -> void:
	collector.movement.apply_impulse(collector.lunge_direction * SPEED, 0.0, 0.1)
	_travelled += collector.global_position.distance_to(_last)
	_last = collector.global_position
	if _travelled < CollectorLungeWindupState.LENGTH and elapsed < 0.8 and not collector.movement.has_hit_wall_along(collector.lunge_direction, 0.35):
		return
	var again := collector.lunges_left > 0 and collector.sensor.has_valid_target()
	state_machine.transition_to(&"Lunge_Windup" if again else &"Lunge_Stuck")
