extends SceneTree
## Seeds: which breakables give them, the robots' experiments, and where those stand in every combat room.
## `-- props`, `-- 1`, `-- 2` or `-- 3` (a floor) runs one part.

const RUNS := {"1": "res://scenes/rooms/floor1_run.tscn", "2": "res://scenes/rooms/floor2_run.tscn", "3": "res://scenes/rooms/floor3_run.tscn"}
const GIVES := {
	"res://scenes/environment/floor1/scrap_crate.tscn": 0,
	"res://scenes/environment/floor1/terrarium.tscn": 1,
	"res://scenes/environment/floor2/seed_pod.tscn": 1,
	"res://scenes/environment/floor2/herb_shelf.tscn": 2,
	"res://scenes/environment/experiments/test_pot.tscn": 2,
	"res://scenes/environment/experiments/graft_rig.tscn": 3,
	"res://scenes/environment/experiments/sprout_garden.tscn": 4,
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
	seed(5)
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "props" in parts:
		await _test_props()
	for number: String in RUNS:
		if parts.is_empty() or number in parts:
			await _test_floor(number)
	print("PLANT EXPERIMENTS: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _test_props() -> void:
	print("-- props")
	var player := (load("res://scenes/player/tank/player_tank.tscn") as PackedScene).instantiate() as PlayerTank
	root.add_child(player)
	player.global_position = Vector3(3, 0, 0)
	for path: String in GIVES:
		RunPowers.seeds = 0
		var prop := (load(path) as PackedScene).instantiate() as BreakableProp
		root.add_child(prop)
		await _frames(2)
		var sprout := prop.find_child("Sprout", true, false) as Node3D
		_check(sprout == null or not sprout.visible, "%s hides its parts until it breaks" % prop.name)
		prop.get_node(^"Hurtbox3D").receive_hit(HitData.create(10.0, HitData.HitStrength.LIGHT, 0.0, Vector3.FORWARD, player))
		prop.shatter(player)
		_check(prop.is_broken and RunPowers.seeds == GIVES[path], "  one hit breaks it: %d seeds" % RunPowers.seeds)
		if path.contains("experiments"):
			await _frames(130)
			_check(not is_instance_valid(prop) and is_instance_valid(sprout) and sprout.is_inside_tree() and sprout.scale.x > 1.0, "  and a free sprout stays behind")
	player.free()
	RunPowers.start_new_run()
	_check(RunPowers.seeds == 0, "A new run starts without seeds")


func _test_floor(number: String) -> void:
	print("-- floor ", number)
	var run := (load(RUNS[number]) as PackedScene).instantiate() as RoomRunManager
	run.auto_start_on_ready = false
	root.add_child(run)
	await _frames(3)
	for scene in run.room_pool.room_scenes:
		var name_of := scene.resource_path.get_file()
		run.load_room(scene)
		await _frames(3)
		var room := run.current_room_instance
		var spots := room.get_node_or_null(^"InteriorSlots/GardenSlots")
		if spots == null or spots.get_child_count() < 4:
			_check(false, "%s has places for gardens" % name_of)
			continue
		var gardens := room.get_children().filter(func(n: Node) -> bool: return n is BreakableProp)
		_check(gardens.size() >= PlantExperiments.FEWEST and gardens.size() <= PlantExperiments.MOST, "%s grows %d experiments" % [name_of, gardens.size()])
		for garden: Node in gardens:
			garden.free()
		_check(await _spots_are_clear(room, spots), "  every place is on solid floor and in nobody's way")
	run.queue_free()
	await _frames(2)


func _spots_are_clear(room: Node3D, spots: Node) -> bool:
	await _frames(1)
	var space := room.get_world_3d().direct_space_state
	var fine := true
	for spot: Marker3D in spots.get_children():
		var at := spot.global_position
		var query := PhysicsShapeQueryParameters3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.8, 0.9, 0.9)
		query.shape = box
		query.collision_mask = 1
		query.transform = Transform3D(spot.global_basis, at + Vector3.UP * 0.7)
		var floor_ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN * 0.4, 1)
		if not space.intersect_shape(query, 1).is_empty() or space.intersect_ray(floor_ray).is_empty():
			print("    blocked: ", spot.name)
			fine = false
		for other: Node3D in room.get_node(^"InteriorSlots/EnemySpawns").get_children() + [room.get_node(^"InteriorSlots/EntryPoint")]:
			if other.global_position.distance_to(at) < 1.9:
				print("    too close to ", other.name, ": ", spot.name)
				fine = false
		for door: Node3D in room.get_node(^"Doors").find_children("*_Marker", "Marker3D", false, false):
			if door.global_position.distance_to(at) < 2.5:
				print("    blocks a door: ", spot.name)
				fine = false
	return fine
