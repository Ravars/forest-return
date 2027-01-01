class_name HubLife
extends Node
## Runs the hub: brings the last run's scrap and seeds home, grows the trees, spreads moss and grass from everything
## alive, and frames the Mother Tree. HubGarden remembers; this shows.

signal tree_stage_reached(stage: int)

const FLOOR := preload("res://assets/environment/hub/materials/hub_floor.tres")
const FOLIAGE := preload("res://assets/environment/hub/materials/hub_foliage.tres")
const TUFT := preload("res://assets/environment/hub/Hub_Tuft.glb")
const RatDoorSpotScript := preload("res://scripts/hub/rat_door_spot.gd")
const RING_SPOT := Vector3(0.0, 0.0, 1.1)
const ROOT_SPOT := Vector3(3.5, 0.0, 1.7)
## Right of the Mother Tree, in the order of Grove.RARE.
const RARE_BEDS: Array[Vector3] = [Vector3(6.4, 0.0, 0.9), Vector3(10.6, 0.0, 0.3), Vector3(12.9, 0.0, 4.4)]
## Beside the way up, out of its path.
const GAUGE_SPOT := Vector3(17.2, 0.0, -0.9)
const MOST_TUFTS := 420
## The hall in metres, one cell of the life map per metre: x, z, width, depth. The floor material uses the same.
const HALL := Rect2i(-34, -14, 68, 44)
## Close to the Mother Tree the camera sinks and looks up to her.
const FAR_OFFSET := Vector3(0.0, 12.5, 11.5)
const TREE_OFFSET := Vector3(0.0, 9.4, 14.0)

@export var tree_path: NodePath
@export var camera_path: NodePath
@export var ui_path: NodePath
@export var spawn_path: NodePath

@onready var tree := get_node(tree_path) as MotherTree
@onready var _camera := get_node(camera_path) as IsometricFollowCamera
@onready var _ui := get_node(ui_path) as GameUIController
@onready var _heart: Vector3 = (get_node(spawn_path) as Node3D).global_position

var areas: Array[HubArea] = []
var rat_door: Area3D = null
var ring_spot: HubRingSpot = null
var root_spot: HubRootSpot = null
var gauge: HubGaugeSpot = null
var rare_beds: Array[HubRareBed] = []

var _core_beds: Array[HubBed] = []
var _moss := PackedFloat32Array()
var _earth := PackedFloat32Array()
var _goal_moss := PackedFloat32Array()
var _goal_earth := PackedFloat32Array()
var _map: ImageTexture = null
var _grass: MultiMeshInstance3D = null
var _tree_view: Node3D = null
var _event_view: Node3D = null
var _spread: Tween = null
var _filming: bool = false


func _ready() -> void:
	var older := HubGarden.come_back()
	for child in get_node(^"../Areas").get_children():
		var area := child as HubArea
		areas.append(area)
		area.cleared.connect(_on_area_cleared)
		for bed in area.beds():
			bed.planted.connect(_on_planted)
	for child in get_node(^"../Beds").get_children():
		_core_beds.append(child)
		(child as HubBed).planted.connect(_on_planted)
	_tree_view = _view_at(tree.global_position + Vector3(0.0, 6.0, 0.0))
	_event_view = _view_at(Vector3.ZERO)
	_moss.resize(HALL.size.x * HALL.size.y)
	_earth.resize(HALL.size.x * HALL.size.y)
	_grass = MultiMeshInstance3D.new()
	_grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_grass)
	for part in get_node(^"../Hall").find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_batch_static_old_trash()
	_measure()
	_moss = _goal_moss.duplicate()
	_earth = _goal_earth.duplicate()
	_paint()
	_plant_grass()
	_ui.hud.show_home_money.call_deferred()
	_setup_rat_door()
	_setup_rings()
	_setup_weapon_roots()
	_setup_rare_beds()
	refresh_gauge()
	HubGarden.save() # The beds have noted which tree each of them holds.
	refresh_pup_and_pedestals()
	if _ui != null and _ui.story != null:
		if not _ui.story.beat_told.is_connected(_on_story_beat_told):
			_ui.story.beat_told.connect(_on_story_beat_told)
		if not _ui.story.screen_toggled.is_connected(_on_story_screen_toggled):
			_ui.story.screen_toggled.connect(_on_story_screen_toggled)
	if _ui != null and _ui.rat_services != null:
		if not _ui.rat_services.deal_taken.is_connected(_on_hub_deal_taken):
			_ui.rat_services.deal_taken.connect(_on_hub_deal_taken)
	var perf := get_tree().root.get_node_or_null("PerformanceDirector")
	if perf != null and perf.has_method(&"preload_scene"):
		perf.call_deferred(&"preload_scene", "res://scenes/rooms/floor1_run.tscn")
	if older:
		# The beds were built before this node, at last visit's age: let the player see them grow.
		await _pause(1.2)
		show_garden(true)
	else:
		show_garden(false)


## Hub rat visibility: the base starts empty; every rat arrives once its story fact or area is earned.
const HUB_RAT_QUESTS := {
	&"Pup": {"active": StoryState.RAT_PUP_QUEST_ACTIVE, "rescued": StoryState.RAT_PUP_RESCUED, "starts_in_hub": false},
	&"Elder": {"active": &"", "rescued": StoryState.RAT_DOOR_OPEN, "starts_in_hub": false},
	&"Villager": {"active": &"", "rescued": StoryState.RAT_DOOR_OPEN, "starts_in_hub": false},
	&"Blacksmith": {"active": StoryState.RAT_BLACKSMITH_QUEST_ACTIVE, "rescued": StoryState.RAT_BLACKSMITH_RESCUED, "starts_in_hub": false},
	&"Gardener": {"active": StoryState.RAT_GARDENER_QUEST_ACTIVE, "rescued": StoryState.RAT_GARDENER_RESCUED, "starts_in_hub": false},
	&"Seamstress": {"active": &"", "rescued": &"", "area": &"lantern_row", "starts_in_hub": false},
	&"Trader": {"active": &"", "rescued": StoryState.RAT_TRADER_HOME, "starts_in_hub": false},
	&"Shaman": {"active": &"", "rescued": StoryState.RAT_SHAMAN_RESCUED, "starts_in_hub": false},
	&"Sentinel": {"active": &"", "rescued": StoryState.RAT_SENTINEL_RESCUED, "starts_in_hub": false},
}


func _setup_rat_door() -> void:
	var host := get_parent()
	if host == null:
		return
	rat_door = RatDoorSpotScript.new() as Area3D
	rat_door.name = "RatDoor"
	rat_door.position = Vector3(2.0, 0.0, 21.0)
	host.add_child.call_deferred(rat_door)
	rat_door.connect(&"door_opened", _on_rat_door_opened)


## The gauge comes with the first win, and the console can give or take it while the hub is open.
func refresh_gauge() -> void:
	if not RunPressure.is_unlocked():
		if gauge != null:
			gauge.queue_free()
			gauge = null
		return
	if gauge != null:
		gauge.refresh()
		return
	gauge = HubGaugeSpot.new()
	gauge.name = "PressureGauge"
	gauge.position = GAUGE_SPOT
	get_parent().add_child.call_deferred(gauge)
	gauge.screen_toggled.connect(_on_spot_screen_toggled)


func _on_spot_screen_toggled(open: bool) -> void:
	_ui.hud.visible = not open
	if _ui.mobile_controls != null:
		_ui.mobile_controls.set_suppressed(open)


func _setup_rings() -> void:
	ring_spot = HubRingSpot.new()
	ring_spot.name = "TreeRings"
	ring_spot.position = RING_SPOT
	get_parent().add_child.call_deferred(ring_spot)
	ring_spot.chosen.connect(_on_ring_chosen)
	ring_spot.screen_toggled.connect(_on_spot_screen_toggled)


func _setup_weapon_roots() -> void:
	root_spot = HubRootSpot.new()
	root_spot.name = "WeaponRoots"
	root_spot.position = ROOT_SPOT
	get_parent().add_child.call_deferred(root_spot)
	root_spot.screen_toggled.connect(_on_spot_screen_toggled)


func _setup_rare_beds() -> void:
	for i in Grove.RARE.size():
		var bed := HubRareBed.new()
		bed.name = String(Grove.RARE[i]).to_pascal_case()
		bed.tree_id = Grove.RARE[i]
		bed.position = RARE_BEDS[i]
		get_parent().add_child.call_deferred(bed)
		bed.planted.connect(_on_rare_planted)
		rare_beds.append(bed)


func _on_rare_planted(bed: HubRareBed) -> void:
	tree.rejoice()
	_look_at(bed.global_position, 2.4)
	_ui.hud.banner.announce(UITokens.as_name(Grove.INFO[bed.tree_id]["title"]), "%s can now turn up in runs" % Grove.power_names(bed.tree_id), Grove.INFO[bed.tree_id]["color"], 3.2)


func _on_ring_chosen(_ring: StringName, was_new: bool) -> void:
	if was_new:
		tree.rejoice()
	_ui.hud.show_home_money()


func _on_rat_door_opened() -> void:
	refresh_pup_and_pedestals()
	if _ui != null and _ui.story != null:
		var beat := StoryCatalog.find(&"hub_rat_door_opened")
		if beat != null and not StoryState.was_told(beat.id):
			_ui.story.play(beat)


func refresh_pup_and_pedestals() -> void:
	var rats_root := get_node_or_null(^"../Rats")
	if rats_root != null:
		var smith_home := StoryState.count(StoryState.RAT_BLACKSMITH_RESCUED) > 0
		var anvil := rats_root.get_node_or_null(^"RatAnvil") as Node3D
		if anvil != null:
			anvil.visible = smith_home
		for child in rats_root.get_children():
			var rat_npc := child as RatNpc
			if rat_npc == null:
				continue
			var active_fact := rat_npc.quest_active_fact
			var rescued_fact := rat_npc.rescued_fact
			var starts_here := rat_npc.starts_in_hub
			var required_area: StringName = &""
			if active_fact == &"" and rescued_fact == &"" and HUB_RAT_QUESTS.has(rat_npc.name):
				var cfg: Dictionary = HUB_RAT_QUESTS[rat_npc.name]
				active_fact = cfg["active"]
				rescued_fact = cfg["rescued"]
				starts_here = cfg["starts_in_hub"]
				required_area = cfg.get("area", &"")
			if active_fact == &"" and rescued_fact == &"" and required_area == &"":
				continue
			var quest_active := active_fact != &"" and StoryState.count(active_fact) > 0
			var rescued := (rescued_fact != &"" and StoryState.count(rescued_fact) > 0) or (required_area != &"" and HubGarden.is_cleared(required_area))
			var show_rat := rescued or (starts_here and not quest_active)
			rat_npc.visible = show_rat
			rat_npc.process_mode = Node.PROCESS_MODE_INHERIT if show_rat else Node.PROCESS_MODE_DISABLED
			var col := rat_npc.get_node_or_null(^"CollisionShape3D") as CollisionShape3D
			if col != null:
				col.disabled = not show_rat
			if rescued and show_rat:
				if rat_npc.is_node_ready() and rat_npc.rat != null and rat_npc.outfit != null:
					if rat_npc.rat.get_clip() != rat_npc.outfit.greet_clip:
						rat_npc.thank()
				else:
					rat_npc.thank.call_deferred()
			if rat_npc.name == &"Blacksmith":
				rat_npc.set_service_runtime(RatNpc.Service.ANVIL if (rescued and show_rat) else RatNpc.Service.NONE)
	if rat_door != null and is_instance_valid(rat_door):
		rat_door.call(&"refresh")
	for node in get_tree().get_nodes_in_group(&"form_pedestals"):
		var pedestal := node as FormPedestal
		if pedestal != null:
			pedestal.refresh()


func _on_story_beat_told(_beat: StoryBeat) -> void:
	refresh_pup_and_pedestals()
	if _ui != null and _ui.hud != null:
		_ui.hud.show_home_money()


func _on_story_screen_toggled(_open: bool) -> void:
	refresh_pup_and_pedestals()


func _on_hub_deal_taken(_rat: RatNpc, _deal: RatDeal) -> void:
	if _ui != null and _ui.hud != null:
		_ui.hud.show_home_money()


func _exit_tree() -> void:
	FOLIAGE.set_shader_parameter(&"player_spot", Vector3(0.0, -50.0, 0.0))


## Collapses the dozens of identical static perimeter trash-heap MeshInstance3Ds under OldTrash
## into one MultiMeshInstance3D per unique mesh (cutting hundreds of draw calls & shadow tris).
func _batch_static_old_trash() -> void:
	var old_trash := get_node_or_null(^"../OldTrash") as Node3D
	if old_trash == null:
		return
	var groups: Dictionary = {} # Mesh -> Array[MeshInstance3D]
	for node in old_trash.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		if not groups.has(mi.mesh):
			groups[mi.mesh] = []
		(groups[mi.mesh] as Array).append(mi)
	var batch_root := Node3D.new()
	batch_root.name = "OldTrashBatches"
	old_trash.add_child(batch_root)
	var inv_root := old_trash.global_transform.affine_inverse()
	for mesh_res: Mesh in groups.keys():
		var list: Array = groups[mesh_res]
		if list.size() < 2:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh_res
		mm.instance_count = list.size()
		for i in list.size():
			var mi := list[i] as MeshInstance3D
			mm.set_instance_transform(i, inv_root * mi.global_transform)
			mi.visible = false
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.lod_bias = 0.35
		batch_root.add_child(mmi)


## All beds that can be reached.
func open_beds() -> Array[HubBed]:
	var list := _core_beds.duplicate()
	for area in areas:
		if area.is_free():
			list.append_array(area.beds())
	return list


## For the test panel: clears the next area for free.
func clear_next() -> void:
	for area in areas:
		if not area.is_free() and area.is_reachable():
			HubGarden.scrap += area.price
			area.buy()
			return


## For the test panel: plants every bed that can be reached.
func plant_all() -> void:
	for bed in open_beds():
		if not HubGarden.is_planted(bed.name):
			HubGarden.seeds += bed.price
			HubGarden.plant(bed.name, bed.price)
	show_garden(true)


## Brings everything in line with HubGarden. With `lively`, what is new springs up.
func show_garden(lively: bool) -> void:
	for area in areas:
		area.refresh()
	for bed in open_beds():
		bed.refresh(lively)
	for bed in rare_beds:
		if bed.is_node_ready():
			bed.refresh(lively)
	if tree.show_life(HubGarden.life(), lively):
		_celebrate()
	_spread_moss()
	ring_spot.refresh()
	refresh_pup_and_pedestals()


func _process(_delta: float) -> void:
	# Whatever turns up in the run's purse here (test panel, say) is home already.
	HubGarden.bring_home()
	var player := CoopPlayerSpawner.find_player_by_index(self, 0)
	if player == null:
		return
	FOLIAGE.set_shader_parameter(&"player_spot", player.global_position)
	var near := 1.0 - smoothstep(4.0, 12.0, Vector2(player.global_position.x - _heart.x, player.global_position.z - _heart.z).length())
	_camera.offset = FAR_OFFSET.lerp(TREE_OFFSET, near)
	if _event_view.has_meta(&"on"):
		_camera.anchor = _event_view
		_camera.anchor_pull = 0.5
	else:
		_camera.anchor = _tree_view
		_camera.anchor_pull = 0.26 * near


func _on_area_cleared(area: HubArea) -> void:
	_look_at(area.center(), 3.2)
	for node in get_tree().get_nodes_in_group(&"hub_rats"):
		(node as RatNpc).thank()
	await _pause(2.6)
	_ui.hud.banner.announce(area.title, "%d BEDS TO PLANT" % area.beds().size(), Color("#A8F070"))
	show_garden(true)


func _on_planted(_bed: HubBed) -> void:
	show_garden(true)


func _look_at(at: Vector3, seconds: float) -> void:
	_event_view.global_position = at
	_event_view.set_meta(&"on", true)
	await _pause(seconds)
	_event_view.remove_meta(&"on")


## A new stage of the Mother Tree: step back far enough to see her whole.
func _celebrate() -> void:
	if _filming:
		return
	_filming = true
	while _ui.story.is_open or not _camera.current:
		await get_tree().process_frame
	tree_stage_reached.emit(tree.stage)
	var film := Camera3D.new()
	film.fov = 48.0
	add_child(film)
	var low := tree.global_position + Vector3(-2.5, 5.0, 21.0)
	film.look_at_from_position(low, tree.global_position + Vector3(0.0, 5.6, 0.0))
	film.make_current()
	_ui.hud.visible = false
	tree.rejoice()
	var rise := create_tween()
	rise.tween_property(film, ^"position", low + Vector3(5.0, 1.6, 1.5), 4.2).set_trans(Tween.TRANS_SINE)
	await rise.finished
	_ui.hud.visible = true
	_camera.make_current()
	film.queue_free()
	_filming = false


# --- Moss and grass -------------------------------------------------------

func _measure() -> void:
	_goal_moss = PackedFloat32Array()
	_goal_moss.resize(_moss.size())
	_goal_earth = _goal_moss.duplicate()
	var life := HubGarden.life()
	_dab(_goal_moss, tree.global_position + Vector3(0.0, 0.0, 2.0), 7.5 + 9.0 * life, 1.0)
	for area in areas:
		var box := Rect2i(area.extent)
		var soft := 0.26 + 0.12 * life
		for z in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var cell := _cell(x, z)
				if cell < 0:
					continue
				if area.is_free():
					var rim := mini(mini(x - box.position.x, box.end.x - 1 - x), mini(z - box.position.y, box.end.y - 1 - z))
					_goal_earth[cell] = 0.12 + 0.045 * mini(rim, 4)
					_goal_moss[cell] = maxf(_goal_moss[cell], soft * minf(0.4 + 0.2 * rim, 1.0))
				else:
					_goal_earth[cell] = 0.85
	for bed in open_beds():
		_dab(_goal_earth, bed.global_position, 2.2, 0.75)
		if bed.reach() > 0.0:
			_dab(_goal_moss, bed.global_position, bed.reach(), 1.0)


func _cell(x: int, z: int) -> int:
	return (z - HALL.position.y) * HALL.size.x + x - HALL.position.x if HALL.has_point(Vector2i(x, z)) else -1


func _dab(field: PackedFloat32Array, at: Vector3, reach: float, strength: float) -> void:
	for z in range(floori(at.z - reach), ceili(at.z + reach) + 1):
		for x in range(floori(at.x - reach), ceili(at.x + reach) + 1):
			var cell := _cell(x, z)
			if cell >= 0:
				var away := Vector2(x + 0.5 - at.x, z + 0.5 - at.z).length() / reach
				field[cell] = maxf(field[cell], strength * (1.0 - smoothstep(0.45, 1.0, away)))


func _paint() -> void:
	var bytes := PackedByteArray()
	bytes.resize(_moss.size() * 2)
	for i in _moss.size():
		# The outermost metre stays bare: beyond the hall the floor repeats it.
		if i % HALL.size.x in [0, HALL.size.x - 1] or i < HALL.size.x or i >= _moss.size() - HALL.size.x:
			continue
		bytes[i * 2] = int(_moss[i] * 255.0)
		bytes[i * 2 + 1] = int(_earth[i] * 255.0)
	var image := Image.create_from_data(HALL.size.x, HALL.size.y, false, Image.FORMAT_RG8, bytes)
	if _map == null:
		_map = ImageTexture.create_from_image(image)
		FLOOR.set_shader_parameter(&"life_map", _map)
	else:
		_map.update(image)


func _spread_moss() -> void:
	_measure()
	if _goal_moss == _moss and _goal_earth == _earth:
		return
	if _spread != null:
		_spread.kill()
	var from_moss := _moss.duplicate()
	var from_earth := _earth.duplicate()
	var step := {"last": -1}
	_spread = create_tween()
	_spread.tween_method(func(share: float) -> void:
		# Twelve steps are enough to look smooth, and cost a phone little.
		var now := ceili(share * 12.0)
		if now == step["last"]:
			return
		step["last"] = now
		for i in _moss.size():
			_moss[i] = lerpf(from_moss[i], _goal_moss[i], now / 12.0)
			_earth[i] = lerpf(from_earth[i], _goal_earth[i], now / 12.0)
		_paint(), 0.0, 1.0, 1.6)
	_spread.tween_callback(_plant_grass)


func _plant_grass() -> void:
	var spots: Array[Transform3D] = []
	var dice := RandomNumberGenerator.new()
	for z in HALL.size.y:
		for x in HALL.size.x:
			var moss := _moss[z * HALL.size.x + x]
			dice.seed = z * 1009 + x
			if moss < 0.55 or dice.randf() > moss * 0.75:
				continue
			var at := Vector3(HALL.position.x + x + dice.randf(), 0.0, HALL.position.y + z + dice.randf())
			if at.distance_to(tree.global_position) < 4.0:
				continue
			spots.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.7, 1.3)), at))
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.mesh = _tuft_mesh()
	mesh.instance_count = mini(spots.size(), MOST_TUFTS)
	# When there are too many, leave some out everywhere rather than one corner bare.
	for i in mesh.instance_count:
		mesh.set_instance_transform(i, spots[i * spots.size() / mesh.instance_count])
	_grass.multimesh = mesh


func _tuft_mesh() -> Mesh:
	var scene := TUFT.instantiate()
	var part := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mesh := part.mesh
	_grass.material_override = FOLIAGE
	scene.free()
	return mesh


## A tween of this node, so nothing goes on once the hub is left.
func _pause(seconds: float) -> Signal:
	return create_tween().tween_interval(seconds).finished


func _view_at(at: Vector3) -> Node3D:
	var view := Node3D.new()
	add_child(view)
	view.global_position = at
	return view
