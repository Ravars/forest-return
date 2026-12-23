class_name ScrapIsopodAIController
extends Node
## Dedicated AI decision, armor-crack, and deflection routing controller for The Scrap-Isopod.

var isopod: ScrapIsopodEnemy


func setup(p_isopod: ScrapIsopodEnemy) -> void:
	isopod = p_isopod


func should_pursue() -> bool:
	return isopod != null and isopod.sensor.is_aggroed and isopod.sensor.has_valid_target()


## Close range answer: hop and slam. Never more than twice in a row, so it always returns to rolling.
func should_start_slam() -> bool:
	if not should_pursue() or not isopod.is_attack_ready() or isopod.slams_in_a_row >= 2:
		return false
	return isopod.sensor.get_distance_to_target() <= isopod.roll_attack.slam_trigger_range


func should_start_curl() -> bool:
	if not should_pursue() or not isopod.is_attack_ready():
		return false
	return isopod.sensor.get_distance_to_target() <= isopod.roll_attack.trigger_range


func compute_skitter_direction() -> Vector3:
	if not should_pursue():
		return Vector3.ZERO
	var to_target := isopod.sensor.get_direction_to_target()
	var sep := isopod.movement.compute_pack_separation()
	var combined := to_target + sep
	combined.y = 0.0
	return combined.normalized() if combined.length_squared() > 0.0001 else to_target


func route_hit_reaction(hit_data: HitData) -> void:
	if isopod == null or isopod.health.is_dead:
		return
	var current := isopod.state_machine.current_state
	if current == null:
		return
	var state_name := current.name

	# Strong / Heavy strike while curled cracks its shell immediately into Uncurl_DizzyLoop!
	if state_name in [&"Roll_ChargeWindup", &"Roll_AttackLoop", &"Roll_Deflect", &"Slam_Windup"]:
		if hit_data.is_heavy():
			isopod.shell_cracked.emit()
			isopod.emit_vfx_event(&"shell_crack_flip", {"color": Color.html("#FFE14D")})
			isopod.state_machine.transition_to(&"Uncurl_DizzyLoop", {"cracked_by_heavy": true, "hit_data": hit_data}, true)
		return

	# Heavy hit before plates finish locking in Curl_Enter interrupts into Hit_React.
	if state_name == &"Curl_Enter":
		if hit_data.is_heavy():
			isopod.state_machine.transition_to(&"Hit_React", {"hit_data": hit_data}, true)
		return

	# Uncurled states flinch normally.
	if current.can_be_interrupted_by_light_hit():
		isopod.state_machine.transition_to(&"Hit_React", {"hit_data": hit_data}, true)


func handle_deflected_hit(hit_data: HitData) -> void:
	if isopod == null or isopod.health.is_dead:
		return
	if isopod.state_machine.get_current_state_name() == &"Roll_AttackLoop":
		isopod.bat_away(hit_data)
		isopod.state_machine.transition_to(&"Roll_Deflect", {}, true)
