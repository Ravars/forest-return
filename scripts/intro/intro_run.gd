class_name IntroRun
extends Node3D
## Run 1, the lesson: wake up small and unarmed, walk into an ambush that cannot be won, and learn where the
## fallen go. A cleanup robot takes the body to the chute; IntroArrival continues at the Mother Tree.

signal phase_changed(phase: Phase)

enum Phase { WAKE, CORRIDOR, AMBUSH, FALLEN, ROBOT, PIPE, LEAVING }

const COMPACTOR := preload("res://scenes/enemies/compactor/compactor.tscn")
const GOLEM := preload("res://scenes/enemies/bark_golem/bark_golem.tscn")
const SPITTER := preload("res://scenes/enemies/mulch_spitter/mulch_spitter.tscn")
## The first two can be won. From the third on they keep coming.
const WAVES := [[COMPACTOR, COMPACTOR], [COMPACTOR, COMPACTOR, COMPACTOR], [GOLEM, COMPACTOR, COMPACTOR], [SPITTER, COMPACTOR, COMPACTOR]]
const LAST_WINNABLE := 1
const MOST_ENEMIES := 7
## Seconds until the next wave comes anyway, and from the first endless wave on.
const PATIENCE := 16.0
const PATIENCE_ENDLESS := 8.0
## In the endless part every blow hurts more as time goes on, up to this, so nobody has to die on purpose.
const WORST_DAMAGE := 5.0
const TIME_TO_WORST := 40.0
const ROOM_WEST := -10.0
const DROP_CAMERA := Vector3(0.0, 12.0, 11.0)
## The ambush room's wall stands between the usual camera and the passage; from up here it does not.
const PASSAGE_CAMERA := Vector3(0.0, 13.5, 4.6)
const SPROUT_MODEL := preload("res://assets/player/sprout/P0_TheSprout.glb")

@onready var player: PlayerSprout = $PlayerSprout
@onready var ui: GameUIController = $GameUI
@onready var curtain: IntroCurtain = $IntroCurtain
@onready var robot: CleanupRobot = $CleanupRobot
@onready var pipe: IntroPipe = $IntroPipe
@onready var _camera: IsometricFollowCamera = $IsometricCamera
@onready var _film: Camera3D = $FilmCamera
@onready var _audio: RoomAudioDirector = $RoomAudioDirector
@onready var _entry_gate: IntroGate = $EntryGate
@onready var _robot_gate: IntroGate = $RobotGate
@onready var _chute: Marker3D = $ChuteMark
@onready var _sun: DirectionalLight3D = $Sun

var phase: Phase = Phase.WAKE
var wave: int = 0
var _players: Array[PlayerSprout] = []
var _alive: Array[EnemyBase] = []
var _spawner := EnemyCeilingDropSpawner.new()
var _wave_time: float = 0.0
var _endless_time: float = 0.0
var _lamps: Array[Dictionary] = []
var _time: float = 0.0
var _power: float = 1.0
var _body: Node3D = null
var _body_anim: AnimationPlayer = null
var _look_from := Vector3.ZERO
var _look_at := Vector3.ZERO
var _travel := HubTravel.new()
var _usual_camera := Vector3.ZERO
var _closeness: float = 0.52
var _walked: float = 0.0
var _punched: bool = false


func _ready() -> void:
	RunPowers.start_new_run()
	IntroState.arriving = IntroState.Arrival.NONE
	PlayerForms.story_locks = true
	add_child(_travel)
	robot.visible = false
	robot.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_spawner)
	_spawner.enemy_landed.connect(_on_enemy_landed)
	for lamp: OmniLight3D in $Lamps.get_children():
		_lamps.append({"light": lamp, "energy": lamp.light_energy, "nervous": String(lamp.name).begins_with("Bad"), "seed": randf() * 100.0})
	for p in CoopPlayerSpawner.ensure_coop_players(self, player):
		if p is PlayerSprout:
			var sp := p as PlayerSprout
			_players.append(sp)
			if not sp.fell.is_connected(_on_fell):
				sp.fell.connect(_on_fell)
	if _players.size() >= 2:
		_players[1].global_position = player.global_position + Vector3(-0.9, 0.0, 0.8)
	curtain.skip_pressed.connect(_leave)
	ui.return_to_tree_requested.connect(func(_path: String) -> void: IntroState.finish())
	ui.hud.visible = false
	_wake()


func _process(delta: float) -> void:
	_time += delta
	for entry in _lamps:
		var glow := 1.0
		if entry["nervous"]:
			var t: float = _time * 1.7 + entry["seed"]
			glow = 1.0 if fmod(t, 5.3) < 3.4 else (0.15 if sin(t * 43.0) * sin(t * 17.0) > 0.1 else 0.9)
		(entry["light"] as OmniLight3D).light_energy = entry["energy"] * glow * _power
	if _film.current:
		_film.look_at_from_position(_look_from, _look_at)


func _physics_process(delta: float) -> void:
	match phase:
		Phase.CORRIDOR:
			_teach(delta)
			var lead_x := _lead_player_x()
			var rise := smoothstep(ROOM_WEST - 7.5, ROOM_WEST - 2.5, lead_x)
			_camera.offset = _usual_camera.lerp(PASSAGE_CAMERA, rise) * _closeness
			if lead_x > ROOM_WEST + 2.6:
				_begin_ambush()
		Phase.AMBUSH:
			_run_ambush(delta)


# --- Waking up -----------------------------------------------------------------------------------------------

func _wake() -> void:
	_usual_camera = _camera.offset
	_camera.offset = _usual_camera * _closeness
	_camera.global_position = player.global_position + _camera.offset
	await _wait(0.6)
	curtain.fade(0.0, 1.8)
	await _wait(player.stats.rebirth_duration - 0.4)
	if phase != Phase.WAKE:
		return
	var tw := create_tween()
	tw.tween_property(self, ^"_closeness", 1.0, 2.2).set_trans(Tween.TRANS_SINE)
	ui.hud.visible = true
	ui.hud.set_room_code("UPPER FLOOR")
	ui.pause_menu.show_leave(true)
	_set_phase(Phase.CORRIDOR)


## One line at a time, and only until it was done once.
func _teach(delta: float) -> void:
	for p in _players:
		if is_instance_valid(p):
			_walked += Vector2(p.velocity.x, p.velocity.z).length() * delta
	var crates := get_tree().get_nodes_in_group(&"intro_barricade").filter(func(node: Node) -> bool: return not (node as BreakableProp).is_broken)
	_punched = _punched or crates.size() < 3
	if _walked < 2.5:
		ui.hud.set_context_prompt(_key("W A S D", "STICK", "STICK"), "MOVE", true)
	elif not _punched and _lead_player_x() > -27.0:
		ui.hud.set_context_prompt(_key("LEFT CLICK / J", "ATTACK", "X"), "PUNCH YOUR WAY THROUGH", true)
	else:
		ui.hud.set_context_prompt("", "", false)


func _key(keyboard: String, touch: String, pad: String) -> String:
	if ui.mobile_controls.uses_touch():
		return touch
	return pad if PlayerInputController.shows_joypad_hints(self, player.player_index) else keyboard


# --- The ambush ----------------------------------------------------------------------------------------------

func _begin_ambush() -> void:
	_set_phase(Phase.AMBUSH)
	for p in _players:
		if is_instance_valid(p) and p.global_position.x < ROOM_WEST + 1.4:
			p.global_position = Vector3(ROOM_WEST + 2.0, p.global_position.y, clampf(p.global_position.z, -2.0, 2.0))
	_entry_gate.set_open(false)
	_camera.add_trauma(0.35)
	create_tween().tween_property(_camera, ^"offset", DROP_CAMERA, 1.4).set_trans(Tween.TRANS_SINE)
	_audio.play_music(preload("res://assets/audio/music/music_floor1_combat.wav"))
	ui.hud.set_context_prompt(_key("SPACE", "DASH", "A"), "TUMBLE OUT OF THE WAY", true)
	_next_wave()


func _run_ambush(delta: float) -> void:
	_alive = _alive.filter(func(enemy: EnemyBase) -> bool: return is_instance_valid(enemy) and not enemy.health.is_dead)
	_wave_time += delta
	var endless := wave > LAST_WINNABLE + 1
	if _wave_time > 6.0:
		ui.hud.set_context_prompt("", "", false)
	if endless:
		_endless_time += delta
		var worse := lerpf(1.0, WORST_DAMAGE, clampf(_endless_time / TIME_TO_WORST, 0.0, 1.0))
		for p in _players:
			if is_instance_valid(p) and not p.health.is_dead:
				p.health.set_damage_modifier(self, &"intro", worse)
	var left := _alive.size() + _spawner.get_active_drop_count()
	if _wave_time < 1.0 or left > MOST_ENEMIES - 3:
		return
	if left == 0 or _wave_time > (PATIENCE_ENDLESS if endless else PATIENCE):
		_next_wave()


func _next_wave() -> void:
	var kinds: Array = WAVES[wave if wave < WAVES.size() else LAST_WINNABLE + 1 + (wave % 2)]
	wave += 1
	_wave_time = 0.0
	var spots := $EnemySpots.get_children()
	var anchor := _living_anchor()
	# Never on top of the players, who may have nowhere left to go.
	spots.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return absf(a.global_position.distance_to(anchor) - 5.0) < absf(b.global_position.distance_to(anchor) - 5.0))
	for i in kinds.size():
		var entry := EnemyWaveEntry.new()
		entry.enemy_scene = kinds[i]
		entry.telegraph_duration = 0.7
		_spawner.spawn_with_ceiling_drop(self, kinds[i], (spots[i] as Node3D).global_position, entry, 0.35 * i)


func _on_enemy_landed(enemy: EnemyBase) -> void:
	_alive.append(enemy)
	var target := _nearest_living_player(enemy.global_position)
	if target != null:
		enemy.sensor.set_target(target, true)


# --- The fall ------------------------------------------------------------------------------------------------

func _on_fell() -> void:
	if phase >= Phase.FALLEN or not _all_players_dead():
		return
	_set_phase(Phase.FALLEN)
	_spawner.cancel_all()
	ui.hud.visible = false
	ui.mobile_controls.set_suppressed(true)
	_audio.fade_out_music(1.6)
	_travel.prepare()
	create_tween().tween_property(_camera, ^"offset", _camera.offset * 0.55, 2.4).set_trans(Tween.TRANS_SINE)
	curtain.set_film(true)
	await _wait(2.0)
	await curtain.fade(1.0, 0.9)
	_stage_the_quiet()
	await _wait(0.9)
	_play_robot_scene()


## In the dark everything moves to its mark: the clips of the body and the robot only fit one way round.
func _stage_the_quiet() -> void:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		node.queue_free()
	for node in find_children("CeilingDrop*", "Node3D", true, false):
		node.queue_free()
	for p in _players:
		if is_instance_valid(p):
			p.visible = false
			p.process_mode = Node.PROCESS_MODE_DISABLED
	# The ones that did it stand around, done with their job.
	for mark: Marker3D in $Bystanders.get_children():
		var enemy := (GOLEM if String(mark.name).begins_with("Golem") else COMPACTOR).instantiate() as EnemyBase
		enemy.show_overhead_health_bar = false
		enemy.enable_spatial_audio = false
		add_child(enemy)
		enemy.global_transform = mark.global_transform
		enemy.set_physics_process(false)
		enemy.set_process(false)
		enemy.anim_controller.play(&"Idle", 0.0)
	_power = 0.55
	_sun.light_energy *= 0.7
	_body = SPROUT_MODEL.instantiate() as Node3D
	add_child(_body)
	_body.global_transform = Transform3D(Basis(Vector3.UP, PI / 2.0).scaled(Vector3.ONE * CleanupRobot.MODEL_SCALE), body_spot())
	_body_anim = _body.find_children("*", "AnimationPlayer", true, false)[0]
	for clip: StringName in [&"Sprout_Dead_Limp", &"Sprout_Robot_Dragged", &"Sprout_Chute_Fall"]:
		_body_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_body_anim.play(&"Sprout_Dead_Limp")


## Where the body has to lie for the robot to end up in front of the chute.
func body_spot() -> Vector3:
	var stand := CleanupRobot.BESIDE_BODY.origin * CleanupRobot.MODEL_SCALE
	# In the room's axes: the robot stands north of the body, backs off east, turns north and closes in.
	var robot_at := Vector3(stand.z + DRAG_BACK, 0.0, -stand.x - DRAG_IN)
	return _chute.global_position - (robot_at + Vector3(-CleanupRobot.CHUTE_LEFT, 0.0, -CleanupRobot.CHUTE_AHEAD))


# --- The robot -----------------------------------------------------------------------------------------------

const DRAG_BACK := 1.3 * CleanupRobot.MODEL_SCALE
const DRAG_IN := 0.55 * CleanupRobot.MODEL_SCALE


func _play_robot_scene() -> void:
	if phase != Phase.FALLEN:
		return
	_set_phase(Phase.ROBOT)
	var at := _body.global_position
	var stand := robot.place_beside(_body)
	robot.visible = true
	robot.process_mode = Node.PROCESS_MODE_INHERIT
	robot.global_transform = Transform3D(Basis(Vector3.UP, PI), _robot_gate.global_position + Vector3(0.0, 0.0, -0.9))
	_shot(at + Vector3(-2.3, 0.55, 1.9), at + Vector3(1.5, 0.55, -0.2))
	_film.make_current()
	curtain.fade(0.0, 1.6)
	_dolly(at + Vector3(-2.0, 0.65, 2.3), at + Vector3(2.2, 0.8, -0.3), 6.0)
	await _wait(2.4)
	_robot_gate.set_open(true)
	await _wait(0.7)
	await robot.drive_to(Vector3(_robot_gate.global_position.x, 0.0, stand.origin.z), 2.4)
	_robot_gate.set_open(false)
	var stop := stand.origin + Vector3(1.5, 0.0, 0.0)
	await robot.drive_to(stop, 3.2)
	_dolly(at + Vector3(-1.0, 1.5, 3.7), at + Vector3(0.7, 0.7, -0.2), 2.6)
	robot.act(&"Notice")
	await _wait(1.25)
	await robot.drive_to(stand.origin, 1.4)
	robot.global_transform = stand
	robot.act(&"Grab", 0.1)
	_body_anim.play(&"Sprout_Robot_Grabbed", 0.1)
	await _wait(2.0)
	robot.take(_body)
	robot.act(&"DragLoop", 0.0)
	_body_anim.play(&"Sprout_Robot_Dragged", 0.0)
	_dolly(at + Vector3(-1.5, 1.7, 3.3), at + Vector3(1.7, 0.75, -0.9), 3.6)
	await robot.roll(-DRAG_BACK, 2.4)
	await robot.turn_to(0.0, 1.5)
	await robot.roll(DRAG_IN, 1.1)
	var chute := _chute.global_position
	_dolly(chute + Vector3(-3.3, 1.5, 2.9), chute + Vector3(0.3, 0.95, 0.9), 1.2)
	_body_anim.play(&"Sprout_Robot_Dumped", 0.15)
	robot.chute_fed.connect(func() -> void:
		_body.visible = false
		CentipedeFx.burst(self, chute + Vector3(0.0, 0.7, 0.3), CentipedeFx.PUFF, Color(0.5, 0.44, 0.36, 0.7), 7, 1.2, 0.9, 0.7, -0.3), CONNECT_ONE_SHOT)
	await robot.dump()
	robot.act(&"Nudge", 0.15)
	await _wait(0.8)
	_dolly(chute + Vector3(-0.9, 1.0, 1.5), chute + Vector3(0.0, 0.7, -0.2), 1.3)
	await _wait(0.5)
	await curtain.fade(1.0, 0.7)
	_fall_down_the_pipe()


func _fall_down_the_pipe() -> void:
	if phase != Phase.ROBOT:
		return
	_set_phase(Phase.PIPE)
	_body.visible = true
	_body_anim.play(&"Sprout_Chute_Fall", 0.0)
	$Rooms.visible = false
	$Lamps.visible = false
	_sun.visible = false
	robot.visible = false
	await _travel.fall(pipe, curtain, _body, 1.9, 2.6)
	_leave()


# --- Leaving -------------------------------------------------------------------------------------------------

## Down the pipe, or straight away when it is skipped: the Mother Tree has the last word either way.
func _leave() -> void:
	if phase == Phase.LEAVING:
		return
	curtain.set_black(1.0)
	_set_phase(Phase.LEAVING)
	IntroState.finish()
	_travel.go(IntroState.Arrival.LESSON)


func _set_phase(next: Phase) -> void:
	phase = next
	phase_changed.emit(next)


# --- Helpers -------------------------------------------------------------------------------------------------

func _lead_player_x() -> float:
	var best := player.global_position.x
	for p in _players:
		if is_instance_valid(p) and not p.health.is_dead:
			best = maxf(best, p.global_position.x)
	return best


func _living_anchor() -> Vector3:
	var sum := Vector3.ZERO
	var count := 0
	for p in _players:
		if is_instance_valid(p) and not p.health.is_dead:
			sum += p.global_position
			count += 1
	return (sum / float(count)) if count > 0 else player.global_position


func _nearest_living_player(from: Vector3) -> PlayerSprout:
	var best: PlayerSprout = null
	var best_dist := INF
	for p in _players:
		if is_instance_valid(p) and not p.health.is_dead:
			var d := from.distance_squared_to(p.global_position)
			if d < best_dist:
				best_dist = d
				best = p
	return best if best != null else player


func _all_players_dead() -> bool:
	for p in _players:
		if is_instance_valid(p) and p.health != null and not p.health.is_dead:
			return false
	return true


func _shot(from: Vector3, at: Vector3) -> void:
	_look_from = from
	_look_at = at


func _dolly(from: Vector3, at: Vector3, duration: float) -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, ^"_look_from", from, duration)
	tw.tween_property(self, ^"_look_at", at, duration)


## Stops with the pause menu, unlike a SceneTree timer, and ends quietly with the scene.
func _wait(seconds: float) -> void:
	var tw := create_tween()
	tw.tween_interval(seconds)
	await tw.finished
