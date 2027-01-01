class_name CollectorBombsState
extends CollectorState
## Bows, and its hat turns out to be a mortar: one bomb at the player, the others where they are likely to run.
## Raging, it fires a second round.

const SHOTS: Array[float] = [0.42, 0.54, 0.66]
const END := 1.05
const WARNING := 0.95
const SPREAD := 3.2
const RADIUS := 1.6
const DAMAGE := 12.0
const LAUNCH := "res://assets/audio/bosses/harvester/harvester_missile_launch.wav"

var _shot: int = 0
var _rounds: int = 1
var _turn: float = 0.0


func _begin(_context: Dictionary) -> void:
	_rounds = 2 if collector.enraged else 1
	collector.begin_attack(name)
	_start_round()


func _start_round() -> void:
	_rounds -= 1
	_shot = 0
	_turn = randf() * TAU
	elapsed = 0.0
	play(&"Hat_Bombs", 0.1)


func _tick(delta: float) -> void:
	face_target(delta)
	while _shot < SHOTS.size() and elapsed >= SHOTS[_shot]:
		_fire(_shot)
		_shot += 1
	if elapsed >= END:
		if _rounds > 0:
			_start_round()
		else:
			collector.end_attack()


func _fire(shot: int) -> void:
	if not collector.sensor.has_valid_target():
		return
	collector.cue(LAUNCH, -2.0)
	var from := collector.rig.bone_position(&"Hat") + Vector3.UP * 0.5
	SharedFx.burst(host(), from, SharedFx.PUFF, Color(0.12, 0.11, 0.11, 0.7), 6, 2.5, 0.6, 0.6, -1.0)
	var middle := collector.sensor.target.global_position
	if shot == 0:
		_throw(from, middle)
		return
	# Two for each later shot, on opposite sides of the player.
	for side: float in [0.0, PI]:
		_throw(from, middle + Vector3.FORWARD.rotated(Vector3.UP, _turn + side + shot * PI * 0.5) * SPREAD)


func _throw(from: Vector3, at: Vector3) -> void:
	var thrower_id := collector.get_instance_id() # It can be gone when the bomb lands.
	var room := host() as Node3D
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN * 1.5, 1)
	var floor_hit := room.get_world_3d().direct_space_state.intersect_ray(ray)
	if floor_hit.is_empty():
		return
	at = floor_hit["position"]
	var ring := SharedFx.telegraph(room, at + Vector3.UP * 0.05, RADIUS, WARNING, CollectorEnemy.COLOR_DANGER)
	var bomb := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.24
	ball.height = 0.48
	ball.radial_segments = 12
	ball.rings = 6
	bomb.mesh = ball
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#3A0E14")
	paint.emission_enabled = true
	paint.emission = CollectorEnemy.COLOR_DANGER
	bomb.material_override = paint
	ring.add_child(bomb)
	var fly := ring.create_tween()
	fly.tween_method(func(t: float) -> void: bomb.global_position = from.lerp(at, t) + Vector3.UP * sin(t * PI) * 2.8, 0.0, 1.0, WARNING)
	fly.tween_callback(func() -> void:
		ring.queue_free()
		var thrower := instance_from_id(thrower_id) as CollectorEnemy
		if thrower == null or thrower.health.is_dead:
			return
		SharedFx.shockwave(room, at + Vector3.UP * 0.07, RADIUS, Color("#FF8A4C"), 0.28)
		SharedFx.burst(room, at + Vector3.UP * 0.4, SharedFx.SPARK, Color("#FFD9A0"), 10, 8.0, 0.35, 0.28, 9.0)
		thrower.strike_circle(at, RADIUS, DAMAGE, HitData.HitStrength.LIGHT, 4.0))
