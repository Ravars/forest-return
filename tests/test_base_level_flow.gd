extends SceneTree
## Headless integration test verifying:
## 1. Base Level Hub loads cleanly with PlayerTank, GameUI, and SubterraneanExit (collision_mask = 2).
## 2. Walking PlayerTank into SubterraneanExit triggers transition to Floor 1 (floor1_run.tscn).
## 3. Dying in Floor 1 shows ReabsorbedSummaryScreen and returning to tree routes to base_level.tscn.
## 4. Main Menu loads cleanly with BtnPlayBase pointing to base_level.tscn.

const BASE_LEVEL_SCENE := preload("res://scenes/rooms/base_level.tscn")
const FLOOR1_RUN_SCENE := preload("res://scenes/rooms/floor1_run.tscn")
const MAIN_MENU_SCENE := preload("res://scenes/temp_playtest/playtest_main_menu.tscn")

var _failed: bool = false
var _triggered_exit_path: String = ""
var _requested_respawn_path: String = ""


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAILED: %s" % msg)
		print("FAIL: %s" % msg)
		_failed = true
	else:
		print("PASS: %s" % msg)


func _step_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _initialize() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	# 1. Verify Base Level Hub & Exit trigger to Floor 1.
	var base_hub: Node3D = BASE_LEVEL_SCENE.instantiate()
	root.add_child(base_hub)
	await process_frame
	await _step_physics(4)

	var player := base_hub.get_node_or_null("PlayerTank") as PlayerTank
	var exit_area := base_hub.get_node_or_null("SubterraneanExit") as BaseLevelExit
	var game_ui := base_hub.get_node_or_null("GameUI") as GameUIController

	_assert(player != null, "BaseLevel has PlayerTank")
	_assert(exit_area != null, "BaseLevel has SubterraneanExit (BaseLevelExit)")
	_assert(game_ui != null, "BaseLevel has GameUI")
	_assert(exit_area.collision_mask == 2, "SubterraneanExit listens on Player physics layer (mask=2)")
	_assert(exit_area.next_scene_path == "res://scenes/rooms/floor1_run.tscn", "SubterraneanExit targets floor1_run.tscn")

	exit_area.auto_change_scene = false
	exit_area.exit_triggered.connect(func(path: String) -> void: _triggered_exit_path = path)

	# Move player into the exit portal area and step physics.
	player.global_position = exit_area.global_position
	await _step_physics(6)
	_assert(_triggered_exit_path == "res://scenes/rooms/floor1_run.tscn", "Entering SubterraneanExit triggers transition to Floor 1")

	base_hub.queue_free()
	await process_frame

	# 2. Verify dying in Floor 1 respawns to base_level.tscn via GameUIController.
	var run_root: Node3D = FLOOR1_RUN_SCENE.instantiate()
	root.add_child(run_root)
	await process_frame
	await _step_physics(4)

	var run_ui := run_root.get_node_or_null("GameUI") as GameUIController
	var run_player := get_first_node_in_group(&"player") as PlayerTank
	_assert(run_ui != null, "Floor1Run has GameUI")
	_assert(run_player != null, "Floor1Run has PlayerTank")
	_assert(run_ui.return_to_tree_scene_path == "res://scenes/rooms/base_level.tscn", "GameUIController return_to_tree_scene_path defaults to base_level.tscn")

	run_ui.reload_on_return_to_tree = false
	run_ui.return_to_tree_requested.connect(func(path: String) -> void: _requested_respawn_path = path)

	var lethal := HitData.new()
	lethal.damage = 9999.0
	run_player.health.apply_damage(lethal)
	await process_frame
	await process_frame

	_assert(run_ui.death_screen.visible, "ReabsorbedSummaryScreen opens when player dies in Floor 1")
	run_ui.death_screen.return_to_tree_pressed.emit()
	await process_frame
	_assert(_requested_respawn_path == "res://scenes/rooms/base_level.tscn", "Return to Tree routes player to base_level.tscn")

	run_root.queue_free()
	await process_frame

	# 3. Verify Main Menu has Base Hub entry button.
	var menu: PlaytestMainMenu = MAIN_MENU_SCENE.instantiate()
	root.add_child(menu)
	await process_frame
	var btn_base := menu.get_node_or_null("Margin/VBox/ContentRow/ActionsPanel/Margin/VBox/BtnPlayBase") as Button
	_assert(btn_base != null, "PlaytestMainMenu has BtnPlayBase button")
	_assert(PlaytestMainMenu.BASE_HUB_SCENE == "res://scenes/rooms/base_level.tscn", "PlaytestMainMenu BASE_HUB_SCENE points to base_level.tscn")

	menu.queue_free()
	await process_frame

	if _failed:
		print("BASE LEVEL FLOW TEST FAILED")
		quit(1)
	else:
		print("ALL BASE LEVEL FLOW TESTS PASSED")
		quit(0)
