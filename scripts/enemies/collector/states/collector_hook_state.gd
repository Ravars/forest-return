class_name CollectorHookState
extends CollectorState
## Throws its claw on a chain. Caught, the player is reeled in and the saw follows; missed, the claw sits in the floor or
## in a wall and the Collector has to tear it out.

enum Step { AIM, FLY, REEL, STUCK }

const WARNING := 0.75
## It stops following the player this long before the throw.
const LOCK := 0.3
const REACH := 10.0
const SPEED := 21.0
const DAMAGE := 8.0
const PULL_SPEED := 17.0
const PULL_TIME := 0.8
const STOP := 2.3
const STUCK_TIME := 1.5
const LAUNCH := "res://assets/audio/enemies_f1/magnet_wench/magnetwench_hook_launch.wav"
const STICKS := "res://assets/audio/enemies_f1/magnet_wench/magnetwench_hook_stuck.wav"

var _step := Step.AIM
var _way: Vector3 = Vector3.FORWARD
var _is_locked: bool = false
var _hook: CollectorHook = null
var _caught: PlayerBase = null


func _begin(_context: Dictionary) -> void:
	_step = Step.AIM
	_is_locked = false
	_caught = null
	collector.begin_attack(name)
	play(&"Hook_Aim")


func exit() -> void:
	collector.set_open(false)
	_take_back()


func _take_back() -> void:
	if is_instance_valid(_hook):
		_hook.retract()
	_hook = null
	collector.rig.part(&"Hook").visible = collector.stage < 2


func _tick(delta: float) -> void:
	match _step:
		Step.AIM:
			if elapsed < WARNING - LOCK:
				face_target(delta, 2.0)
			elif not _is_locked:
				_is_locked = true
				_way = collector.aim()
				collector.movement.face_direction(_way, 1.0, 100.0)
				warn_lane(ground(), _way, REACH, 1.1, LOCK + 0.1)
			if elapsed >= WARNING:
				_throw()
		Step.FLY:
			if elapsed > WARNING + 0.25:
				collector.anim_controller.play(&"Hook_Hold", 0.05)
		Step.REEL:
			_reel()
		Step.STUCK:
			if elapsed >= STUCK_TIME:
				collector.end_attack(0.6)


func _throw() -> void:
	_step = Step.FLY
	play(&"Hook_Throw", 0.04)
	collector.cue(LAUNCH)
	collector.rig.part(&"Hook").visible = false
	_hook = CollectorHook.throw_at(collector, _way, SPEED, REACH, DAMAGE)
	_hook.hook_latched.connect(_on_latched)
	_hook.hook_missed.connect(_on_missed)


func _on_latched(body: Node3D) -> void:
	_caught = body as PlayerBase
	_step = Step.REEL
	elapsed = 0.0
	play(&"Hook_Reel", 0.05, 0.7)


func _on_missed(_at: Vector3) -> void:
	_step = Step.STUCK
	elapsed = 0.0
	play(&"Hook_Hold", 0.1, 1.6)
	collector.set_open(true)
	collector.callout("STUCK")
	collector.cue(STICKS)


func _reel() -> void:
	var is_held := is_instance_valid(_caught) and not _caught.health.is_dead
	var way := collector.global_position - _caught.global_position if is_held else Vector3.ZERO
	way.y = 0.0
	if not is_held or way.length() <= STOP or elapsed >= PULL_TIME:
		_take_back()
		if is_held and way.length() <= STOP + 1.5:
			state_machine.transition_to(&"Combo")
		else:
			collector.end_attack()
		return
	_caught.velocity.x = way.normalized().x * PULL_SPEED
	_caught.velocity.z = way.normalized().z * PULL_SPEED
	_caught.move_and_slide()
	_hook.update_anchored_to(_caught.global_position + Vector3.UP)
