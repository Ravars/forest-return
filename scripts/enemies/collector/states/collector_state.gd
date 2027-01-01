class_name CollectorState
extends EnemyState
## Shared by every state of the Collector: a clock, and hits do not interrupt it (stagger does, see CollectorEnemy).

var collector: CollectorEnemy
var elapsed: float = 0.0


func enter(context: Dictionary = {}) -> void:
	collector = enemy as CollectorEnemy
	elapsed = 0.0
	_begin(context)


func physics_update(delta: float) -> void:
	elapsed += delta
	_tick(delta)


func _begin(_context: Dictionary) -> void:
	pass


func _tick(_delta: float) -> void:
	pass


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func play(clip: StringName, blend: float = 0.1, speed: float = 1.0) -> void:
	collector.anim_controller.play(clip, blend, speed, true)


func host() -> Node:
	return collector.get_parent()


## Just above the floor, for marks on it.
func ground(ahead: Vector3 = Vector3.ZERO) -> Vector3:
	return collector.global_position + ahead + Vector3.UP * 0.07


func face_target(delta: float, quickness: float = 1.0) -> void:
	if collector.sensor.has_valid_target():
		collector.movement.face_position(collector.sensor.target.global_position, delta, quickness)


## A danger disc that disappears when the hit lands.
func warn_circle(at: Vector3, radius: float, seconds: float) -> void:
	SharedFx.free_after(SharedFx.telegraph(host(), at, radius, seconds, CollectorEnemy.COLOR_DANGER), seconds + 0.03)


func warn_lane(from: Vector3, direction: Vector3, length: float, width: float, seconds: float) -> void:
	SharedFx.lane(host(), PackedVector3Array([from, from + direction * length]), width, seconds, CollectorEnemy.COLOR_DANGER)
