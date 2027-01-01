class_name HubRingSpot
extends Node3D
## The rings in the floor before the Mother Tree, one for each she has grown. Pressing interact opens the screen where
## they are grown and turned. HubLife puts it there.

signal screen_toggled(open: bool)
signal chosen(ring: StringName, was_new: bool)

const SCREEN_SCENE := preload("res://scenes/ui/screens/tree_rings_screen.tscn")
const COLOR_ASLEEP := Color("#4A4A38")
const COLOR_OPEN := Color("#4DFFBE")
const SIDE_COLORS: Array[Color] = [Color("#FFD27D"), Color("#7ED63A")]
const FIRST_RADIUS := 0.42
const RADIUS_STEP := 0.24

var screen: TreeRingsScreen = null
var is_open: bool = false

var _prompt: DungeonPrompt = null
var _bands: Array[StandardMaterial3D] = []
var _paused_by_us: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in TreeRings.ORDER.size():
		var band := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = FIRST_RADIUS + RADIUS_STEP * i
		torus.outer_radius = torus.inner_radius + 0.1
		torus.ring_segments = 6
		band.mesh = torus
		band.scale.y = 0.35
		band.position.y = 0.04
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var look := StandardMaterial3D.new()
		look.emission_enabled = true
		band.material_override = look
		_bands.append(look)
		add_child(band)
	_prompt = DungeonPrompt.new()
	_prompt.text = "RINGS"
	_prompt.radius = 1.7
	_prompt.label_height = 2.4
	_prompt.process_mode = Node.PROCESS_MODE_PAUSABLE
	_prompt.used.connect(open)
	add_child(_prompt)
	refresh()


## Grown rings show the colour of player 1's side; one that can be grown now glows green.
func refresh() -> void:
	for i in _bands.size():
		var ring := TreeRings.ORDER[i]
		var side := HubGarden.ring_side(ring, 0)
		var color := SIDE_COLORS[side] if side >= 0 else (COLOR_OPEN if TreeRings.can_grow(ring) else COLOR_ASLEEP)
		_bands[i].albedo_color = color.darkened(0.3)
		_bands[i].emission = color
		_bands[i].emission_energy_multiplier = 1.1 if side >= 0 else (0.5 if TreeRings.can_grow(ring) else 0.05)


func open(player: PlayerBase) -> void:
	if is_open or get_tree().paused:
		return
	is_open = true
	var touch := player.input_controller.touch_controls_active # Before the screen hides the touch controls.
	if screen == null:
		screen = SCREEN_SCENE.instantiate() as TreeRingsScreen
		screen.visible = false
		add_child(screen)
	get_tree().paused = true
	_paused_by_us = true
	player.input_controller.clear_virtual_inputs()
	screen_toggled.emit(true)
	screen.present(player.player_index, CoopPlayerSpawner.get_all_players(self).size() > 1, touch)
	UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -3.0)
	while true:
		var pick: Dictionary = await screen.side_picked
		if pick.is_empty():
			break
		var was_new := not TreeRings.is_grown(pick["ring"])
		if TreeRings.choose(pick["ring"], player.player_index, pick["side"]):
			UIAudioHelper.play(self, UIAudioHelper.SFX_BOON_CHOOSE if was_new else UIAudioHelper.SFX_TAB, -2.0)
			chosen.emit(pick["ring"], was_new)
		else:
			UIAudioHelper.play(self, UIAudioHelper.SFX_DENIED, -2.5)
		refresh()
		screen.refresh()
	# The press that closed the screen must not also swing or dash.
	await get_tree().process_frame
	_close()


func _close() -> void:
	screen.visible = false
	is_open = false
	if _paused_by_us:
		get_tree().paused = false
		_paused_by_us = false
	screen_toggled.emit(false)


func _exit_tree() -> void:
	if _paused_by_us:
		get_tree().paused = false
