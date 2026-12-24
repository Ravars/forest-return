class_name JunkHermitAIController
extends Node
## Decides when The Junk-Hermit sits, creeps, slams, and which prop it runs for.

const SHELL_OF := {BreakableProp.Kind.CRATE: JunkHermitEnemy.Shell.CRATE, BreakableProp.Kind.BARREL: JunkHermitEnemy.Shell.BARREL}

var hermit: JunkHermitEnemy
## The prop it is running for.
var wanted: BreakableProp = null

## Physics frame on which any hermit last began a slam.
static var _last_slam_frame: int = -100000


func setup(p_hermit: JunkHermitEnemy) -> void:
	hermit = p_hermit


func is_engaged() -> bool:
	return hermit.sensor.is_aggroed and hermit.sensor.has_valid_target()


func should_slam() -> bool:
	if hermit.shell == JunkHermitEnemy.Shell.NONE or not is_engaged() or not hermit.is_attack_ready():
		return false
	if hermit.sensor.get_distance_to_target() > hermit.hermit_data.trigger_range:
		return false
	var gap := float(Engine.get_physics_frames() - _last_slam_frame) / float(Engine.physics_ticks_per_second)
	return gap >= hermit.hermit_data.slam_stagger


func note_slam_started() -> void:
	_last_slam_frame = Engine.get_physics_frames()


## A dent wakes one that is only pretending.
func notice_shell_hit() -> void:
	if hermit.state_machine.get_current_state_name() == &"Hidden":
		if not hermit.sensor.has_valid_target():
			return
		hermit.sensor.set_target(hermit.sensor.target, true)
		hermit.state_machine.transition_to(&"Peek")


## Nearest standing crate or barrel nobody else is after. Prefers one away from the player.
func find_prop() -> BreakableProp:
	var best: BreakableProp = null
	var best_score := INF
	for node in get_tree().get_nodes_in_group(&"breakable"):
		var prop := node as BreakableProp
		if prop == null or prop.is_broken or prop.is_queued_for_deletion() or not SHELL_OF.has(prop.kind) or _is_taken(prop):
			continue
		var distance := prop.global_position.distance_to(hermit.global_position)
		if distance > hermit.hermit_data.prop_seek_range:
			continue
		var score := distance
		if hermit.sensor.has_valid_target():
			score -= minf(prop.global_position.distance_to(hermit.sensor.target.global_position), 6.0) * 0.5
		if score < best_score:
			best_score = score
			best = prop
	return best


func _is_taken(prop: BreakableProp) -> bool:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as JunkHermitEnemy
		if other != null and other != hermit and not other.health.is_dead and other.ai.wanted == prop:
			return true
	return false


func can_still_take(prop: BreakableProp) -> bool:
	return is_instance_valid(prop) and not prop.is_broken and not prop.is_queued_for_deletion()


## Takes the prop out of the room and puts it on.
func take_wanted() -> void:
	var kind: JunkHermitEnemy.Shell = SHELL_OF[wanted.kind]
	wanted.is_broken = true
	wanted.queue_free()
	wanted = null
	hermit.wear(kind)
