class_name IntroArrival
extends Node3D
## Coming down the pipe into the hub. The first time the Sprout is told what it is; after the rescue it brings a seed,
## and the Mother Tree grows it into the first real form. On any other visit this only points the way.

signal finished

const REVEAL := preload("res://resources/intro/intro_reveal.tres")
const AGAIN := preload("res://resources/intro/intro_again.tres")
const SPROUTING := preload("res://resources/intro/intro_sprouting.tres")
const CURTAIN := preload("res://scenes/intro/intro_curtain.tscn")
const FALL_HEIGHT := 7.0
const FALL_TIME := 0.42

@export var player_path: NodePath
@export var ui_path: NodePath

var _curtain: IntroCurtain = null
var _camera: Camera3D = null
var _sprout: PlayerBase = null
var _sprout2: PlayerBase = null
var _ui: GameUIController = null
var _skipped: bool = false
var _kind := IntroState.Arrival.NONE
var _seed: FormSeed = null


func _ready() -> void:
	_kind = IntroState.arriving
	if _kind == IntroState.Arrival.NONE:
		_point_the_way()
		return
	IntroState.arriving = IntroState.Arrival.NONE
	PlayerForms.story_locks = true
	_curtain = CURTAIN.instantiate() as IntroCurtain
	add_child(_curtain)
	_curtain.skip_pressed.connect(func() -> void: _skipped = true)
	_ui = get_node(ui_path) as GameUIController
	var spawn := get_node_or_null(player_path) as PlayerSpawnMarker
	if spawn != null:
		spawn.override_form_id = PlayerForms.SPROUT
	# Wait one frame so PlayerSpawnMarker's deferred spawn and UI binding run after parent setup finishes.
	await get_tree().process_frame
	_sprout = PlayerForms.resolve_spawn(self, player_path)
	await get_tree().process_frame
	_sprout2 = CoopPlayerSpawner.find_player_by_index(self, 1)
	while get_tree().root.get_node(^"PerformanceDirector").call(&"is_preparing_effects"):
		await get_tree().process_frame
	_ui.story.cancel()
	_ui.hud.visible = false
	_ui.mobile_controls.set_suppressed(true)
	_show_pedestals(false)
	_play()


## An ordinary visit: a new form is announced once, and before the first one the captive is what matters.
func _point_the_way() -> void:
	if not PlayerForms.has_locks():
		return
	_ui = get_node(ui_path) as GameUIController
	await get_tree().process_frame
	await get_tree().process_frame
	if IntroState.needs_rescue():
		_prompt("TAKE THE TUNNEL · FREE THE CAPTIVE")
		return
	for form in PlayerForms.get_unlocked():
		if StoryState.was_told(_told_id(form)):
			continue
		StoryState.mark_told(_told_id(form))
		await _wait(1.0)
		while _ui.story.is_open or get_tree().paused:
			await get_tree().process_frame
		_announce(form, "The Mother Tree can grow you into them now")
		return


func _announce(form: StringName, line: String) -> void:
	_ui.hud.banner.announce(UITokens.as_name(PlayerForms.INFO[form]["title"]), line, PlayerForms.INFO[form]["color"], 2.6)


static func _told_id(form: StringName) -> StringName:
	return StringName("form_" + form)


## Long enough to read; the beds and rings of the hub need the same place.
func _prompt(text: String) -> void:
	_ui.hud.set_context_prompt("MOVE", text, true)
	var tw := create_tween()
	tw.tween_interval(14.0)
	tw.tween_callback(func() -> void: _ui.hud.set_context_prompt("", "", false))


func _show_pedestals(on: bool) -> void:
	for pedestal: FormPedestal in get_tree().get_nodes_in_group(&"form_pedestals"):
		pedestal.visible = on and (PlayerForms.is_unlocked(pedestal.form_id) or IntroState.is_rescued())


func _play() -> void:
	var ground := _sprout.global_position
	ground.y = 0.06
	var ground2 := ground + Vector3(1.15, 0.0, 0.25)
	for p in _both_sprouts():
		p.set_process(false)
		p.set_physics_process(false)
		p.rotation.y = PI # Faces the camera.
	var usual := get_viewport().get_camera_3d()
	_camera = Camera3D.new()
	_camera.fov = 40.0
	add_child(_camera)
	_camera.look_at_from_position(ground + Vector3(0.15, 1.7, 4.1), ground + Vector3(0.0, 0.75, 0.0))
	_camera.make_current()
	_curtain.set_film(true)
	_sprout.global_position = ground + Vector3.UP * FALL_HEIGHT
	if _sprout2 != null and is_instance_valid(_sprout2):
		_sprout2.global_position = ground2 + Vector3.UP * (FALL_HEIGHT + 0.8)
	_act(&"Chute_Fall")
	if _kind == IntroState.Arrival.RESCUED:
		_seed = FormSeed.make(PlayerForms.STALKER)
		add_child(_seed)
		_seed.global_position = _sprout.global_position + Vector3(0.6, 1.0, 0.4)
	await _wait(0.5)
	_curtain.fade(0.0, 0.5)
	await _wait(0.6)
	var fall := create_tween().set_parallel()
	fall.tween_property(_sprout, ^"global_position", ground, FALL_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if _sprout2 != null and is_instance_valid(_sprout2):
		fall.tween_property(_sprout2, ^"global_position", ground2, FALL_TIME + 0.08).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if _seed != null:
		_seed.fly_to(ground + Vector3(0.85, 0.45, 0.35), 1.5, 0.0)
	await fall.finished
	_act(&"Compost_Land", 0.05)
	_splash(ground)
	if _sprout2 != null and is_instance_valid(_sprout2):
		_splash(ground2)
	await _wait(2.6 if _kind == IntroState.Arrival.LESSON else 1.6)
	var rise := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	rise.tween_property(_camera, ^"global_transform", Transform3D(Basis.IDENTITY, ground + Vector3(0.0, 1.5, 5.2)).looking_at(ground + Vector3(0.0, 0.55, 0.0)), 3.4)
	_act(&"Rebirth_Rise", 0.2)
	TankFx.leaves(self, ground + Vector3.UP * 0.4, 8, 1.6, Vector3.UP, 90.0, 1.6)
	await _wait(3.0)
	_act(&"Idle_Hub", 0.25)
	await _wait(0.5)
	_curtain.set_film(false)
	match _kind:
		IntroState.Arrival.LESSON:
			await _ui.story.play(REVEAL)
		IntroState.Arrival.FELL:
			if not StoryState.was_told(AGAIN.id):
				await _ui.story.play(AGAIN)
		IntroState.Arrival.RESCUED:
			await _ui.story.play(SPROUTING)
			await _grow_up(ground)
	_hand_over(usual, ground)


## The seed goes into the ground at the Sprout's feet, bamboo closes around both, and somebody taller steps out.
func _grow_up(ground: Vector3) -> void:
	_ui.hud.visible = false
	_ui.mobile_controls.set_suppressed(true)
	_skipped = false
	_curtain.set_film(true)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_camera, ^"global_transform", Transform3D(Basis.IDENTITY, ground + Vector3(-1.3, 1.5, 5.4)).looking_at(ground + Vector3(0.0, 1.15, 0.0)), 4.2)
	_act(&"Interact_FreePlant", 0.2)
	_seed.fly_to(ground + Vector3(0.0, 0.2, 0.55), 1.0, 0.7)
	await _wait(1.1)
	_seed.create_tween().tween_property(_seed, ^"scale", Vector3.ONE * 0.05, 0.5)
	CentipedeFx.shockwave(self, ground + Vector3.UP * 0.12, 2.6, StalkerFx.SAP, 0.6, 0.12)
	_sound(preload("res://assets/audio/player/mid/mid_special.wav"), -4.0, 0.8)
	await _wait(0.5)
	_seed.queue_free()
	for ring in 3:
		StalkerFx.stalk_ring(self, ground, 1.25 - 0.32 * ring, 9 - 2 * ring, 1.0 + 0.25 * ring, 2.1 - 0.4 * ring)
		StalkerFx.leaves(self, ground + Vector3.UP * (0.4 + 0.5 * ring), 10, 2.6, Vector3.UP, 90.0, 1.4)
		await _wait(0.4)
	CentipedeFx.column(self, ground, 0.2, 1.1, 4.2, StalkerFx.SAP, 0.0, 0.7)
	CentipedeFx.burst(self, ground + Vector3.UP * 1.2, CentipedeFx.GLOW, StalkerFx.SAP_LIGHT, 26, 3.4, 1.2, 0.34, -1.0)
	PlayerForms.select(0, PlayerForms.STALKER)
	PlayerForms.select(1, PlayerForms.STALKER)
	StoryState.mark_told(_told_id(PlayerForms.STALKER))
	_sprout = PlayerForms.swap(_sprout, PlayerForms.STALKER)
	_sprout.set_process(false)
	_sprout.set_physics_process(false)
	_sprout.global_position = ground
	_sprout.rotation.y = PI
	if _sprout2 != null and is_instance_valid(_sprout2):
		_sprout2 = PlayerForms.swap(_sprout2, PlayerForms.STALKER)
		_sprout2.set_process(false)
		_sprout2.set_physics_process(false)
		_sprout2.global_position = ground + Vector3(1.15, 0.0, 0.25)
		_sprout2.rotation.y = PI
	_act(&"Rebirth_Rise")
	await _wait(1.9)
	_sound(preload("res://assets/audio/player/mid/mid_strike_2.wav"), -4.0, 0.9)
	_act(&"Special_GroveBurst", 0.15)
	await _wait(0.85)
	StalkerFx.leaves(self, ground + Vector3.UP * 0.8, 20, 7.0, Vector3.UP, 75.0, 1.1)
	CentipedeFx.shockwave(self, ground + Vector3.UP * 0.1, 3.2, StalkerFx.TEAL, 0.5, 0.16)
	await _wait(0.6)
	_act(&"Idle_Hub", 0.3)
	await _wait(0.9)


func _hand_over(usual: Camera3D, ground: Vector3) -> void:
	_curtain.set_film(false)
	_curtain.fade(0.0, 0.3)
	_sprout.global_position = ground
	if _sprout2 != null and is_instance_valid(_sprout2):
		_sprout2.global_position = ground + Vector3(1.15, 0.0, 0.25)
	for p in _both_sprouts():
		p.set_process(true)
		p.set_physics_process(true)
		p.state_machine.transition_to(&"Idle_Combat", {}, true)
	if is_instance_valid(usual):
		usual.make_current()
	_camera.queue_free()
	_ui.hud.visible = true
	_ui.mobile_controls.set_suppressed(false)
	_show_pedestals(true)
	if _kind == IntroState.Arrival.RESCUED:
		_announce(PlayerForms.STALKER, "Your first real body")
		_prompt("TAKE THE TUNNEL · FLOOR 1")
	else:
		_prompt("TAKE THE TUNNEL · FREE THE CAPTIVE")
	finished.emit()


func _both_sprouts() -> Array[PlayerBase]:
	var list: Array[PlayerBase] = []
	if _sprout != null and is_instance_valid(_sprout):
		list.append(_sprout)
	if _sprout2 != null and is_instance_valid(_sprout2):
		list.append(_sprout2)
	return list


func _act(clip: StringName, blend: float = 0.0) -> void:
	for p in _both_sprouts():
		p.anim_controller.play(clip, blend, 1.0, true)


func _splash(at: Vector3) -> void:
	CentipedeFx.dust_ring(self, at + Vector3.UP * 0.1, 0.6, Color(0.24, 0.18, 0.12, 0.9), 14, 2.6, 0.7)
	CentipedeFx.burst(self, at + Vector3.UP * 0.2, CentipedeFx.PETAL, Color("#A9772F"), 18, 5.0, 1.3, 0.22, 4.0, Vector3.UP, 60.0)
	CentipedeFx.burst(self, at + Vector3.UP * 0.2, CentipedeFx.GLOW, Color("#7CF5D0"), 16, 3.0, 1.4, 0.2, -0.6)
	_sound(preload("res://assets/audio/player/tank/tank_death_collapse.wav"), -3.0, 1.0)


func _sound(stream: AudioStream, volume_db: float, pitch: float) -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = stream
	sound.volume_db = volume_db
	sound.pitch_scale = pitch
	sound.bus = &"SFX"
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()


func _wait(seconds: float) -> void:
	if _skipped:
		return
	var tw := create_tween()
	tw.tween_interval(seconds)
	while tw.is_running() and not _skipped:
		await get_tree().process_frame
