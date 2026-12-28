class_name RescueRun
extends RoomRunManager
## Run 2, the rescue: three rooms with nothing but small fists, and a captive behind glass in the last one.
## Its seed goes down the chute with the player; IntroArrival continues at the Mother Tree.

signal phase_changed(phase: Phase)

enum Phase { ROOMS, GLASS, FREEING, PIPE, FELL, LEAVING }

const REST := 0.6 # Share of the health that comes back after a room.
## The share of the damage that gets through on the first try. Every try makes the next one easier, down to EASIEST.
const FIRST_TRY := 0.75
const EASIER := 0.85
const EASIEST := 0.35
const CAPTIVE := preload("res://resources/intro/intro_captive.tres")
const SPROUT_MODEL := preload("res://assets/player/sprout/P0_TheSprout.glb")
const SPROUT_SCALE := CleanupRobot.MODEL_SCALE
const SFX_CLUNK := preload("res://assets/audio/hub/hub_elevator_clank.wav")

@onready var ui: GameUIController = $GameUI
@onready var curtain: IntroCurtain = $IntroCurtain
@onready var pipe: IntroPipe = $IntroPipe
@onready var _camera: IsometricFollowCamera = $IsometricCamera
@onready var _film: Camera3D = $FilmCamera
@onready var _audio: RoomAudioDirector = $RoomAudioDirector

var phase: Phase = Phase.ROOMS
var hero: PlayerSprout = null
var _travel := HubTravel.new()
var _seed: FormSeed = null
var _look_from := Vector3.ZERO
var _look_at := Vector3.ZERO


func _ready() -> void:
	IntroState.arriving = IntroState.Arrival.NONE
	PlayerForms.story_locks = true
	super()
	add_child(_travel)
	hero = player as PlayerSprout
	var dmg_mod := maxf(FIRST_TRY * pow(EASIER, StoryState.count(IntroState.TRIES)), EASIEST)
	for p in CoopPlayerSpawner.get_all_players(self):
		if p is PlayerSprout:
			var sp := p as PlayerSprout
			if not sp.fell.is_connected(_on_fell):
				sp.fell.connect(_on_fell)
		if p.health != null:
			p.health.set_damage_modifier(self, &"rescue_tries", dmg_mod)
	StoryState.record(IntroState.TRIES)
	StoryState.save()
	# The UI connects at the end of this frame, so what follows it has the last word.
	room_loaded.connect(func(_index: int, _scene: PackedScene, _room: Node3D) -> void: _greet_room.call_deferred())
	room_cleared.connect(func(_index: int) -> void: _on_room_won.call_deferred())
	curtain.skip_pressed.connect(_leave)
	curtain.set_black(1.0)
	curtain.fade(0.0, 1.2)


func _process(_delta: float) -> void:
	if _film.current:
		_film.look_at_from_position(_look_from, _look_at)


# --- The rooms -----------------------------------------------------------------------------------------------

## No powers and no choices yet: that is what comes after the first real form.
func load_room(room_scene: PackedScene, increment_index: bool = true) -> void:
	super(room_scene, increment_index)
	room_reward = &""


func _roll_door_rewards() -> void:
	pass


func captive_room() -> CaptiveRoom:
	return current_room_instance as CaptiveRoom


func _greet_room() -> void:
	# The last mark is the captive, where a floor has its boss.
	ui.hud.set_room_progress(current_room_index, room_pool.rooms_before_boss - 1)
	ui.pause_menu.show_leave(true)
	match current_room_index:
		1:
			ui.hud.banner.announce("The Rescue", "One of us is asleep behind glass, three rooms in", UITokens.TEXT_PRIMARY, 2.6)
		3:
			ui.hud.banner.announce("There They Are", "Clear the room, then break the glass", PlayerForms.INFO[PlayerForms.STALKER]["color"], 2.0)


func _on_room_won() -> void:
	if _all_players_dead():
		return
	var room := captive_room()
	if room == null:
		for p in CoopPlayerSpawner.get_all_players(self):
			if p.health != null and not p.health.is_dead:
				var gained := p.health.heal(p.health.max_health * REST)
				if gained > 0.0:
					FloatingDamageNumber3D.spawn_text(self, p.global_position + Vector3.UP * 2.0, "+%d" % roundi(gained), Color("#A8F070"), 1.1)
					TankFx.leaves(self, p.global_position + Vector3.UP * 0.4, 8, 1.8, Vector3.UP, 80.0, 1.2)
		ui.hud.set_context_prompt("MOVE", "GO THROUGH A GATE", true)
		return
	_set_phase(Phase.GLASS)
	_travel.prepare()
	_audio.fade_out_music(2.0)
	room.pod.unlock()
	room.pod.broken.connect(_free, CONNECT_ONE_SHOT)
	ui.hud.set_context_prompt("ATTACK", "BREAK THE GLASS", true)


# --- The captive ---------------------------------------------------------------------------------------------

func _free() -> void:
	if phase != Phase.GLASS:
		return
	_set_phase(Phase.FREEING)
	var room := captive_room()
	var pod := room.pod
	var at := pod.global_position
	_take_over()
	_camera.add_trauma(0.5)
	await _wait(0.45)
	# The cut hides the step to the mark.
	_place(at + Vector3(-1.3, 0.02, 2.5), at)
	_act(&"Idle_Hub")
	var p2 := CoopPlayerSpawner.find_player_by_index(self, 1)
	if p2 != null:
		_place_player(p2, at + Vector3(1.1, 0.02, 2.6), at)
		p2.anim_controller.play(&"Idle_Hub", 0.0, 1.0, true)
	_shot(at + Vector3(2.4, 1.3, 5.6), at + Vector3(-0.55, 1.25, 0.6))
	_film.make_current()
	_dolly(at + Vector3(1.7, 1.55, 4.5), at + Vector3(-0.5, 1.45, 0.4), 3.6)
	await _wait(0.9)
	await pod.wake()
	await _wait(0.5)
	curtain.set_film(false)
	await ui.story.play(CAPTIVE)
	ui.hud.visible = false
	ui.mobile_controls.set_suppressed(true)
	curtain.set_film(true)
	_dolly(at + Vector3(2.0, 1.25, 4.6), at + Vector3(-0.6, 1.1, 1.2), 1.6)
	await _wait(0.5)
	_seed = FormSeed.make(PlayerForms.STALKER)
	add_child(_seed)
	_seed.global_position = pod.heart()
	_seed.scale = Vector3.ONE * 0.2
	_seed.create_tween().tween_property(_seed, ^"scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pod.let_go()
	await _wait(1.1)
	_act(&"Interact_FreePlant", 0.15)
	if p2 != null:
		p2.anim_controller.play(&"Interact_FreePlant", 0.15, 1.0, true)
	await _seed.fly_to(hero.global_position + Vector3(0.25, 0.75, -0.55), 1.3)
	await _wait(0.7)
	_leap(room)


## Run to the chute with the seed close by, and jump.
func _leap(room: CaptiveRoom) -> void:
	var chute := room.chute.global_position
	var edge := chute + Vector3(0.0, 0.02, 2.5)
	var way := edge - hero.global_position
	way.y = 0.0
	_place(hero.global_position, edge)
	_act(&"Move_Run", 0.1)
	_dolly(chute + Vector3(-2.9, 1.5, 4.6), chute + Vector3(0.1, 0.9, 0.3), 1.1)
	var time := way.length() / 4.6
	var p2 := CoopPlayerSpawner.find_player_by_index(self, 1)
	var run := create_tween().set_parallel()
	run.tween_property(hero, ^"global_position", edge, time)
	if p2 != null:
		var edge2 := edge + Vector3(1.0, 0.0, 0.3)
		_place_player(p2, p2.global_position, edge2)
		p2.anim_controller.play(&"Move_Run", 0.1, 1.0, true)
		run.tween_property(p2, ^"global_position", edge2, time)
	_seed.fly_to(edge + Vector3(0.35, 0.9, 0.0), time, 0.2)
	await run.finished
	_place(edge, chute)
	_act(&"Dash_RootStep", 0.05)
	_seed.fly_to(chute + Vector3(0.0, 0.8, -0.5), 0.4, 0.5)
	var from := hero.global_position
	var to := chute + Vector3(0.0, 0.55, -0.35)
	var jump := create_tween().set_parallel()
	jump.tween_method(func(t: float) -> void: hero.global_position = from.lerp(to, t) + Vector3.UP * sin(t * PI) * 0.75, 0.0, 1.0, 0.42)
	if p2 != null:
		_place_player(p2, p2.global_position, chute)
		p2.anim_controller.play(&"Dash_RootStep", 0.05, 1.0, true)
		var from2 := p2.global_position
		jump.tween_method(func(t: float) -> void: p2.global_position = from2.lerp(to, t) + Vector3.UP * sin(t * PI) * 0.75, 0.0, 1.0, 0.42)
	await jump.finished
	hero.visible = false
	if p2 != null:
		p2.visible = false
	_seed.visible = false
	_clunk()
	CentipedeFx.burst(self, chute + Vector3(0.0, 0.7, 0.3), CentipedeFx.PUFF, Color(0.5, 0.44, 0.36, 0.7), 7, 1.2, 0.9, 0.7, -0.3)
	StalkerFx.leaves(self, chute + Vector3(0.0, 0.8, 0.4), 8, 2.4, Vector3.BACK, 60.0)
	await _wait(0.5)
	await curtain.fade(1.0, 0.5)
	await _fall(true)
	_leave()


# --- Down the pipe -------------------------------------------------------------------------------------------

func _on_fell() -> void:
	if phase >= Phase.FREEING or not _all_players_dead():
		return
	_set_phase(Phase.FELL)
	wave_director.reset()
	_take_over()
	_audio.fade_out_music(1.2)
	_travel.prepare()
	create_tween().tween_property(_camera, ^"offset", _camera.offset * 0.55, 2.0).set_trans(Tween.TRANS_SINE)
	await _wait(1.7)
	await curtain.fade(1.0, 0.7)
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	await _fall(false)
	_leave()


func _fall(with_seed: bool) -> void:
	if phase == Phase.LEAVING:
		return
	_set_phase(Phase.PIPE if with_seed else Phase.FELL)
	for p in CoopPlayerSpawner.get_all_players(self):
		p.visible = false
	room_container.visible = false
	($Sun as Node3D).visible = false
	var body := SPROUT_MODEL.instantiate() as Node3D
	add_child(body)
	var anim := body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	anim.get_animation(&"Sprout_Chute_Fall").loop_mode = Animation.LOOP_LINEAR
	anim.play(&"Sprout_Chute_Fall")
	if with_seed:
		_seed.reparent(pipe.seat, false)
		_seed.transform = Transform3D(Basis(), Vector3(0.75, 0.3, 0.35))
		_seed.visible = true
	await _travel.fall(pipe, curtain, body, 1.4, 2.2 if with_seed else 1.2)


## Skipping counts too: once the glass is broken, the seed is on its way.
func _leave() -> void:
	if phase == Phase.LEAVING:
		return
	var freed := phase != Phase.FELL
	curtain.set_black(1.0)
	_set_phase(Phase.LEAVING)
	if freed:
		IntroState.finish_rescue()
	_travel.go(IntroState.Arrival.RESCUED if freed else IntroState.Arrival.FELL)


# --- Helpers -------------------------------------------------------------------------------------------------

func _set_phase(next: Phase) -> void:
	phase = next
	phase_changed.emit(next)


## From here on the players only watch.
func _take_over() -> void:
	ui.hud.visible = false
	ui.hud.banner.dismiss()
	ui.mobile_controls.set_suppressed(true)
	for p in CoopPlayerSpawner.get_all_players(self):
		p.hurtbox.invulnerable = true
		if not p.health.is_dead:
			p.input_controller.clear_virtual_inputs()
			p.movement.halt_immediately()
			p.set_process(false)
			p.set_physics_process(false)
	curtain.set_film(true)


func _all_players_dead() -> bool:
	var players := CoopPlayerSpawner.get_all_players(self)
	if players.is_empty():
		return hero == null or hero.health.is_dead
	for p in players:
		if p.health != null and not p.health.is_dead:
			return false
	return true


func _place(at: Vector3, facing: Vector3) -> void:
	_place_player(hero, at, facing)


func _place_player(p: PlayerBase, at: Vector3, facing: Vector3) -> void:
	p.global_position = at
	var way := facing - at
	p.rotation.y = atan2(-way.x, -way.z)


func _act(clip: StringName, blend: float = 0.0) -> void:
	hero.anim_controller.play(clip, blend, 1.0, true)


func _shot(from: Vector3, at: Vector3) -> void:
	_look_from = from
	_look_at = at


func _dolly(from: Vector3, at: Vector3, duration: float) -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, ^"_look_from", from, duration)
	tw.tween_property(self, ^"_look_at", at, duration)


func _clunk() -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = SFX_CLUNK
	sound.bus = &"SFX"
	sound.volume_db = -5.0
	sound.pitch_scale = 1.4
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()


## Stops with the pause menu, unlike a SceneTree timer, and ends quietly with the scene.
func _wait(seconds: float) -> void:
	var tw := create_tween()
	tw.tween_interval(seconds)
	await tw.finished
