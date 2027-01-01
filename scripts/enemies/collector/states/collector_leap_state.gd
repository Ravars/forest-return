class_name CollectorLeapState
extends CollectorState
## Jumps out of sight. Its shadow follows the player, stops, and then it comes down saw first. Raging, it does it twice.

enum Step { JUMP, HUNT, FALL, LAND }

const JUMP_AT := 0.5
const JUMP_TIME := 0.25
const HEIGHT := 15.0
const FOLLOW := 0.75
const LOCK := 0.5
const FALL_TIME := 0.16
const LAND_TIME := 0.95
const RADIUS := 3.0
const DAMAGE := 22.0

var _step := Step.JUMP
var _jumps: int = 1
var _shadow: MeshInstance3D = null


func _begin(_context: Dictionary) -> void:
	_jumps = 2 if collector.enraged else 1
	collector.begin_attack(name)
	_jump()


func exit() -> void:
	_drop_shadow()
	collector.model_root.position.y = 0.0
	collector.hurtbox.invulnerable = false
	collector.set_player_body_passthrough(false)


func _drop_shadow() -> void:
	if is_instance_valid(_shadow):
		_shadow.queue_free()
	_shadow = null


func _jump() -> void:
	_jumps -= 1
	_step = Step.JUMP
	elapsed = 0.0
	play(&"Leap")


func _tick(_delta: float) -> void:
	match _step:
		Step.JUMP:
			if elapsed < JUMP_AT:
				return
			if not collector.hurtbox.invulnerable:
				collector.hurtbox.invulnerable = true
				collector.set_player_body_passthrough(true)
				SharedFx.dust_ring(host(), ground(), 0.8, Color(0.66, 0.6, 0.52, 0.8), 14, 3.5)
				collector.cue(CollectorEnemy.SAW_SWING)
			var t := clampf((elapsed - JUMP_AT) / JUMP_TIME, 0.0, 1.0)
			collector.model_root.position.y = HEIGHT * t * t
			if t >= 1.0:
				_step = Step.HUNT
				elapsed = 0.0
				play(&"Fall", 0.0)
				_shadow = SharedFx.telegraph(host(), ground(), RADIUS, FOLLOW + LOCK + FALL_TIME, CollectorEnemy.COLOR_DANGER)
		Step.HUNT:
			if elapsed < FOLLOW and collector.sensor.has_valid_target():
				_follow()
			if elapsed >= FOLLOW + LOCK:
				_step = Step.FALL
				elapsed = 0.0
		Step.FALL:
			collector.model_root.position.y = HEIGHT * (1.0 - clampf(elapsed / FALL_TIME, 0.0, 1.0))
			if elapsed >= FALL_TIME:
				_land()
		Step.LAND:
			if elapsed >= LAND_TIME:
				if _jumps > 0:
					_jump()
				else:
					collector.end_attack(0.7)


## Only over a floor: a player at the edge of a hole does not make it fall in.
func _follow() -> void:
	var at := collector.sensor.target.global_position
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN * 2.0, 1)
	var found := collector.get_world_3d().direct_space_state.intersect_ray(ray)
	if found.is_empty():
		return
	collector.global_position = found["position"] + Vector3.UP * 0.02
	_shadow.global_position = ground()


func _land() -> void:
	_step = Step.LAND
	elapsed = 0.0
	_drop_shadow()
	collector.model_root.position.y = 0.0
	collector.hurtbox.invulnerable = false
	collector.set_player_body_passthrough(false)
	play(&"Drop_Land", 0.0, 0.9)
	collector.strike_circle(collector.global_position, RADIUS, DAMAGE, HitData.HitStrength.HEAVY, 10.0)
	collector.shake(0.55)
	collector.cue(CollectorEnemy.SLAM, 2.0)
	SharedFx.shockwave(host(), ground(), RADIUS, CollectorEnemy.COLOR_SPARK, 0.35)
	SharedFx.burst(host(), ground(), SharedFx.SHARD, Color("#8B8174"), 18, 9.0, 0.6, 0.34, 15.0)
