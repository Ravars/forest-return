class_name PracticeRobot
extends Node3D
## A Compactor without a fight left in it: it takes every blow like a real one, never bites and never breaks. Above it
## stands what the last attacks added up to, so weapons can be compared. Nothing here counts as a feat.

const ROBOT := preload("res://scenes/enemies/compactor/compactor.tscn")
const HEALTH := 9999.0
## So long after the last hit the sum starts again, and the robot hops back to its place.
const CALM := 2.0
const TURN_SPEED := 5.0
const SIGN_NEAR := 5.0
const SIGN_FAR := 8.0
## Bigger than the ones on Floor 1, to be seen and hit easily.
const SIZE := 1.5
const COLOR := Color("#FFD27A")

var robot: EnemyBase = null
var total: float = 0.0
var hits: int = 0

var _label: Label3D = null
var _since_hit: float = CALM
var _hop: Tween = null


func _ready() -> void:
	_label = WorldSign3D.make_label("", COLOR)
	_label.font_size = 44
	_label.position.y = 2.7
	add_child(_label)
	_build.call_deferred()


func _build() -> void:
	total = 0.0
	hits = 0
	robot = ROBOT.instantiate() as EnemyBase
	robot.stats = robot.stats.duplicate() as EnemyStats
	robot.stats.move_speed = 0.0
	robot.stats.detection_range = 0.0 # It never notices anybody.
	robot.stats.leash_range = 0.0
	robot.stats.pack_aggro_radius = 0.0
	robot.stats.knockback_resistance = 0.6
	robot.show_overhead_health_bar = false
	robot.position = Vector3.UP * 0.05
	add_child(robot)
	robot.model_root.scale = Vector3.ONE * SIZE
	for part: CollisionShape3D in [robot.body_collision, robot.hurtbox.find_children("*", "CollisionShape3D", true, false)[0]]:
		part.shape = _grown(part.shape)
		part.position *= SIZE
	robot.health.initialize(HEALTH)
	robot.health.damaged.connect(_on_damaged)
	robot.died.connect(_on_died)
	_show_sum()


static func _grown(shape: Shape3D) -> Shape3D:
	var big := shape.duplicate() as Shape3D
	if big is BoxShape3D:
		(big as BoxShape3D).size *= SIZE
	elif big is CapsuleShape3D:
		(big as CapsuleShape3D).height *= SIZE
		(big as CapsuleShape3D).radius *= SIZE
	elif big is SphereShape3D:
		(big as SphereShape3D).radius *= SIZE
	return big


func _physics_process(delta: float) -> void:
	if not is_instance_valid(robot) or robot.health.is_dead:
		return
	var player := _nearest_player()
	var away := player.global_position.distance_to(global_position) if player != null else INF
	_label.modulate.a = 1.0 - smoothstep(SIGN_NEAR, SIGN_FAR, away)
	_label.outline_modulate.a = _label.modulate.a
	_label.visible = _label.modulate.a > 0.02
	_since_hit += delta
	if _since_hit < CALM:
		return
	if hits > 0:
		total = 0.0
		hits = 0
		robot.health.initialize(HEALTH)
		_show_sum()
	if _hop != null and _hop.is_running():
		return
	var home := global_position - robot.global_position
	home.y = 0.0
	if home.length() > 0.25:
		if player == null or away > 1.4: # Not onto somebody's head.
			_hop_home()
	elif player != null and away < SIGN_FAR:
		var to := player.global_position - robot.global_position
		robot.rotation.y = rotate_toward(robot.rotation.y, atan2(-to.x, -to.z) - global_rotation.y, TURN_SPEED * delta)


func _hop_home() -> void:
	var from := robot.position
	var to := Vector3(0.0, 0.05, 0.0)
	_hop = create_tween()
	_hop.tween_method(func(share: float) -> void:
		if is_instance_valid(robot):
			robot.position = from.lerp(to, share) + Vector3.UP * sin(share * PI) * 0.7
			robot.velocity = Vector3.ZERO, 0.0, 1.0, 0.45)
	_hop.tween_callback(func() -> void: CentipedeFx.dust_ring(self, global_position + Vector3.UP * 0.1, 0.8, Color(0.35, 0.28, 0.22, 0.7), 7, 1.8, 0.5))


func _on_damaged(amount: float, _hit: HitData) -> void:
	if _hop != null:
		_hop.kill()
	total += amount
	hits += 1
	_since_hit = 0.0
	_show_sum()


func _show_sum() -> void:
	_label.text = "PRACTICE ROBOT" if hits == 0 else "%d DAMAGE\n%d %s" % [roundi(total), hits, "HIT" if hits == 1 else "HITS"]


## Only the console can do that.
func _on_died(_enemy: EnemyBase) -> void:
	var old := robot
	await create_tween().tween_interval(2.0).finished
	if is_instance_valid(old):
		old.queue_free()
	_build()


func _nearest_player() -> PlayerBase:
	var nearest: PlayerBase = null
	for player in CoopPlayerSpawner.get_all_players(self):
		if nearest == null or player.global_position.distance_to(global_position) < nearest.global_position.distance_to(global_position):
			nearest = player
	return nearest
