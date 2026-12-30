class_name GameSettings
extends RefCounted
## The player's settings, kept in user://settings.cfg. load_once() applies them when the first screen opens.

const MUSIC := &"music"
const SOUND := &"sound"
const BUSES := {MUSIC: [&"Music"], SOUND: [&"SFX", &"UI", &"Voice", &"Ambience"]}

const LEGACY_MOBILE_CONFIG_PATH := "user://temp_config.cfg"
const FPS_LIMITS: Array[int] = [60, 120, 144, 240, 0]

## Tests point this elsewhere, so they never touch the real settings.
static var path := "user://settings.cfg"
static var volumes := {MUSIC: 1.0, SOUND: 1.0}
static var fullscreen: bool = false
static var vsync: bool = true
static var max_fps: int = 0
static var screen_shake: bool = true
## Rooms are seen from the corner. Off: straight from the south, as before.
static var diagonal_camera: bool = true
static var mobile_controls_scale: float = 1.0
static var perf_monitor_mode: int = 0
static var _loaded: bool = false
static var _mixed: Dictionary = {} # bus -> the level the sound mix gave it


static func load_once() -> void:
	if _loaded:
		return
	_loaded = true
	for kind: StringName in BUSES:
		for bus: StringName in BUSES[kind]:
			var index := AudioServer.get_bus_index(bus)
			if index >= 0:
				_mixed[bus] = AudioServer.get_bus_volume_db(index)
	var file := ConfigFile.new()
	if file.load(path) == OK:
		for kind: StringName in volumes:
			volumes[kind] = clampf(float(file.get_value("audio", kind, 1.0)), 0.0, 1.0)
			_apply_volume(kind)
		screen_shake = bool(file.get_value("video", "screen_shake", true))
		diagonal_camera = bool(file.get_value("video", "diagonal_camera", true))
		perf_monitor_mode = clampi(int(file.get_value("video", "perf_monitor_mode", 0)), 0, 2)
		set_vsync(bool(file.get_value("video", "vsync", true)), false)
		set_max_fps(int(file.get_value("video", "max_fps", 0)), false)
		if can_go_fullscreen() and bool(file.get_value("video", "fullscreen", false)):
			set_fullscreen(true, false)
		if file.has_section_key("mobile_controls", "button_scale"):
			mobile_controls_scale = float(file.get_value("mobile_controls", "button_scale", 1.0))
			return
	# One-time migration from legacy user://temp_config.cfg if present.
	var legacy := ConfigFile.new()
	if legacy.load(LEGACY_MOBILE_CONFIG_PATH) == OK and legacy.has_section_key("mobile_controls", "button_scale"):
		mobile_controls_scale = float(legacy.get_value("mobile_controls", "button_scale", 1.0))


static func set_volume(kind: StringName, value: float) -> void:
	volumes[kind] = clampf(value, 0.0, 1.0)
	_apply_volume(kind)


static func can_go_fullscreen() -> bool:
	return not OS.has_feature("mobile") and DisplayServer.get_name() != "headless"


static func can_toggle_vsync() -> bool:
	return not OS.has_feature("web") and DisplayServer.get_name() != "headless"


static func set_fullscreen(on: bool, keep: bool = true) -> void:
	fullscreen = on
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	if keep:
		save()


static func set_vsync(on: bool, keep: bool = true) -> void:
	vsync = on
	if can_toggle_vsync():
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if on else DisplayServer.VSYNC_DISABLED
		)
	if keep:
		save()


static func set_max_fps(limit: int, keep: bool = true) -> void:
	max_fps = maxi(limit, 0)
	Engine.max_fps = max_fps
	if keep:
		save()


static func cycle_max_fps() -> int:
	var idx := FPS_LIMITS.find(max_fps)
	var next_limit := FPS_LIMITS[(idx + 1) % FPS_LIMITS.size()]
	set_max_fps(next_limit, true)
	return next_limit


static func get_max_fps_label(limit: int) -> String:
	return "Unlimited" if limit <= 0 else "%d FPS" % limit


static func set_screen_shake(on: bool) -> void:
	screen_shake = on
	save()


static func set_diagonal_camera(on: bool) -> void:
	diagonal_camera = on
	save()


static func set_mobile_controls_scale(scale_val: float, keep: bool = true) -> void:
	mobile_controls_scale = scale_val
	if keep:
		save()


static func set_perf_monitor_mode(mode_val: int, keep: bool = true) -> void:
	perf_monitor_mode = clampi(mode_val, 0, 2)
	if keep:
		save()


static func save() -> void:
	var file := ConfigFile.new()
	file.load(path)
	for kind: StringName in volumes:
		file.set_value("audio", kind, volumes[kind])
	file.set_value("video", "screen_shake", screen_shake)
	file.set_value("video", "diagonal_camera", diagonal_camera)
	file.set_value("video", "fullscreen", fullscreen)
	file.set_value("video", "vsync", vsync)
	file.set_value("video", "max_fps", max_fps)
	file.set_value("video", "perf_monitor_mode", perf_monitor_mode)
	file.set_value("mobile_controls", "button_scale", mobile_controls_scale)
	file.save(path)


static func _apply_volume(kind: StringName) -> void:
	for bus: StringName in BUSES[kind]:
		var index := AudioServer.get_bus_index(bus)
		if index >= 0:
			AudioServer.set_bus_volume_db(index, float(_mixed.get(bus, 0.0)) + linear_to_db(maxf(volumes[kind], 0.0001)))
