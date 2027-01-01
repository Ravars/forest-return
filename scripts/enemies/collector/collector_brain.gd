class_name CollectorBrain
extends Node
## Picks the Collector's next attack from the meeting, its health and the distance. It avoids its last two.

const CLOSE := 3.4
const PAUSE: Array[float] = [1.25, 1.1, 1.0, 0.9]
const RAGE_PAUSE := 0.75
## Shares of health at which it drinks from the sprout, once each.
const DRAIN_AT: Array[float] = [0.7, 0.35]
## attack -> [first meeting, last meeting, nearest, farthest]
const ATTACKS := {
	&"Combo": [0, 3, 0.0, 5.0],
	&"Sweep": [0, 3, 0.0, 3.4],
	&"Lunge_Windup": [0, 3, 3.0, 9.0],
	&"Hook": [0, 1, 4.0, 10.5],
	&"Disc": [1, 3, 3.5, 11.0],
	&"Bombs": [1, 2, 4.0, 14.0],
	&"Leap": [3, 3, 4.0, 16.0],
}

## Setting it pushes the one before back.
var last_attack: StringName = &"":
	set(value):
		if value != last_attack: # A second lunge in a row is still the same attack.
			_attack_before = last_attack
		last_attack = value
var _attack_before: StringName = &""
var _collector: CollectorEnemy = null
var _drains_done: int = 0


func setup(collector: CollectorEnemy) -> void:
	_collector = collector
	# It does not drink again for wounds it already had when it came.
	while _drains_done < DRAIN_AT.size() and collector.health.get_health_ratio() <= DRAIN_AT[_drains_done]:
		_drains_done += 1


func pause() -> float:
	return PAUSE[_collector.stage] * (RAGE_PAUSE if _collector.enraged else 1.0)


## Everything it could do now at this distance.
func options(distance: float) -> Array[StringName]:
	var found: Array[StringName] = []
	for attack: StringName in ATTACKS:
		var rule: Array = ATTACKS[attack]
		if _collector.stage >= rule[0] and _collector.stage <= rule[1] and distance >= rule[2] and distance <= rule[3]:
			found.append(attack)
	for attack: StringName in [last_attack, _attack_before]:
		if found.size() > 1:
			found.erase(attack)
	return found


## The next state, or an empty name while it should keep walking.
func pick() -> StringName:
	var share := _collector.health.get_health_ratio()
	if not _collector.sensor.has_valid_target():
		return &""
	if share <= CollectorEnemy.RAGE_AT and not _collector.enraged:
		return &"Rage"
	var distance := _collector.sensor.get_distance_to_target()
	if _collector.guard.wants_room(distance):
		_collector.guard.raise_for(CollectorSweepState.WARNING)
		return &"Sweep"
	if not _collector.is_attack_ready():
		return &""
	if _drains_done < DRAIN_AT.size() and share <= DRAIN_AT[_drains_done]:
		_drains_done += 1
		return &"Drain"
	var open := options(distance)
	return open.pick_random() if not open.is_empty() else &""
