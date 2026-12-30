extends SceneTree
## Automated verification for tools/room_builder.py (Stage 1 Ground-Only & Stage 2 Full)
## and RoomRunManager.load_preview_room().

const FLOOR1_RUN_SCENE := preload("res://scenes/rooms/floor1_run.tscn")
const RoomTrapsScript := preload("res://scripts/environment/room_traps.gd")
const GROUND_PATH := "res://scenes/rooms/floor1/_test_room_builder_ground.tscn"
const FULL_PATH := "res://scenes/rooms/floor1/_test_room_builder_full.tscn"
const HOLE_BP_PATH := "res://tools/room_sketcher/blueprints/_test_hole.room.json"
const HOLE_FULL_PATH := "res://scenes/rooms/floor1/_test_room_builder_hole.tscn"
const BLUEPRINT_REL := "tools/room_sketcher/blueprints/sample_courtyard.room.json"

var _passed := 0
var _failed := 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("      [PASS] %s" % msg)
	else:
		_failed += 1
		push_error("      [FAIL] %s" % msg)


func _run_builder(stage: String, out_res_path: String) -> int:
	var project_dir := ProjectSettings.globalize_path("res://")
	var script_abs := project_dir.path_join("tools/room_builder.py")
	var bp_abs := project_dir.path_join(BLUEPRINT_REL)
	var out_abs := ProjectSettings.globalize_path(out_res_path)
	var out: Array = []
	var code := OS.execute("python", [script_abs, bp_abs, "--stage", stage, "--output", out_abs], out, true)
	if code != 0:
		push_error("room_builder.py failed (%d): %s" % [code, "\n".join(out)])
	return code


func _cleanup_temp_scenes() -> void:
	for res_path in [GROUND_PATH, FULL_PATH, HOLE_BP_PATH, HOLE_FULL_PATH]:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			DirAccess.remove_absolute(abs_path)


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	print("=== ROOM BUILDER & PREVIEW TESTS ===")

	# 1. Generate Stage 1 (ground only) & Stage 2 (full with walls + doors)
	_assert(_run_builder("ground", GROUND_PATH) == 0, "room_builder.py --stage ground exits 0")
	_assert(_run_builder("full", FULL_PATH) == 0, "room_builder.py --stage full exits 0")

	# 2. Verify Stage 1 (ground only) scene structure
	var ground_packed := ResourceLoader.load(GROUND_PATH, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	_assert(ground_packed != null, "Stage 1 ground-only .tscn loads cleanly as PackedScene")
	if ground_packed != null:
		var ground_inst := ground_packed.instantiate() as Node3D
		_assert(ground_inst != null, "Stage 1 room instantiates as Node3D")
		var floor_meshes := ground_inst.get_node_or_null(^"FloorMeshes")
		var floor_body := ground_inst.get_node_or_null(^"Collision/FloorBody")
		var walls := ground_inst.get_node_or_null(^"Walls")
		var wall_body := ground_inst.get_node_or_null(^"Collision/WallBody")
		var entry := ground_inst.get_node_or_null(^"InteriorSlots/EntryPoint")
		_assert(floor_meshes != null and floor_meshes.get_child_count() > 0, "Stage 1 has merged FloorMeshes slabs")
		_assert(floor_body != null and floor_body.get_child_count() > 0, "Stage 1 has FloorBody collision shapes")
		_assert(walls != null and walls.get_child_count() == 0, "Stage 1 has 0 walls (ground only)")
		_assert(wall_body != null and wall_body.get_child_count() == 0, "Stage 1 has 0 wall collisions")
		_assert(entry != null, "Stage 1 has EntryPoint Marker3D")
		ground_inst.free()

	# 3. Verify Stage 2 (full) scene structure
	var full_packed := ResourceLoader.load(FULL_PATH, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	_assert(full_packed != null, "Stage 2 full .tscn loads cleanly as PackedScene")
	if full_packed != null:
		var full_inst := full_packed.instantiate() as Node3D
		var walls2 := full_inst.get_node_or_null(^"Walls")
		var wall_body2 := full_inst.get_node_or_null(^"Collision/WallBody")
		var doors := full_inst.get_node_or_null(^"Doors")
		var spawns := full_inst.get_node_or_null(^"InteriorSlots/EnemySpawns")
		var cover := full_inst.get_node_or_null(^"Collision/CoverBody")
		_assert(walls2 != null and walls2.get_child_count() > 10, "Stage 2 generated perimeter walls and low curbs")
		_assert(wall_body2 != null and wall_body2.get_child_count() > 10, "Stage 2 generated wall collisions")
		_assert(doors != null and doors.get_node_or_null(^"ExitDoor_A_Marker") != null, "Stage 2 placed ExitDoor_A_Marker")
		_assert(doors != null and doors.get_node_or_null(^"Gate_ExitDoor_A") != null, "Stage 2 placed Gate_ExitDoor_A")
		_assert(spawns != null and spawns.get_child_count() > 0, "Stage 2 placed EnemySpawn markers")
		_assert(cover != null and cover.get_child_count() >= 2, "Stage 2 placed CoverBody pillar collisions")
		full_inst.free()

	# 4. Verify RoomRunManager.load_preview_room() loads Stage 1 safely with 0 enemies
	var mgr := FLOOR1_RUN_SCENE.instantiate() as RoomRunManager
	mgr.auto_start_on_ready = false
	root.add_child(mgr)
	await process_frame
	await process_frame
	mgr.load_preview_room(ground_packed, false)
	await process_frame
	await process_frame
	_assert(mgr.current_room_instance != null, "RoomRunManager.load_preview_room instantiated ground-only room")
	_assert(mgr.active_enemies.is_empty(), "Safe preview mode spawns 0 enemies")
	_assert(mgr.player != null, "Player is present in preview room")
	if mgr.player != null:
		var ep := mgr.current_room_instance.get_node_or_null(^"InteriorSlots/EntryPoint") as Node3D
		if ep != null:
			_assert(mgr.player.global_position.distance_to(ep.global_position) < 1.0, "Player spawned at EntryPoint of ground-only room")
	mgr.queue_free()
	await process_frame

	# 5. Verify Open Hole ('H') suppresses visual walls around the hole while adding HoleCol_* collision
	var hole_bp_abs := ProjectSettings.globalize_path(HOLE_BP_PATH)
	var f := FileAccess.open(hole_bp_abs, FileAccess.WRITE)
	f.store_string('{"name":"_test_hole","floor":1,"tile_size":4.0,"grid":["#D#","TH#","#E#"]}')
	f.close()
	var project_dir := ProjectSettings.globalize_path("res://")
	var hole_out: Array = []
	var hole_code := OS.execute("python", [
		project_dir.path_join("tools/room_builder.py"),
		hole_bp_abs,
		"--stage", "full",
		"--output", ProjectSettings.globalize_path(HOLE_FULL_PATH),
	], hole_out, true)
	_assert(hole_code == 0, "room_builder.py builds Open Hole ('H') room cleanly")
	var hole_packed := ResourceLoader.load(HOLE_FULL_PATH, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	_assert(hole_packed != null, "Open Hole .tscn loads cleanly")
	if hole_packed != null:
		var hole_inst := hole_packed.instantiate() as Node3D
		var hwalls := hole_inst.get_node_or_null(^"Walls")
		var hwall_body := hole_inst.get_node_or_null(^"Collision/WallBody")
		# 3x3 ring around center H: 12 outer edges (1 is Door D -> 3 door nodes, 11 outer walls/curbs = 14 Wall children).
		# Crucially, NO wall should be generated on the 4 interior edges facing (1, 1) 'H':
		_assert(hwalls.get_node_or_null(^"Curb_S_1_0") == null, "No South curb generated into center Open Hole")
		_assert(hwalls.get_node_or_null(^"Wall_N_1_2") == null, "No North wall generated into center Open Hole")
		_assert(hwalls.get_node_or_null(^"Curb_E_0_1") == null, "No East curb generated into center Open Hole")
		_assert(hwalls.get_node_or_null(^"Wall_W_2_1") == null, "No West wall generated into center Open Hole")
		_assert(hwall_body.get_node_or_null(^"HoleCol_1_1") == null, "The hole is no wall")
		var hole_body := hole_inst.get_node_or_null(^"Collision/HoleBody") as StaticBody3D
		_assert(hole_body != null and hole_body.get_node_or_null(^"HoleCol_1_1") != null, "Invisible HoleCol_1_1 added in HoleBody to prevent falling")
		_assert(hole_body != null and hole_body.collision_layer == EnemyBase.HOLE_LAYER, "Holes stop bodies only: hooks and shots pass over")
		var trap_slots := hole_inst.get_node_or_null(^"InteriorSlots/TrapSlots")
		_assert(trap_slots != null and trap_slots.get_child_count() == 1, "Trap tile ('T') placed TrapSlot_01 under InteriorSlots/TrapSlots")
		root.add_child(hole_inst)
		var spawned_traps: Array[Node3D] = RoomTrapsScript.fill(hole_inst, "FL-01")
		_assert(spawned_traps.size() == 1, "RoomTraps.fill() spawned 1 random trap at TrapSlot_01")
		if spawned_traps.size() == 1:
			var marker := trap_slots.get_child(0) as Node3D
			_assert(spawned_traps[0].global_position.distance_to(marker.global_position) < 0.05, "Spawned random trap matches TrapSlot_01 position")
		hole_inst.queue_free()
		await process_frame

	_cleanup_temp_scenes()

	if _failed == 0:
		print("=== ALL ROOM BUILDER TESTS PASSED (%d checks) ===" % _passed)
		quit(0)
	else:
		print("=== ROOM BUILDER TESTS FAILED (%d failed, %d passed) ===" % [_failed, _passed])
		quit(1)
