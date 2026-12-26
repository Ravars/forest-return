extends SceneTree
## Verifies the in-game PerformanceMonitorOverlay:
## - F9 cycles OFF -> FULL -> MINIMAL -> OFF
## - FULL mode displays FPS, CPU, GPU, rolling graphs & telemetry breakdown
## - MINIMAL mode displays ONLY FPS & CPU (no graphs or extra data)
## - OFF mode disables processing for zero overhead
## - GameSettings persists perf_monitor_mode cleanly
## - DevToolsOverlay & SettingsPanel buttons cycle modes and update labels

var _failed := 0


func _init() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var orig_path := GameSettings.path
	GameSettings.path = "user://test_perf_monitor_settings.cfg"
	GameSettings.set_perf_monitor_mode(0, true)

	await _test_f9_cycle_and_modes()
	await _test_settings_persistence()
	await _test_fps_unlock_settings()
	await _test_devtools_and_settings_buttons()

	# Clean up temp settings file
	if FileAccess.file_exists(GameSettings.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.path))
	GameSettings.path = orig_path
	GameSettings.perf_monitor_mode = 0

	if _failed > 0:
		push_error("test_performance_monitor: %d check(s) failed" % _failed)
		quit(1)
	else:
		print("test_performance_monitor: all checks passed")
		quit(0)


func _test_f9_cycle_and_modes() -> void:
	var mon := PerformanceMonitorOverlay.new()
	root.add_child(mon)
	await _frames(2)

	var full_panel := mon.get_node(^"Root/FullPanel") as Control
	var min_panel := mon.get_node(^"Root/MinimalPanel") as Control

	_check(mon.get_mode() == PerformanceMonitorOverlay.Mode.OFF, "Starts in OFF mode")
	_check(not full_panel.visible and not min_panel.visible, "Both panels hidden in OFF mode")
	_check(not mon.is_processing(), "Processing disabled in OFF mode")

	var modes_seen: Array[int] = []
	mon.mode_changed.connect(func(m: int) -> void: modes_seen.append(m))

	# Press F9 -> FULL
	_send_f9(mon)
	await _frames(4)
	_check(mon.get_mode() == PerformanceMonitorOverlay.Mode.FULL, "1st F9 press enables FULL mode")
	_check(full_panel.visible and not min_panel.visible, "FULL mode shows FullPanel and hides MinimalPanel")
	_check(mon.is_processing(), "Processing enabled in FULL mode")
	_check(full_panel.has_node(^"Column/FpsGraph") and full_panel.has_node(^"Column/TimeGraph"), "FULL mode contains FPS and Frame Time graphs")
	_check(full_panel.has_node(^"Column/KPIs") and full_panel.has_node(^"Column/Details"), "FULL mode contains KPI cards and detail breakdown")

	var snap := mon.get_snapshot()
	_check(snap["fps"] >= 0.0 and snap["frame_ms"] > 0.0, "Snapshot captures valid FPS and frame time")
	_check(snap["cpu_pct"] >= 0.0 and snap["cpu_pct"] <= 100.0, "Snapshot CPU% is within [0, 100]")
	_check(snap["node_count"] > 0, "Snapshot captures active node count")

	# Press F9 again -> MINIMAL
	_send_f9(mon)
	await _frames(3)
	_check(mon.get_mode() == PerformanceMonitorOverlay.Mode.MINIMAL, "2nd F9 press enables MINIMAL mode")
	_check(min_panel.visible and not full_panel.visible, "MINIMAL mode shows MinimalPanel and hides FullPanel")
	var row := min_panel.get_node(^"Row")
	_check(row.get_child_count() == 3, "MINIMAL mode contains only FPS, separator, and CPU (no graphs or extra data)")
	var fps_text := (row.get_child(0) as Label).text
	var cpu_text := (row.get_child(2) as Label).text
	_check(fps_text.begins_with("FPS ") and cpu_text.begins_with("CPU "), "MINIMAL mode renders FPS and CPU text (%s | %s)" % [fps_text, cpu_text])

	# Press F9 a third time -> OFF
	_send_f9(mon)
	await _frames(2)
	_check(mon.get_mode() == PerformanceMonitorOverlay.Mode.OFF, "3rd F9 press returns to OFF mode")
	_check(not full_panel.visible and not min_panel.visible, "Both panels hidden again in OFF mode")
	_check(not mon.is_processing(), "Processing disabled again in OFF mode")
	_check(modes_seen == [1, 2, 0], "mode_changed emitted [FULL, MINIMAL, OFF] in order")

	mon.queue_free()
	await _frames(2)


func _test_settings_persistence() -> void:
	GameSettings.set_perf_monitor_mode(PerformanceMonitorOverlay.Mode.MINIMAL, true)
	GameSettings._loaded = false
	GameSettings.perf_monitor_mode = 0
	GameSettings.load_once()
	_check(GameSettings.perf_monitor_mode == PerformanceMonitorOverlay.Mode.MINIMAL, "GameSettings persists perf_monitor_mode across reloads")
	GameSettings.set_perf_monitor_mode(0, true)


func _test_fps_unlock_settings() -> void:
	GameSettings.set_vsync(false, true)
	GameSettings.set_max_fps(144, true)
	_check(Engine.max_fps == 144, "set_max_fps applies Engine.max_fps")
	GameSettings._loaded = false
	GameSettings.vsync = true
	GameSettings.max_fps = 60
	GameSettings.load_once()
	_check(not GameSettings.vsync and GameSettings.max_fps == 144 and Engine.max_fps == 144, "GameSettings persists vsync and max_fps across reloads")

	var sp := (load("res://scenes/ui/screens/settings_panel.tscn") as PackedScene).instantiate() as SettingsPanel
	root.add_child(sp)
	await _frames(2)
	var btn_fps := sp.get_node_or_null(^"Column/Switches/MaxFPS") as Button
	_check(btn_fps != null and "144 FPS" in btn_fps.text, "SettingsPanel shows MaxFPS button with current limit")
	btn_fps.pressed.emit()
	await _frames(1)
	_check(GameSettings.max_fps == 240 and "240 FPS" in btn_fps.text, "Clicking MaxFPS advances 144 -> 240 FPS")
	btn_fps.pressed.emit()
	await _frames(1)
	_check(GameSettings.max_fps == 0 and Engine.max_fps == 0 and "Unlimited" in btn_fps.text, "Clicking MaxFPS again unlocks to Unlimited (0)")
	sp.queue_free()
	await _frames(2)
	GameSettings.set_vsync(true, true)
	GameSettings.set_max_fps(0, true)


func _test_devtools_and_settings_buttons() -> void:
	var perf := root.get_node_or_null("PerformanceDirector")
	_check(perf != null and perf.has_method(&"get_perf_monitor"), "PerformanceDirector autoload exposes get_perf_monitor()")
	var mon: PerformanceMonitorOverlay = perf.call(&"get_perf_monitor")
	_check(mon != null, "PerformanceDirector creates PerformanceMonitorOverlay")
	mon.set_mode(PerformanceMonitorOverlay.Mode.OFF, false)

	var dt := (load("res://scenes/ui/dev_tools_overlay.tscn") as PackedScene).instantiate() as DevToolsOverlay
	root.add_child(dt)
	await _frames(2)
	var btn_dt := dt.get_node_or_null(^"Root/Panel/Margin/VBox/Buttons/BtnPerfMonitor") as Button
	_check(btn_dt != null and "Off" in btn_dt.text, "DevToolsOverlay adds BtnPerfMonitor starting at Off")
	btn_dt.pressed.emit()
	await _frames(1)
	_check(mon.get_mode() == PerformanceMonitorOverlay.Mode.FULL and "Full" in btn_dt.text, "Clicking DevTools BtnPerfMonitor switches to Full")
	btn_dt.pressed.emit()
	await _frames(1)
	_check(mon.get_mode() == PerformanceMonitorOverlay.Mode.MINIMAL and "Minimal" in btn_dt.text, "Clicking DevTools BtnPerfMonitor again switches to Minimal")
	dt.queue_free()

	var sp := (load("res://scenes/ui/screens/settings_panel.tscn") as PackedScene).instantiate() as SettingsPanel
	root.add_child(sp)
	await _frames(2)
	var btn_sp := sp.get_node_or_null(^"Column/Switches/PerfMonitor") as Button
	_check(btn_sp != null and "Minimal" in btn_sp.text, "SettingsPanel adds PerfMonitor button synced to current mode")
	btn_sp.pressed.emit()
	await _frames(1)
	_check(mon.get_mode() == PerformanceMonitorOverlay.Mode.OFF and "Off" in btn_sp.text, "Clicking SettingsPanel PerfMonitor cycles back to Off")
	sp.queue_free()
	await _frames(2)


func _send_f9(mon: PerformanceMonitorOverlay) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_F9
	ev.pressed = true
	ev.echo = false
	mon._unhandled_key_input(ev)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  PASS: " + msg)
	else:
		_failed += 1
		push_error("  FAIL: " + msg)
