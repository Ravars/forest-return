class_name GameSettings
extends RefCounted
## The player's settings, kept in user://settings.cfg. load_once() applies them when the first screen opens.

const MUSIC := &"music"
const SOUND := &"sound"
const BUSES := {MUSIC: [&"Music"], SOUND: [&"SFX", &"UI", &"Voice", &"Ambience"]}

## Tests point this elsewhere, so they never touch the real settings.
static var path := "user://settings.cfg"
static var volumes := {MUSIC: 1.0, SOUND: 1.0}
static var fullscreen: bool = false
static var screen_shake: bool = true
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
	if file.load(path) != OK:
		return
	for kind: StringName in volumes:
		volumes[kind] = clampf(float(file.get_value("audio", kind, 1.0)), 0.0, 1.0)
		_apply_volume(kind)
	screen_shake = bool(file.get_value("video", "screen_shake", true))
	if can_go_fullscreen() and bool(file.get_value("video", "fullscreen", false)):
		set_fullscreen(true, false)


static func set_volume(kind: StringName, value: float) -> void:
	volumes[kind] = clampf(value, 0.0, 1.0)
	_apply_volume(kind)


static func can_go_fullscreen() -> bool:
	return not OS.has_feature("mobile") and DisplayServer.get_name() != "headless"


static func set_fullscreen(on: bool, keep: bool = true) -> void:
	fullscreen = on
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	if keep:
		save()


static func set_screen_shake(on: bool) -> void:
	screen_shake = on
	save()


static func save() -> void:
	var file := ConfigFile.new()
	file.load(path)
	for kind: StringName in volumes:
		file.set_value("audio", kind, volumes[kind])
	file.set_value("video", "screen_shake", screen_shake)
	file.set_value("video", "fullscreen", fullscreen)
	file.save(path)


static func _apply_volume(kind: StringName) -> void:
	for bus: StringName in BUSES[kind]:
		var index := AudioServer.get_bus_index(bus)
		if index >= 0:
			AudioServer.set_bus_volume_db(index, float(_mixed.get(bus, 0.0)) + linear_to_db(maxf(volumes[kind], 0.0001)))
