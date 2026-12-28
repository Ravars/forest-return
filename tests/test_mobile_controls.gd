extends SceneTree
## Headless verification test for Android-only Mobile Controls.

const GAME_UI_SCENE := preload("res://scenes/ui/game_ui.tscn")
const PLAYER_SCENE := preload("res://scenes/player/tank/player_tank.tscn")

var _failed: bool = false
var _play_again_target: String = ""
var _main_menu_target: String = ""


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
	# 1. Verify third-party license & assets exist in dedicated third_party folder.
	_assert(
		FileAccess.file_exists("res://assets/third_party/kenney_mobile_controls/License.txt"),
		"Third-party License.txt exists in assets/third_party/kenney_mobile_controls/"
	)
	_assert(
		ResourceLoader.exists("res://assets/third_party/kenney_mobile_controls/sprites/joystick_circle_pad_a.png"),
		"Joystick pad texture exists"
	)
	_assert(
		ResourceLoader.exists("res://assets/third_party/kenney_mobile_controls/sprites/button_circle.png"),
		"Action button texture exists"
	)

	# 2. Build a minimal arena with floor, camera, PlayerTank, and GameUI.
	var world := Node3D.new()
	world.name = "MobileControlsTestWorld"
	root.add_child(world)

	var floor_body := StaticBody3D.new()
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(40.0, 1.0, 40.0)
	floor_col.shape = floor_box
	floor_body.add_child(floor_col)
	floor_body.position = Vector3(0.0, -0.5, 0.0)
	world.add_child(floor_body)

	var cam := Camera3D.new()
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 12.0, 10.0), Vector3.ZERO, Vector3.UP)
	cam.current = true

	var player: PlayerTank = PLAYER_SCENE.instantiate()
	player.position = Vector3.ZERO
	world.add_child(player)

	var game_ui: GameUIController = GAME_UI_SCENE.instantiate()
	game_ui.reload_on_return_to_tree = false
	world.add_child(game_ui)

	await process_frame
	await process_frame
	await _step_physics(4)

	var mobile: MobileControlsOverlay = game_ui.mobile_controls
	_assert(mobile != null, "GameUIController has MobileControlsOverlay child")

	# 3. Verify Android-only visibility gate on desktop/headless (non-Android).
	if not OS.has_feature("android"):
		_assert(not mobile.visible, "MobileControlsOverlay is hidden on non-Android platforms")
		_assert(not player.input_controller.touch_controls_active, "touch_controls_active is false when overlay is hidden")

	# 4. Simulate Android visibility via set_forced_visible(true).
	mobile.set_forced_visible(true)
	await process_frame
	_assert(mobile.visible, "MobileControlsOverlay becomes visible when forced (simulating Android)")
	_assert(player.input_controller.touch_controls_active, "touch_controls_active is true when overlay is visible")

	# 5. Test VirtualJoystick analog movement.
	var start_pos := player.global_position
	mobile.joystick.set_virtual_drag(Vector2(1.0, 0.0))
	await _step_physics(15)
	var moved_dist := player.global_position.distance_to(start_pos)
	_assert(moved_dist > 0.3, "VirtualJoystick drag moves PlayerTank (moved %.2fm)" % moved_dist)
	mobile.joystick.reset_stick()
	await _step_physics(8)
	_assert(mobile.joystick.output_vector == Vector2.ZERO, "VirtualJoystick resets output_vector to ZERO")

	# 6. Test Light Attack button tap.
	mobile.btn_attack.simulate_press()
	await _step_physics(3)
	mobile.btn_attack.simulate_release()
	_assert(
		player.state_machine.get_current_state_name() == &"Combo_Attack",
		"BtnAttack triggers Combo_Attack (state=%s)" % String(player.state_machine.get_current_state_name())
	)
	await _step_physics(45)

	# 7. Test Heavy Hold & Release button.
	mobile.btn_heavy.simulate_press()
	await _step_physics(12)
	_assert(
		player.state_machine.get_current_state_name() == &"Heavy_Charge",
		"Holding BtnHeavy enters Heavy_Charge (state=%s)" % String(player.state_machine.get_current_state_name())
	)
	mobile.btn_heavy.simulate_release()
	await _step_physics(3)
	_assert(
		player.state_machine.get_current_state_name() == &"Heavy_ReleaseSlam",
		"Releasing BtnHeavy transitions to Heavy_ReleaseSlam (state=%s)" % String(player.state_machine.get_current_state_name())
	)
	await _step_physics(55)

	# 8. Test Dash button tap.
	mobile.btn_dash.simulate_press()
	await _step_physics(3)
	mobile.btn_dash.simulate_release()
	_assert(
		player.state_machine.get_current_state_name() == &"Dash_RootStep",
		"BtnDash triggers Dash_RootStep (state=%s)" % String(player.state_machine.get_current_state_name())
	)
	await _step_physics(30)

	# 9. Test Special button tap.
	mobile.btn_special.simulate_press()
	await _step_physics(3)
	mobile.btn_special.simulate_release()
	_assert(
		player.state_machine.get_current_state_name() == &"Special_RootSlam",
		"BtnSpecial triggers Special_RootSlam (state=%s)" % String(player.state_machine.get_current_state_name())
	)
	await _step_physics(55)

	# 10. Test Android Dev Console toggle button (always accessible above UI).
	var boot := root.get_node_or_null("DevBoot")
	_assert(boot != null and boot.console != null, "DevBoot provides DevConsole")
	var dev_console: Node = boot.console
	_assert(not dev_console.is_open, "DevConsole starts closed")
	if not OS.has_feature("android"):
		_assert(not dev_console.mobile_dev_button.visible, "DevConsole mobile toggle button hidden on non-Android")
	dev_console.set_mobile_toggle_forced(true)
	await process_frame
	_assert(dev_console.mobile_dev_button.visible, "DevConsole mobile toggle button visible when forced (simulating Android)")
	dev_console.mobile_dev_button.pressed.emit()
	await process_frame
	_assert(dev_console.is_open and dev_console.current_page == &"points", "DevConsole mobile toggle button opens Points page")
	dev_console.mobile_dev_button.pressed.emit()
	await process_frame
	_assert(not dev_console.is_open, "DevConsole mobile toggle button closes on second tap")

	# 11. Test player death suppresses combat controls, shows Play Again / Base / Main Menu buttons, and keeps DEV button accessible.
	game_ui.play_again_requested.connect(func(p: String) -> void: _play_again_target = p)
	game_ui.main_menu_requested.connect(func(p: String) -> void: _main_menu_target = p)

	var lethal := HitData.new()
	lethal.damage = 9999.0
	player.health.apply_damage(lethal)
	await process_frame
	await process_frame
	_assert(game_ui.death_screen.visible, "Death screen opens on player death")
	_assert(not mobile.visible, "MobileControlsOverlay hides automatically when player dies")
	_assert(dev_console.mobile_dev_button.visible, "DevConsole mobile button remains accessible even when dead")
	dev_console.set_mobile_toggle_forced(false)

	game_ui.death_screen.btn_play_again.pressed.emit()
	game_ui.death_screen.btn_main_menu.pressed.emit()
	await process_frame
	_assert(_play_again_target == "res://scenes/rooms/floor1_run.tscn", "Death screen Play Again button targets floor1_run.tscn")
	_assert(_main_menu_target == "res://scenes/temp_playtest/playtest_main_menu.tscn", "Death screen Main Menu button targets playtest_main_menu.tscn")

	world.queue_free()
	await process_frame

	if _failed:
		print("MOBILE CONTROLS TEST SUITE FAILED")
		quit(1)
	else:
		print("ALL MOBILE CONTROLS TESTS PASSED")
		quit(0)
