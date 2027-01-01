class_name HubRootSpot
extends Node3D
## The cradle before the Mother Tree where the weapon of player 1's form shows its other two roots, dark until they are
## earned. Pressing interact opens the screen where a player picks one. HubLife puts it there.

signal screen_toggled(open: bool)
signal grown(player: PlayerBase)

const SCREEN_SCENE := preload("res://scenes/ui/screens/weapon_roots_screen.tscn")
const COLOR_ASLEEP := Color("#1B211B")
const WATCH := 0.3
const SOCKETS: Array[Vector3] = [Vector3(-0.52, 0.0, 0.0), Vector3(0.52, 0.0, 0.0)]
## The pieces of each weapon as it stands in the cradle: [piece, where, turned by (degrees)].
const SHOWN := {
	WeaponRoots.SWINGING_STUMP: [[&"Stump_Handle", Vector3(0.0, 0.80, 0.0), Vector3.ZERO], [&"Stump_Head", Vector3(-0.50, 0.50, 0.25), Vector3.ZERO]],
	WeaponRoots.GATE: [[&"Gate_Body", Vector3(0.0, 0.85, 0.0), Vector3.ZERO]],
	WeaponRoots.SPLIT_CANE: [[&"Cane_Right", Vector3(-0.12, 0.70, 0.0), Vector3(0.0, 0.0, 14.0)], [&"Cane_Left", Vector3(0.12, 0.70, 0.0), Vector3(0.0, 0.0, -14.0)]],
	WeaponRoots.CROOK: [[&"Crook_Body", Vector3(0.0, 1.00, 0.0), Vector3.ZERO]],
	WeaponRoots.BRAMBLE_WHIP: [[&"Whip_Handle", Vector3(0.0, 0.85, 0.0), Vector3(-90.0, 0.0, 0.0)]],
	WeaponRoots.HORNET_THORN: [[&"Hornet_Body", Vector3(0.0, 0.60, 0.0), Vector3(-90.0, 0.0, 0.0)]],
}

var screen: WeaponRootsScreen = null
var is_open: bool = false

var _prompt: DungeonPrompt = null
var _weapons: Node3D = null
var _shown_form: StringName = &""
var _shown_open: Array = []
var _watch: float = 0.0
var _paused_by_us: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cradle := MeshInstance3D.new()
	cradle.mesh = RootWeapon.mesh_of(&"Cradle")
	add_child(cradle)
	var body := StaticBody3D.new()
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = Vector3(1.9, 1.2, 0.8)
	shape.shape = block
	shape.position.y = 0.6
	body.add_child(shape)
	add_child(body)
	_prompt = DungeonPrompt.new()
	_prompt.text = "WEAPON ROOTS"
	_prompt.radius = 2.1
	_prompt.label_height = 2.9
	_prompt.process_mode = Node.PROCESS_MODE_PAUSABLE
	_prompt.used.connect(open)
	add_child(_prompt)
	refresh()


func _process(delta: float) -> void:
	_watch -= delta
	if _watch <= 0.0:
		_watch = WATCH
		refresh()


## Player 1 may have become another form, and the console can open roots. The first body has no weapon to grow.
func refresh() -> void:
	var player := CoopPlayerSpawner.find_player_by_index(self, 0)
	var form := player.stats.form_id if player != null else &""
	var has_any := WeaponRoots.has_roots(form)
	visible = has_any
	_prompt.process_mode = Node.PROCESS_MODE_PAUSABLE if has_any else Node.PROCESS_MODE_DISABLED
	if not has_any:
		return
	var opened: Array = WeaponRoots.ORDER[form].map(WeaponRoots.is_open)
	if form == _shown_form and opened == _shown_open:
		return
	_shown_form = form
	_shown_open = opened
	if _weapons != null:
		_weapons.queue_free()
	_weapons = Node3D.new()
	add_child(_weapons)
	for i in SOCKETS.size():
		_show_weapon(WeaponRoots.ORDER[form][i], SOCKETS[i], opened[i])


func _show_weapon(root: StringName, at: Vector3, opened: bool) -> void:
	var holder := Node3D.new()
	holder.position = at
	holder.scale = Vector3.ONE * (0.72 if root in WeaponRoots.ORDER[PlayerForms.TANK] else 0.95)
	_weapons.add_child(holder)
	for part: Array in SHOWN[root]:
		var piece := MeshInstance3D.new()
		piece.mesh = RootWeapon.mesh_of(part[0])
		piece.position = part[1]
		piece.rotation_degrees = part[2]
		if not opened:
			piece.material_override = _asleep()
		holder.add_child(piece)
	if opened:
		var bloom := SharedFx.ground_quad(_weapons, global_position + at + Vector3.UP * 0.29, 0.5, RoseFx.MANDALA_SHADER).material_override as ShaderMaterial
		bloom.set_shader_parameter(&"reach", 1.0)
		bloom.set_shader_parameter(&"blossom", RootFeats.COLOR)


static func _asleep() -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.albedo_color = COLOR_ASLEEP
	look.roughness = 1.0
	return look


func open(player: PlayerBase) -> void:
	if is_open or get_tree().paused or not WeaponRoots.has_roots(player.stats.form_id):
		return
	is_open = true
	var touch := player.input_controller.touch_controls_active # Before the screen hides the touch controls.
	if screen == null:
		screen = SCREEN_SCENE.instantiate() as WeaponRootsScreen
		screen.visible = false
		add_child(screen)
	get_tree().paused = true
	_paused_by_us = true
	player.input_controller.clear_virtual_inputs()
	screen_toggled.emit(true)
	var index := player.player_index
	var form := player.stats.form_id
	var before := WeaponRoots.worn(index, form)
	screen.present(index, form, CoopPlayerSpawner.get_all_players(self).size() > 1, touch)
	UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -3.0)
	while true:
		var pick: Variant = await screen.root_picked
		if pick == null:
			break
		if WeaponRoots.choose(index, form, pick):
			UIAudioHelper.play(self, UIAudioHelper.SFX_BOON_CHOOSE, -3.0)
		else:
			UIAudioHelper.play(self, UIAudioHelper.SFX_DENIED, -2.5)
		screen.refresh()
	# The press that closed the screen must not also swing or dash.
	await get_tree().process_frame
	_close()
	if WeaponRoots.worn(index, form) != before and is_instance_valid(player):
		grow_anew(player)


## The Mother Tree grows the body again around the new weapon.
func grow_anew(player: PlayerBase) -> void:
	var fresh := PlayerForms.swap(player, player.stats.form_id, true)
	fresh.state_machine.transition_to(&"Rebirth_Rise", {}, true)
	grown.emit(fresh)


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
