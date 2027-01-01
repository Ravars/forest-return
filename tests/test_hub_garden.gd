extends SceneTree
## The hub garden: money comes home, trash areas open for scrap, beds take seeds, trees grow with every run, it is all
## saved, and nobody can walk into or out of places they should not.

const HUB := "res://scenes/rooms/base_level.tscn"
const SAVE := "user://test_garden.cfg"
const STORY_SAVE := "user://test_garden_story.cfg"
const STEP := 0.5
const AREAS: Array[StringName] = [&"spill", &"lantern_row", &"old_dock", &"west_gallery", &"cold_store", &"long_yard"]

var _failures := 0


func _init() -> void:
	_run.call_deferred()
	_give_up_after.call_deferred(70.0)


func _give_up_after(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
	print("HUB GARDEN: FAILED, still running after %d seconds" % seconds)
	_clean()
	quit(1)


func _check(ok: bool, what: String) -> void:
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _seconds(time: float) -> void:
	await create_timer(time).timeout


func _open() -> Node:
	var hub := (load(HUB) as PackedScene).instantiate()
	root.add_child(hub)
	for i in 8:
		await physics_frame
	return hub


func _close(hub: Node) -> void:
	hub.queue_free()
	for i in 3:
		await process_frame


func _clean() -> void:
	for file: String in [SAVE, STORY_SAVE]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func _run() -> void:
	HubGarden.path = SAVE
	StoryState.path = STORY_SAVE
	_clean()
	HubGarden.load_save()
	StoryState.load_save()
	_test_money()
	await _test_buried_hub()
	await _test_growing()
	await _test_open_hub()
	_test_new_game()
	_clean()
	print("HUB GARDEN: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _test_money() -> void:
	print("Money")
	RunPowers.start_new_run()
	RunPowers.scrap = 57
	RunPowers.seeds = 6
	RunPowers.start_new_run()
	_check(HubGarden.scrap == 57 and HubGarden.seeds == 6, "what a run did not spend goes home")
	_check(RunPowers.scrap == 0 and RunPowers.seeds == 0, "the next run starts with empty pockets")
	_check(not HubGarden.clear_area(&"old_dock", 120) and HubGarden.scrap == 57, "an area cannot be cleared on credit")
	HubGarden.load_save()
	_check(HubGarden.scrap == 57 and HubGarden.seeds == 6, "the money at home is saved")


func _test_buried_hub() -> void:
	print("Buried hub")
	var hub := await _open()
	var life := hub.get_node("HubLife") as HubLife
	var player := PlayerForms.resolve_spawn(hub, ^"PlayerSpawn")
	_check(life.areas.size() == HubGarden.AREAS, "all areas are there")
	var beds := life.open_beds().size()
	for area in life.areas:
		beds += area.beds().size()
	_check(beds == HubGarden.BEDS, "all beds are there (%d)" % beds)
	_check(life.places.all(func(p: HubPlace) -> bool: return p.extent.grow(1.0).position.x >= HubLife.HALL.position.x and HubLife.HALL.encloses(Rect2i(p.extent.grow(1.0)))), "the life map covers every place")
	_check(life.tree.stage == 0, "the Mother Tree is bare")
	_check((hub.get_node("GameUI") as GameUIController).hud._scrap_counter.amount == 57, "the HUD shows the scrap at home")
	var walk := _walkable(hub, player)
	var inside := 0
	for area in life.areas:
		for spot: Vector2i in walk:
			if area.extent.grow(-1.2).has_point(Vector2(spot) * STEP):
				inside += 1
	_check(inside == 0, "no way into buried areas (%d)" % inside)
	_check(not _enters(walk, life, &"village"), "no way into the village before the rats' door opens")
	_check(_stays_home(walk, life), "no way out of the home")
	for node_name: String in ["SubterraneanExit", "FormPedestal_Tank", "FormPedestal_Rose"]:
		_check(_reaches(walk, (hub.find_child(node_name, true, false) as Node3D).global_position, 1.4), "%s can be reached" % node_name)
	for bed in life.open_beds():
		_check(_reaches(walk, bed.global_position, 0.8), "%s can be reached" % bed.name)
	for area in life.areas:
		if area.is_reachable():
			_check(_reaches(walk, area.entrance(), 0.6), "the ring of %s can be reached" % area.name)
	# Pay by standing in the ring.
	var spill := hub.get_node("Places/spill") as HubArea
	player.global_position = spill.entrance() + Vector3.UP * 0.1
	await _seconds(0.5)
	_check(not spill.is_free(), "passing through a ring buys nothing")
	await _seconds(1.4)
	_check(spill.is_free() and HubGarden.scrap == 17, "standing in the ring clears the area (scrap %d)" % HubGarden.scrap)
	await _seconds(5.5)
	_check(spill.get_node_or_null("Heaps") == null and spill.get_node_or_null("Block") == null, "the heaps are gone")
	var homes := hub.get_node("Places/lantern_row") as HubArea
	_check(not homes.is_reachable(), "the homes wait for a way through the village or the dock")
	var bed := spill.beds()[0]
	_check(_reaches(_walkable(hub, player), bed.global_position, 0.8), "its beds can be reached")
	player.global_position = bed.global_position + Vector3.UP * 0.2
	await _seconds(2.0)
	_check(HubGarden.age_of(bed.name) == 0 and HubGarden.seeds == 1, "standing in a bed plants a tree (seeds %d)" % HubGarden.seeds)
	_check(StoryState.count(&"area_cleared", &"spill") == 1 and StoryState.count(&"tree_planted") == 1, "the story hears about it")
	_check(not _enters(_walkable(hub, player), life, &"village"), "the rats' door is still shut")
	player.global_position = life.rat_door.global_position + Vector3.UP * 0.1
	await _seconds(3.2)
	_check(StoryState.count(StoryState.RAT_DOOR_OPEN) == 1, "standing in its ring opens the rats' door")
	walk = _walkable(hub, player)
	_check(_enters(walk, life, &"village"), "and the village can be walked into")
	_check(homes.is_reachable() and _reaches(walk, homes.entrance(), 0.6), "the homes can be cleared from there")
	var village := hub.get_node("Places/village") as HubPlace
	for rat_name: StringName in [&"Trader", &"Shaman", &"Sentinel"]:
		var rat := life.find_rat(rat_name)
		_check(village.is_ancestor_of(rat) and _reaches(walk, rat.global_position, 1.7), "%s waits in the village until the homes are free" % rat_name)
	await _close(hub)


func _test_growing() -> void:
	print("Growing")
	HubGarden.load_save()
	_check(HubGarden.is_cleared(&"spill") and HubGarden.tree_count() == 1, "areas and trees are saved")
	var bed: StringName = &"spill_1"
	RunPowers.start_new_run()
	var hub := await _open()
	_check(HubGarden.age_of(bed) == 0, "a run in which nothing happened does not count")
	await _close(hub)
	for i in HubGarden.GROWN_AGE:
		RunStats.kills = 3
		RunPowers.start_new_run()
		HubGarden.come_back()
		HubGarden.come_back()
	_check(HubGarden.age_of(bed) == HubGarden.GROWN_AGE, "one year older per run (%d)" % HubGarden.age_of(bed))


func _test_open_hub() -> void:
	print("Restored hub")
	for area in AREAS:
		HubGarden.scrap = 1000
		HubGarden.clear_area(area, 1)
	var hub := await _open()
	var life := hub.get_node("HubLife") as HubLife
	var player := PlayerForms.resolve_spawn(hub, ^"PlayerSpawn")
	var walk := _walkable(hub, player)
	_check(_stays_home(walk, life), "no way out of the home")
	for bed in life.open_beds():
		if not _reaches(walk, bed.global_position, 1.6):
			_check(false, "%s can be reached" % bed.name)
	_check(life.open_beds().size() == HubGarden.BEDS, "every bed is open")
	for place in life.places:
		_check(place.way_there and _enters(walk, life, place.name), "%s can be walked into" % place.title)
	for rat: RatNpc in get_nodes_in_group(&"hub_rats"):
		_check(_reaches(walk, rat.global_position, 1.7), "%s can be talked to" % rat.name)
	for bed in life.rare_beds:
		_check(_reaches(walk, bed.global_position, 0.8), "%s can be reached" % bed.name)
	for node: Node3D in [life.ring_spot, life.root_spot, hub.find_child("GaugeSpot", true, false)]:
		_check(_reaches(walk, node.global_position, 1.6), "%s can be used" % node.name)
	_check(_steps_to(hub, player, (hub.find_child("SubterraneanExit", true, false) as Node3D).global_position) < 8.0 * 5.0, "the way up is less than 8 seconds away for the Tank")
	life.plant_all()
	HubGarden.grow_all(3)
	life.show_garden(true)
	_check(life.tree.stage == 3 and is_equal_approx(HubGarden.life(), 1.0), "a full garden brings the Mother Tree to full bloom")
	await _seconds(6.5)
	_check(root.get_viewport().get_camera_3d() == hub.get_node("IsometricCamera"), "the camera comes back to the player")
	walk = _walkable(hub, player)
	_check(_reaches(walk, (hub.find_child("SubterraneanExit", true, false) as Node3D).global_position, 1.4), "trees do not block the way out")
	await _close(hub)


func _test_new_game() -> void:
	print("New game")
	StoryState.reset()
	HubGarden.load_save()
	_check(HubGarden.area_count() == 0 and HubGarden.tree_count() == 0 and HubGarden.scrap == 0, "forgetting the story buries the hub again")


## Every spot, on a grid, that a player can walk to from where they stand at the start.
func _walkable(hub: Node, player: PlayerBase) -> Dictionary:
	var query := PhysicsShapeQueryParameters3D.new()
	var body := SphereShape3D.new()
	body.radius = 0.42
	query.shape = body
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	var space := (hub as Node3D).get_world_3d().direct_space_state
	var start := Vector2i(Vector2(0.0, 4.0) / STEP)
	var seen := {start: true}
	var open: Array[Vector2i] = [start]
	while not open.is_empty():
		var spot: Vector2i = open.pop_back()
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next := spot + side
			if seen.has(next) or absi(next.x) > 140 or absi(next.y) > 100:
				continue
			query.transform.origin = Vector3(next.x * STEP, 0.7, next.y * STEP)
			if space.intersect_shape(query, 1).is_empty():
				seen[next] = true
				open.append(next)
	return seen


func _reaches(walk: Dictionary, at: Vector3, within: float) -> bool:
	for spot: Vector2i in walk:
		if (Vector2(spot) * STEP).distance_to(Vector2(at.x, at.z)) <= within:
			return true
	return false


func _enters(walk: Dictionary, life: HubLife, id: StringName) -> bool:
	var inside := (life.get_node("../Places/%s" % id) as HubPlace).extent.grow(-1.2)
	return walk.keys().any(func(spot: Vector2i) -> bool: return inside.has_point(Vector2(spot) * STEP))


## Metres to walk from the start to a spot, in straight lines around the corners of the grid path.
func _steps_to(hub: Node, player: PlayerBase, to: Vector3) -> float:
	var walk := _walkable(hub, player)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(-20, -40, 120, 80)
	grid.cell_size = Vector2.ONE * STEP
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(-20, 100):
		for y in range(-40, 40):
			grid.set_point_solid(Vector2i(x, y), not walk.has(Vector2i(x, y)))
	var path := grid.get_point_path(Vector2i(Vector2(0.0, 4.0) / STEP), Vector2i(Vector2(to.x, to.z) / STEP), true)
	var far := 0.0
	for i in range(1, path.size()):
		far += path[i].distance_to(path[i - 1])
	print("    %.1f m to the way up" % far)
	return far if path.size() > 1 else INF


func _stays_home(walk: Dictionary, life: HubLife) -> bool:
	for spot: Vector2i in walk:
		var at := Vector2(spot) * STEP
		if not life.places.any(func(p: HubPlace) -> bool: return p.extent.grow(1.05).has_point(at)):
			print("    outside at ", at)
			return false
	return true
