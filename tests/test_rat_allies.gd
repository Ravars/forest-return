extends SceneTree
## Headless test for the Rat Society kit: pieces, merging, presets, sockets, clips, NPC manners, placement.

const FOLDER := "res://resources/allies/rats/"
const NPC := "res://scenes/allies/rats/rat_npc.tscn"
const ROOMS: Dictionary[String, int] = {
	"res://scenes/rooms/base_level.tscn": 9,
	"res://scenes/rooms/floor1/room_hideout_01_cozy_camp.tscn": 6,
	"res://scenes/rooms/floor1/room_hideout_02_supply_alley.tscn": 4,
}

var _failures: int = 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	print("  [%s] %s" % ["PASS" if ok else "FAIL", message])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame


func _run() -> void:
	_test_kit()
	await _test_presets()
	await _test_npc()
	await _test_rooms()
	print("RAT ALLIES: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _test_kit() -> void:
	print("-- the kit")
	for slot in RatOutfit.SLOTS:
		_check(RatKit.get_pieces_in(slot).size() >= 2, "Slot %s has a choice of pieces (%d)" % [slot, RatKit.get_pieces_in(slot).size()])
	_check(RatKit.get_prop_names().size() >= 20, "At least 20 props (%d)" % RatKit.get_prop_names().size())
	for clip in RatKit.LOOPS:
		_check(RatKit.get_clip_names().has(clip), "Looping clip %s exists" % clip)
	var bare := RatOutfit.new()
	bare.torso = &""
	var robed := RatOutfit.new()
	robed.torso = &"Torso_Robe"
	var thin := RatKit.build_mesh(bare)
	_check(thin.get_surface_count() <= 3, "A bare rat is at most three surfaces (%d)" % thin.get_surface_count())
	_check(RatKit.build_mesh(bare) == thin, "The same outfit reuses its mesh")
	_check(RatKit.build_mesh(robed) != thin, "Another outfit gets its own")
	var wide := RatOutfit.new()
	wide.torso = &""
	wide.stout = 1.0
	_check(RatKit.build_mesh(wide).get_aabb().size.z >= thin.get_aabb().size.z and RatKit.build_mesh(wide) != thin, "Build changes the mesh")
	_check(RatOutfit.make_villager(5).get_mesh_key() == RatOutfit.make_villager(5).get_mesh_key(), "A villager seed always gives the same rat")
	var looks: Dictionary[String, bool] = {}
	for i in 20:
		var villager := RatOutfit.make_villager(i)
		looks[villager.get_mesh_key()] = true
		for piece in villager.get_pieces():
			if not RatKit.has_piece(piece):
				_check(false, "Villager %d wears unknown piece %s" % [i, piece])
	_check(looks.size() == 20, "Twenty seeds give twenty different villagers")


func _test_presets() -> void:
	print("-- presets")
	var files := ResourceLoader.list_directory(FOLDER)
	_check(files.size() >= 15, "At least 15 presets (%d)" % files.size())
	for file in files:
		var outfit := load(FOLDER + file) as RatOutfit
		var good := outfit != null and RatKit.get_clip_names().has(outfit.idle_clip) and (outfit.greet_clip == &"" or RatKit.get_clip_names().has(outfit.greet_clip))
		for piece in outfit.get_pieces():
			good = good and RatKit.has_piece(piece)
		for slot in RatOutfit.PROP_SLOTS:
			good = good and (outfit.get(slot) == &"" or RatKit.get_prop_names().has(outfit.get(slot)))
		var rat := RatCharacter.new()
		rat.outfit = outfit
		root.add_child(rat)
		await process_frame
		_check(good and rat.get_clip() == outfit.idle_clip and rat.body.mesh.get_surface_count() <= 4, "%s: every piece, prop and clip exists; %d surfaces" % [outfit.display_name, rat.body.mesh.get_surface_count()])
		rat.free()
	var ranger := RatCharacter.new()
	ranger.outfit = load(FOLDER + "rat_ranger.tres")
	root.add_child(ranger)
	var hand := ranger.get_socket(&"right_hand")
	_check(hand.get_child_count() == 1 and ranger.get_item(&"right_hand") == &"Prop_Crossbow", "The crossbow is in the right hand")
	ranger.set_item(&"right_hand", &"Prop_Hammer")
	ranger.set_item(&"on_back", &"Prop_Crossbow")
	_check(hand.get_child_count() == 1 and ranger.get_socket(&"on_back").get_child_count() == 1, "Items swap between sockets")
	ranger.set_item(&"right_hand", &"")
	_check(hand.get_child_count() == 0, "A hand can be emptied")
	ranger.play_move(1.0)
	_check(ranger.get_clip() == &"Walk_Carry", "Walks with the item held up")
	ranger.play_move(3.5)
	_check(ranger.get_clip() == &"Run_Carry", "Runs when fast")
	ranger.outfit = load(FOLDER + "rat_pup.tres")
	await process_frame
	await process_frame
	_check(ranger.get_item(&"left_hand") == &"Prop_Slingshot" and ranger.get_item(&"right_hand") == &"", "Changing the outfit redresses the same rat")
	ranger.play(&"Idle", 0.0)
	await _frames(3)
	var skeleton := ranger.skeleton
	var head := (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Head"))).origin
	var foot := (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Foot.L"))).origin
	var nose := (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Eye.L"))).origin
	_check(head.y > 0.5 and head.y < 0.9 and foot.y < 0.15, "A pup is small and stands on the floor (head %.2f, foot %.2f)" % [head.y, foot.y])
	_check(nose.z < head.z, "Faces -Z")
	ranger.free()


func _test_npc() -> void:
	print("-- manners")
	var world := Node3D.new()
	root.add_child(world)
	var player := Node3D.new()
	player.add_to_group(&"player")
	player.position = Vector3(20, 0, 0)
	world.add_child(player)
	var smith := (load(NPC) as PackedScene).instantiate() as RatNpc
	smith.outfit = load(FOLDER + "rat_blacksmith.tres")
	world.add_child(smith)
	var met: Array = []
	smith.player_came_near.connect(func(_p: Node3D) -> void: met.append("near"))
	smith.player_left.connect(func(_p: Node3D) -> void: met.append("left"))
	await _frames(10)
	_check(smith.rat.get_clip() == &"Work_Hammer", "The smith works while alone")
	player.position = Vector3(2, 0, 0)
	await _frames(5)
	_check(smith.rat.get_clip() == &"Wave_Carry" and met == ["near"], "Greets a player who comes near")
	await _frames(70)
	var facing := -smith.rat.global_basis.z.normalized()
	_check(facing.dot(Vector3.RIGHT) > 0.95, "and turns to them (%.2f)" % facing.dot(Vector3.RIGHT))
	await _frames(60)
	_check(smith.rat.get_clip() == &"Idle_Carry", "Then waits, holding the hammer (%s)" % smith.rat.get_clip())
	player.position = Vector3(20, 0, 0)
	await _frames(80)
	_check(smith.rat.get_clip() == &"Work_Hammer" and met == ["near", "left"], "Goes back to work afterwards")
	_check((-smith.rat.global_basis.z).normalized().dot(Vector3.FORWARD) > 0.95, "facing the anvil again")
	world.free()


func _test_rooms() -> void:
	print("-- in the rooms")
	HubGarden.load_once()
	HubGarden._cleared["lantern_row"] = true # Or some of them would be under its trash. Not saved in tests.
	for path in ROOMS:
		var room := (load(path) as PackedScene).instantiate() as Node3D
		root.add_child(room)
		await _frames(4)
		var rats := room.find_children("*", "RatNpc", true, false)
		_check(rats.size() == ROOMS[path], "%s has %d rats" % [path.get_file(), rats.size()])
		var space := room.get_world_3d().direct_space_state
		for node in rats:
			var rat := node as RatNpc
			var probe := CapsuleShape3D.new()
			probe.radius = 0.2
			probe.height = 0.9
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = probe
			query.transform = Transform3D(Basis(), rat.global_position + Vector3(0, 0.75, 0))
			query.collision_mask = 1
			query.exclude = [rat.get_rid()]
			var hits := space.intersect_shape(query)
			if not hits.is_empty():
				_check(false, "%s stands inside %s" % [rat.name, hits[0]["collider"].name])
		room.free()
		await _frames(2)
