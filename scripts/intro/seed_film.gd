class_name SeedFilm
extends Node3D
## The short film after a boss that had a form of the player inside: the seed leaves the wreck, falls down the pipe
## and takes root at the Mother Tree. The fight's scene stays loaded and paused behind it, so the run goes on after.
## GameUIController plays it the first time such a boss falls; F3 plays it at any time.

signal _never

const SCENE := "res://scenes/intro/seed_film.tscn"
## So that the press that ended the fight does not also skip the film.
const SKIP_AFTER := 1.2
const RING_SHADER := preload("res://assets/vfx/tank/shaders/fx_charge_ring.gdshader")
## The freed plant on its pedestal.
const PLANT := Vector2(0.5, 0.9)
const PIPE_SPEED := 26.0

@onready var curtain: IntroCurtain = $IntroCurtain
@onready var pipe: IntroPipe = $IntroPipe
@onready var camera: Camera3D = $Camera
@onready var garden: Node3D = $Garden
@onready var _tree: MotherTree = $Garden/MotherTree
@onready var _spot: Marker3D = $Garden/Spot
@onready var _banner: CeremonyBanner = $Titles/Banner

var form: StringName = PlayerForms.TANK
var _seed: FormSeed = null
var _cut: bool = false
var _over: bool = false
var _hidden: Array[Node3D] = []

static var _asked: bool = false


## The form whose seed this boss holds, or nothing when there is none or it is already at the Mother Tree.
static func form_inside(boss_id: StringName) -> StringName:
	if boss_id == &"" or not PlayerForms.has_locks():
		return &""
	for candidate: StringName in PlayerForms.UNLOCKS:
		if PlayerForms.UNLOCKS[candidate] == boss_id and IntroState.is_rescued() and not PlayerForms.is_unlocked(candidate):
			return candidate
	return &""


## Loads it during the fight, so nothing stops when the boss falls.
static func prepare() -> void:
	if not _asked and DisplayServer.get_name() != "headless":
		_asked = ResourceLoader.load_threaded_request(SCENE, "PackedScene") == OK


## `ui` gives the scene to cover; `at` is the foot of what the seed comes out of, `size` how
## far that reaches to the front and how high its heart is. Returns when the game goes on.
static func play(ui: GameUIController, form_id: StringName, at: Vector3, size: Vector2 = PLANT) -> void:
	var packed := (ResourceLoader.load_threaded_get(SCENE) if _asked else load(SCENE)) as PackedScene
	_asked = false
	var film := packed.instantiate() as SeedFilm
	film.form = form_id
	ui.get_parent().add_child(film)
	await film._run(ui, at, size)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	garden.visible = false
	_banner.visible = false
	curtain.set_black(0.0)
	# The hub paints how much of its floor is alive; here it is green around her roots only.
	var ground := $Garden/Floor as MeshInstance3D
	var material := ground.get_surface_override_material(0).duplicate() as ShaderMaterial
	material.set_shader_parameter(&"life_map", garden.get_meta(&"moss"))
	ground.set_surface_override_material(0, material)
	curtain.skip_pressed.connect(func() -> void: _cut = true)


func _run(ui: GameUIController, at: Vector3, size: Vector2) -> void:
	var usual := get_viewport().get_camera_3d()
	get_tree().paused = true
	ui.hud.visible = false
	ui.mobile_controls.set_suppressed(true)
	for player in CoopPlayerSpawner.get_all_players(self):
		player.input_controller.clear_virtual_inputs()
	_show(usual, at, size)
	while not _over and not _cut:
		await get_tree().process_frame
	# Skipped or not, it ends the same way.
	curtain.set_black(1.0)
	_cover_scene(false)
	if is_instance_valid(usual):
		usual.make_current()
	garden.queue_free()
	pipe.queue_free()
	_banner.dismiss()
	curtain.set_film(false)
	ui.hud.visible = true
	ui.mobile_controls.set_suppressed(false)
	get_tree().paused = false
	if _cut:
		ui.hud.banner.announce(UITokens.as_name(PlayerForms.INFO[form]["title"]), "Waits for you at the Mother Tree", PlayerForms.INFO[form]["color"], 2.4)
	curtain.fade(0.0, 0.5)
	# The rest of the film must not hold anything up.
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(queue_free)


func _exit_tree() -> void:
	if not _over and not _cut:
		get_tree().paused = false


func _show(usual: Camera3D, at: Vector3, size: Vector2) -> void:
	await _out_of_the_wreck(usual, at, size)
	await _down_the_pipe()
	await _into_the_ground()
	_over = true


func _out_of_the_wreck(usual: Camera3D, at: Vector3, size: Vector2) -> void:
	var side := usual.global_position - at if usual != null else Vector3.BACK
	side.y = 0.0
	side = side.normalized() if side.length() > 0.5 else Vector3.BACK
	var out := at + side * (size.x + 1.4)
	var heart := at + Vector3.UP * size.y
	var back := side * (size.x + size.y)
	curtain.set_film(true, false)
	_look(heart + back * 1.4 + side * 3.8 + Vector3.UP * 2.1, heart + Vector3.UP * 0.6)
	camera.make_current()
	_dolly(heart + back * 1.2 + side * 2.8 + Vector3.UP * 1.4, heart + side * 0.4 + Vector3.UP * 0.85, 2.4)
	_seed = FormSeed.make(form)
	add_child(_seed)
	_seed.global_position = heart
	_seed.scale = Vector3.ONE * 0.1
	_seed.create_tween().tween_property(_seed, ^"scale", Vector3.ONE * 1.25, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_seed.fly_to(heart + side * (size.x + 0.2) + Vector3.UP * 1.1, 1.4, 0.2)
	_sound(preload("res://assets/audio/hub/plant_liberate_chime.wav"), -3.0, 1.0)
	_shape_burst(heart + Vector3.UP * 0.3)
	await _wait(SKIP_AFTER)
	curtain.set_film(true)
	await _wait(0.7)
	# The freed plant's roots open a way down.
	_dolly(out + side * 3.6 + Vector3.UP * 2.5, out + Vector3.UP * 0.7, 1.0)
	var hole := _disc(out + Vector3.UP * 0.05, 0.85, Color("#070A08"))
	hole.scale = Vector3.ONE * 0.02
	hole.create_tween().tween_property(hole, ^"scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	TankFx.root_ring(self, out, 1.0, 11, 0.55, 3.0, 24.0)
	CentipedeFx.dust_ring(self, out + Vector3.UP * 0.1, 0.9, Color(0.42, 0.36, 0.28, 0.8), 12, 2.2)
	_sound(preload("res://assets/audio/player/tank/tank_dash_rootstep.wav"), -3.0, 0.8)
	await _wait(0.75)
	_seed.fly_to(out + Vector3.DOWN * 0.9, 0.75, 0.9)
	await _wait(0.62)
	CentipedeFx.column(self, out, 0.7, 0.35, 3.0, FormSeed.LIGHTS[form], 0.0, 0.5)
	CentipedeFx.burst(self, out + Vector3.UP * 0.2, CentipedeFx.GLOW, FormSeed.LIGHTS[form], 16, 3.2, 0.9, 0.26, 2.0, Vector3.UP, 40.0)
	await _wait(0.35)
	await _fade(1.0, 0.35)


func _down_the_pipe() -> void:
	_cover_scene(true)
	pipe.speed = PIPE_SPEED
	var body := Node3D.new()
	add_child(body)
	_seed.reparent(body, false)
	_seed.transform = Transform3D(Basis().scaled(Vector3.ONE * 1.7), Vector3(0.0, -0.3, 0.0))
	pipe.start(body)
	_sound(preload("res://assets/audio/player/mid/mid_dash.wav"), -5.0, 0.6)
	await _fade(0.0, 0.3)
	await _wait(0.8)
	pipe.overgrown = true
	await _wait(1.7)
	await _fade(1.0, 0.35)


func _into_the_ground() -> void:
	var ground := _spot.global_position
	garden.visible = true
	_look(ground + Vector3(-3.6, 1.5, 8.6), ground + Vector3(0.0, 4.6, -5.0))
	camera.environment = garden.get_meta(&"air")
	camera.fov = 48.0
	camera.make_current()
	pipe.running = false
	pipe.visible = false
	_seed.reparent(garden, false)
	_seed.scale = Vector3.ONE * 1.5
	_seed.global_position = ground + Vector3(-0.8, 11.0, -2.0)
	_seed.fly_to(ground + Vector3(0.0, 0.5, 0.0), 2.3, 0.0)
	_dolly(ground + Vector3(-1.9, 1.7, 6.4), ground + Vector3(0.0, 1.3, -0.6), 2.4)
	await _fade(0.0, 0.4)
	await _wait(1.9)
	_seed.create_tween().tween_property(_seed, ^"scale", Vector3.ONE * 0.05, 0.4)
	_seed.fly_to(ground, 0.4, 0.0)
	await _wait(0.35)
	_seed.visible = false
	CentipedeFx.shockwave(garden, ground + Vector3.UP * 0.12, 3.4, FormSeed.LIGHTS[form], 0.8, 0.12)
	CentipedeFx.dust_ring(garden, ground + Vector3.UP * 0.1, 0.5, Color(0.24, 0.18, 0.12, 0.9), 12, 2.2, 0.6)
	_sound(preload("res://assets/audio/shared/shared_pickup_seed.wav"), -2.0, 0.7)
	_tree.rejoice()
	var ring := CentipedeFx.ground_quad(garden, ground + Vector3.UP * 0.04, 1.45, RING_SHADER)
	var material := ring.material_override as ShaderMaterial
	var color: Color = PlayerForms.INFO[form]["color"]
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"sap", color.lightened(0.4))
	CentipedeFx.tween_param(ring.create_tween(), material, &"fill", 0.0, 1.0, 1.1)
	await _wait(1.0)
	_dolly(ground + Vector3(-0.8, 1.25, 4.0), ground + Vector3(0.0, 0.95, 0.0), 3.4)
	_grow_shape(ground)
	await _wait(0.55)
	var body := _make_body(ground)
	CentipedeFx.column(garden, ground, 0.3, 1.2, 4.4, FormSeed.LIGHTS[form], 0.0, 0.7)
	_shape_burst(ground + Vector3.UP * 1.1)
	_sound(preload("res://assets/audio/player/tank/tank_rebirth_rise.wav"), -2.0, 1.0)
	await _wait(1.5)
	_banner.announce(UITokens.as_name(PlayerForms.INFO[form]["title"]), "The Mother Tree can grow you into them now", color, 2.3)
	_sound(preload("res://assets/audio/ui/ui_banner_cleared.wav"), -3.0, 1.0)
	await _wait(maxf(body.current_animation_length - 1.5, 0.1))
	body.play(_idle(), 0.35)
	await _wait(1.6)
	await _fade(1.0, 0.45)


func _idle() -> StringName:
	return FormPedestal.MODELS[form][1]


## The form itself, seen for the first time. Returns what moves it.
func _make_body(ground: Vector3) -> AnimationPlayer:
	var body := (load(FormPedestal.MODELS[form][0]) as PackedScene).instantiate() as Node3D
	garden.add_child(body)
	body.global_position = ground
	body.rotation.y = -0.2
	# The rings in the hub show them smaller than they are.
	body.scale = Vector3.ONE * float(FormPedestal.MODELS[form][2]) * 1.15
	var anim := body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	anim.get_animation(_idle()).loop_mode = Animation.LOOP_LINEAR
	anim.play(String(_idle()).replace("Idle_Hub", "Rebirth_Rise"))
	return anim


## What closes around the seed before somebody steps out: roots, bamboo or petals.
func _grow_shape(ground: Vector3) -> void:
	_sound(preload("res://assets/audio/player/mid/mid_special.wav"), -5.0, 0.8)
	for ring in 3:
		var radius := 1.25 - 0.3 * ring
		match form:
			PlayerForms.STALKER:
				StalkerFx.stalk_ring(garden, ground, radius, 9 - 2 * ring, 1.0 + 0.25 * ring, 1.3, 0.25 * ring)
			PlayerForms.ROSE:
				TankFx.root_ring(garden, ground, radius, 9 - 2 * ring, 0.6 + 0.15 * ring, 1.2, -14.0, 0.25 * ring)
				RoseFx.petal_ring(garden, ground + Vector3.UP * (0.3 + 0.5 * ring), radius, 12, 2.2, 1.4)
			_:
				TankFx.root_ring(garden, ground, radius, 10 - 2 * ring, 0.8 + 0.3 * ring, 1.2, -18.0, 0.25 * ring)


func _shape_burst(at: Vector3) -> void:
	var host: Node = garden if garden.visible else self
	CentipedeFx.burst(host, at, CentipedeFx.GLOW, FormSeed.LIGHTS[form], 24, 3.2, 1.2, 0.32, -1.0)
	match form:
		PlayerForms.STALKER:
			StalkerFx.leaves(host, at, 16, 4.0, Vector3.UP, 85.0, 1.4)
		PlayerForms.ROSE:
			RoseFx.petals(host, at, 18, 3.6, Vector3.UP, 85.0, 1.5)
		_:
			TankFx.leaves(host, at, 16, 4.0, Vector3.UP, 85.0, 1.5)


# --- Helpers -------------------------------------------------------------------------------------------------

## Everything of the fight that can be seen, its lights included.
func _cover_scene(on: bool) -> void:
	if not on:
		for node in _hidden:
			if is_instance_valid(node):
				node.visible = true
		_hidden.clear()
		return
	for node in get_parent().get_children():
		if node is Node3D and node != self and not node is Camera3D and (node as Node3D).visible:
			(node as Node3D).visible = false
			_hidden.append(node)


func _disc(at: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.02
	disc.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	disc.material_override = material
	add_child(disc)
	disc.global_position = at
	return disc


func _look(from: Vector3, target: Vector3) -> void:
	camera.look_at_from_position(from, target)


func _dolly(to: Vector3, target: Vector3, seconds: float) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(camera, ^"global_transform", Transform3D(Basis.IDENTITY, to).looking_at(target), seconds)


func _sound(stream: AudioStream, volume_db: float, pitch: float) -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = stream
	sound.volume_db = volume_db
	sound.pitch_scale = pitch
	sound.bus = &"SFX"
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()


## Never comes back once the film was skipped, so nothing after it happens.
func _wait(seconds: float) -> void:
	var tw := create_tween()
	tw.tween_interval(seconds)
	await tw.finished
	if _cut:
		await _never


func _fade(alpha: float, seconds: float) -> void:
	curtain.fade(alpha, seconds)
	await _wait(seconds)
