class_name CrateDropperAIController
extends Node
## Decides where The Crate-Dropper flies, when it drops, and what a hit does to it.

var dropper: CrateDropperEnemy
var _side: float = 1.0

## Physics frame on which any drone last began a drop; keeps them from burying the player together.
static var _last_drop_frame: int = -100000


func setup(p_dropper: CrateDropperEnemy) -> void:
	dropper = p_dropper
	_side = 1.0 if dropper.get_instance_id() % 2 == 0 else -1.0


func should_pursue() -> bool:
	return dropper.sensor.is_aggroed and dropper.sensor.has_valid_target()


func should_start_drop() -> bool:
	if not dropper.is_loaded or not should_pursue() or not dropper.is_attack_ready():
		return false
	if dropper.sensor.get_distance_to_target() > dropper.drop_data.trigger_range:
		return false
	var gap := float(Engine.get_physics_frames() - _last_drop_frame) / float(Engine.physics_ticks_per_second)
	return gap >= dropper.drop_data.drop_stagger


func note_drop_started() -> void:
	_last_drop_frame = Engine.get_physics_frames()


## Lazy circle around the player at `keep_distance`.
func compute_hover_direction() -> Vector3:
	if not should_pursue():
		return Vector3.ZERO
	var to_target := dropper.sensor.get_direction_to_target()
	var off := dropper.sensor.get_distance_to_target() - dropper.drop_data.keep_distance
	var move := Vector3(-to_target.z, 0.0, to_target.x) * _side * 0.7 + to_target * clampf(off * 0.6, -1.0, 1.0)
	move += dropper.movement.compute_pack_separation()
	move.y = 0.0
	return move.normalized() if move.length_squared() > 0.0001 else Vector3.ZERO


## Turns the circle around when a wall is in the way.
func notice_wall() -> void:
	if dropper.is_on_wall():
		_side = -_side


func route_hit_reaction(hit_data: HitData) -> void:
	if dropper.health.is_dead:
		return
	if dropper.add_jolt(hit_data):
		dropper.state_machine.transition_to(&"Hit_React", {"jolted": true}, true)
		return
	var state := dropper.state_machine.get_current_state_name()
	if state in [&"Idle", &"Hover_Move"] or (state == &"Reload" and hit_data.is_heavy()):
		dropper.state_machine.transition_to(&"Hit_React", {}, true)
