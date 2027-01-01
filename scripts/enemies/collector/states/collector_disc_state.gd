class_name CollectorDiscState
extends CollectorState
## Throws the blade off its arm. Until the blade is back it has nothing to fight with. Raging, the blade goes for the
## player a second time before it returns.

enum Step { AIM, WAIT, CATCH }

const WARNING := 0.62
const LOCK := 0.35
const CATCH_TIME := 0.4
const TOO_LONG := 5.0

var _step := Step.AIM
var _way: Vector3 = Vector3.FORWARD
var _is_locked: bool = false
var _disc: CollectorDisc = null


func _begin(_context: Dictionary) -> void:
	_step = Step.AIM
	_is_locked = false
	collector.begin_attack(name)
	play(&"Disc_Throw")


func exit() -> void:
	if is_instance_valid(_disc):
		_disc.vanish()
	_disc = null
	collector.rig.part(&"Saw").visible = true


func _tick(delta: float) -> void:
	match _step:
		Step.AIM:
			if elapsed < WARNING - LOCK:
				face_target(delta, 2.0)
			elif not _is_locked:
				_is_locked = true
				_way = collector.aim()
				collector.movement.face_direction(_way, 1.0, 100.0)
				warn_lane(ground(), _way, CollectorDisc.REACH + 1.0, CollectorDisc.RADIUS * 2.0, LOCK + 0.1)
			if elapsed >= WARNING:
				_throw()
		Step.WAIT:
			face_target(delta)
			if elapsed > 0.33:
				collector.anim_controller.play(&"Disc_Wait", 0.1)
			if elapsed > TOO_LONG:
				_on_caught()
		Step.CATCH:
			if elapsed >= CATCH_TIME:
				collector.end_attack()


func _throw() -> void:
	_step = Step.WAIT
	elapsed = 0.0
	collector.rig.part(&"Saw").visible = false
	collector.cue(CollectorEnemy.SAW_SWING)
	_disc = CollectorDisc.throw_from(collector, _way, 3 if collector.enraged else 2)
	_disc.caught.connect(_on_caught)


func _on_caught() -> void:
	_step = Step.CATCH
	elapsed = 0.0
	collector.rig.part(&"Saw").visible = true
	play(&"Disc_Catch", 0.05)
	SharedFx.burst(host(), collector.rig.bone_position(&"Saw"), SharedFx.SPARK, CollectorEnemy.COLOR_SPARK, 10, 7.0, 0.35, 0.28, 9.0)
