class_name BossSteam
extends Node
## The valve Open Boiler: while its boss fights, steam blasts up through the floor. Three patterns take turns, always
## shown before they strike. GameUIController hangs one on every boss when the valve is open.

signal blast_shown(at: Vector3)

const FIRST_WAIT := 6.0
const PAUSE := 7.5
const WARNING := 1.0
const RADIUS := 1.7
const DAMAGE := 12.0
const CHASE_STEP := 0.5
const RING_DISTANCE := 3.6
const RING_COUNT := 6
const LINE_STEP := 2.6
const COLOR_WARNING := Color("#FF2A5F")
const SFX := preload("res://assets/audio/enemies_f2/valve_monk/valvemonk_vent_blast.wav")

var _boss: EnemyBase = null
var _wait: float = FIRST_WAIT
var _pattern: int = 0


static func attach(boss: EnemyBase) -> BossSteam:
	var steam := BossSteam.new()
	steam.name = "BossSteam"
	steam._boss = boss
	# Every boss opens with another pattern.
	steam._pattern = absi(hash(boss.scene_file_path)) % 3
	boss.add_child(steam)
	return steam


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _boss.health.is_dead:
		return
	_wait = PAUSE
	var players := CoopPlayerSpawner.get_all_players(self).filter(func(p: PlayerBase) -> bool: return not p.health.is_dead)
	if players.is_empty():
		return
	var target: PlayerBase = players.pick_random()
	match _pattern % 3:
		0:
			_chase(target)
		1:
			_ring(target)
		2:
			_line(target)
	_pattern += 1


## Three blasts, each where the player is at that moment: keep moving.
func _chase(target: PlayerBase) -> void:
	for i in 3:
		if not is_instance_valid(target) or _boss.health.is_dead:
			return
		_blast(target.global_position)
		await get_tree().create_timer(CHASE_STEP, false).timeout
		if not is_inside_tree():
			return


## A circle around the player, then its middle: get out, or wait and leave once it has blown.
func _ring(target: PlayerBase) -> void:
	var middle := target.global_position
	for i in RING_COUNT:
		_blast(middle + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / RING_COUNT) * RING_DISTANCE)
	await get_tree().create_timer(WARNING + 0.25, false).timeout
	if is_inside_tree() and not _boss.health.is_dead:
		_blast(middle)


## A row from the boss through the player: step aside.
func _line(target: PlayerBase) -> void:
	var way := target.global_position - _boss.global_position
	way.y = 0.0
	way = way.normalized() if way.length() > 0.1 else Vector3.BACK
	for i in range(-1, 3):
		_blast(target.global_position + way * LINE_STEP * i)


func _blast(at: Vector3) -> void:
	var host := _boss.get_parent() as Node3D
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.8, at + Vector3.DOWN * 1.5, 1)
	var ground := host.get_world_3d().direct_space_state.intersect_ray(query)
	if ground.is_empty():
		return
	at = ground["position"]
	blast_shown.emit(at)
	var ring := SharedFx.telegraph(host, at + Vector3.UP * 0.05, RADIUS, WARNING, COLOR_WARNING)
	var fuse := ring.create_tween()
	fuse.tween_interval(WARNING)
	fuse.tween_callback(func() -> void:
		ring.queue_free()
		if is_instance_valid(_boss) and not _boss.health.is_dead:
			_erupt(host, at, _boss))


static func _erupt(host: Node3D, at: Vector3, boss: EnemyBase) -> void:
	SharedFx.column(host, at, RADIUS * 0.75, RADIUS * 0.55, 3.2, Color(1.0, 0.93, 0.86, 0.75), 0.4, 0.45)
	SharedFx.burst(host, at + Vector3.UP * 0.4, SharedFx.PUFF, Color(0.95, 0.93, 0.9, 0.85), 10, 5.0, 0.8, 1.0, -3.0, Vector3.UP, 28.0)
	var sound := AudioStreamPlayer3D.new()
	sound.stream = SFX
	sound.volume_db = -9.0
	sound.bus = &"SFX"
	host.add_child(sound)
	sound.global_position = at
	sound.finished.connect(sound.queue_free)
	sound.play()
	for player in CoopPlayerSpawner.get_all_players(host):
		var away := player.global_position - at
		if player.health.is_dead or absf(away.y) > 2.0 or Vector2(away.x, away.z).length() > RADIUS:
			continue
		away.y = 0.0
		player.hurtbox.receive_hit(HitData.create(DAMAGE, HitData.HitStrength.LIGHT, 4.0, away.normalized(), boss))
