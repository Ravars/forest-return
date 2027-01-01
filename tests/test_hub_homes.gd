extends SceneTree
## Run: godot --headless --path . --script tests/test_hub_homes.gd
## The rats' quarter: gates that open with the story, homes that light up once their rat is there, and room to walk.

const PLAYER_RADIUS := 0.45

var _failed: int = 0
var _hub: Node = null


func _initialize() -> void:
	HubGarden.path = "user://test_homes_garden.cfg"
	StoryState.path = "user://test_homes_story.cfg"
	_clean()
	_run.call_deferred()


func _clean() -> void:
	for file in [HubGarden.path, StoryState.path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))


func _check(ok: bool, what: String) -> void:
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])
	_failed += 0 if ok else 1


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _home(rat: StringName) -> HubHome:
	for home: HubHome in get_nodes_in_group(&"hub_homes"):
		if home.rat_name == rat:
			return home
	return null


func _shines(rat: StringName) -> bool:
	var home := _home(rat)
	var parts := home.find_children("Glow*", "MeshInstance3D", true, false)
	return home.is_lit and not parts.is_empty() and parts.all(func(part: Node3D) -> bool: return part.visible)


func _is_dark(rat: StringName) -> bool:
	var home := _home(rat)
	return not home.is_lit and home.find_children("Glow*", "MeshInstance3D", true, false).all(func(part: Node3D) -> bool: return not part.visible)


## True when a player fits everywhere along the way.
func _can_walk(points: Array[Vector3]) -> bool:
	var body := SphereShape3D.new()
	body.radius = PLAYER_RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 1
	var space := (_hub as Node3D).get_world_3d().direct_space_state if _hub is Node3D else root.get_world_3d().direct_space_state
	for i in points.size() - 1:
		var steps := ceili(points[i].distance_to(points[i + 1]) / 0.3)
		for step in steps + 1:
			query.transform.origin = points[i].lerp(points[i + 1], float(step) / steps) + Vector3.UP * 0.9
			var met := space.intersect_shape(query, 1)
			if not met.is_empty():
				print("    in the way at ", query.transform.origin, ": ", (met[0]["collider"] as Node).get_path())
				return false
	return true


func _run() -> void:
	for beat in StoryCatalog.all():
		StoryState.mark_told(beat.id)
	HubGarden.load_once()
	for id in [&"spill", &"lantern_row", &"old_dock"]:
		HubGarden._cleared[String(id)] = true
	change_scene_to_file("res://scenes/rooms/base_level.tscn")
	await _wait(1.0)
	_hub = current_scene
	var life := _hub.get_node("HubLife") as HubLife
	var gates := get_nodes_in_group(&"hub_doors")
	var inside: Array[Vector3] = [Vector3(0, 0, 17), Vector3(0, 0, 23.5)]
	_check(gates.size() == 3 and gates.all(func(gate: HubDoor) -> bool: return not gate.is_open()), "Three gates, all shut")
	_check(not _can_walk(inside), "Nobody gets through the shut gate")
	for rat: StringName in [&"Elder", &"Pup", &"Blacksmith", &"Trader", &"Shaman", &"Sentinel"]:
		_check(_is_dark(rat), "%s is away: a dark home" % rat)
	_check(_shines(&"Seamstress"), "The Seamstress moved in with Lantern Row")
	life.rat_door.open_door()
	await _wait(2.2)
	_check(gates.all(func(gate: HubDoor) -> bool: return gate.is_open() and absf(absf(gate._leaves[0].rotation.y) - HubDoor.OPEN_ANGLE) < 0.01), "The gates swing open")
	_check(_shines(&"Elder") and _is_dark(&"Blacksmith"), "The Elder's home lights up, the smithy waits")
	for fact in [StoryState.RAT_PUP_RESCUED, StoryState.RAT_BLACKSMITH_RESCUED, StoryState.RAT_TRADER_HOME, StoryState.RAT_SHAMAN_RESCUED, StoryState.RAT_SENTINEL_RESCUED]:
		StoryState.record(fact)
	life.refresh_pup_and_pedestals()
	_check(get_nodes_in_group(&"hub_homes").all(func(home: HubHome) -> bool: return _shines(home.rat_name)), "Everybody home: every window shines")
	await _wait(0.3)
	_check(_can_walk(inside), "From the Spill into the village")
	var ways: Dictionary = {
		"West to east around the hearth": [Vector3(-13.5, 0, 26), Vector3(-5, 0, 27.6), Vector3(-2.6, 0, 26), Vector3(2.6, 0, 26), Vector3(5, 0, 27.6), Vector3(16, 0, 26)],
		"Along Lantern Row to the dock": [Vector3(16, 0, 26), Vector3(18.5, 0, 25.6), Vector3(22, 0, 23.4), Vector3(26, 0, 21.2), Vector3(32, 0, 20)],
		"To the Trader": [Vector3(22, 0, 23.8), Vector3(23.2, 0, 28)],
	}
	for what: String in ways:
		var points: Array[Vector3] = []
		points.assign(ways[what])
		_check(_can_walk(points), what)
	_clean()
	print("=== ALL PASSED ===" if _failed == 0 else "=== %d FAILED ===" % _failed)
	quit(_failed)
