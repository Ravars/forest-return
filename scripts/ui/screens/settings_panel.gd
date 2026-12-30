class_name SettingsPanel
extends PanelContainer
## Sound, screen and touch settings. The pause menu and the title screen both show it.

signal closed

const STEP := 0.10

@onready var _music: HSlider = $Column/Music/Slider
@onready var _music_value: Label = $Column/Music/Value
@onready var _sound: HSlider = $Column/Sound/Slider
@onready var _sound_value: Label = $Column/Sound/Value
@onready var _shake: CheckButton = $Column/Switches/Shake
@onready var _fullscreen: CheckButton = $Column/Switches/Fullscreen
@onready var _touch_section: Control = $Column/Touch
@onready var _btn_smaller: Button = $Column/Touch/Size/Smaller
@onready var _btn_bigger: Button = $Column/Touch/Size/Bigger
@onready var _size_value: Label = $Column/Touch/Size/Value
@onready var _btn_preview: Button = $Column/Touch/Preview
@onready var _btn_close: Button = $Column/Close

var _touch_controls: MobileControlsOverlay = null
var _vsync: CheckButton = null
var _btn_max_fps: Button = null
var _btn_perf_monitor: Button = null


func _ready() -> void:
	GameSettings.load_once()
	_music.set_value_no_signal(GameSettings.volumes[GameSettings.MUSIC])
	_sound.set_value_no_signal(GameSettings.volumes[GameSettings.SOUND])
	_shake.set_pressed_no_signal(GameSettings.screen_shake)
	_fullscreen.set_pressed_no_signal(GameSettings.fullscreen)
	_fullscreen.visible = GameSettings.can_go_fullscreen()
	for pair: Array in [[_music, GameSettings.MUSIC], [_sound, GameSettings.SOUND]]:
		var slider: HSlider = pair[0]
		slider.value_changed.connect(func(value: float) -> void:
			GameSettings.set_volume(pair[1], value)
			_refresh())
		slider.drag_ended.connect(func(_changed: bool) -> void:
			UIAudioHelper.play(self, UIAudioHelper.SFX_CONFIRM, -3.5))
	_shake.toggled.connect(func(on: bool) -> void:
		GameSettings.set_screen_shake(on)
		UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -3.5))
	_fullscreen.toggled.connect(func(on: bool) -> void: GameSettings.set_fullscreen(on))
	var switches := _fullscreen.get_parent()
	var diagonal := CheckButton.new()
	diagonal.name = "DiagonalCamera"
	diagonal.text = "Diagonal camera"
	diagonal.custom_minimum_size = Vector2(0, 54)
	diagonal.set_pressed_no_signal(GameSettings.diagonal_camera)
	diagonal.toggled.connect(func(on: bool) -> void:
		GameSettings.set_diagonal_camera(on)
		UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -3.5))
	switches.add_child(diagonal)
	_vsync = CheckButton.new()
	_vsync.name = "VSync"
	_vsync.text = "VSync (caps FPS to monitor)"
	_vsync.custom_minimum_size = Vector2(0, 54)
	_vsync.set_pressed_no_signal(GameSettings.vsync)
	_vsync.visible = GameSettings.can_toggle_vsync()
	_vsync.toggled.connect(func(on: bool) -> void:
		GameSettings.set_vsync(on)
		UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -3.5)
		_refresh())
	switches.add_child(_vsync)
	_btn_max_fps = Button.new()
	_btn_max_fps.name = "MaxFPS"
	_btn_max_fps.custom_minimum_size = Vector2(0, 54)
	_btn_max_fps.pressed.connect(_cycle_max_fps)
	switches.add_child(_btn_max_fps)
	_btn_perf_monitor = Button.new()
	_btn_perf_monitor.name = "PerfMonitor"
	_btn_perf_monitor.custom_minimum_size = Vector2(0, 54)
	_btn_perf_monitor.pressed.connect(_cycle_perf_monitor)
	switches.add_child(_btn_perf_monitor)
	_btn_smaller.pressed.connect(func() -> void: _resize(-STEP))
	_btn_bigger.pressed.connect(func() -> void: _resize(STEP))
	_btn_preview.pressed.connect(_toggle_preview)
	_btn_close.pressed.connect(close)
	_refresh()


## The touch rows show only where there are touch controls to change.
func bind_touch_controls(controls: MobileControlsOverlay) -> void:
	_touch_controls = controls
	_refresh()


func open() -> void:
	show()
	_refresh()
	_music.grab_focus()


func close() -> void:
	GameSettings.save()
	UIAudioHelper.play(self, UIAudioHelper.SFX_BACK, -3.5)
	hide()
	closed.emit()


func _resize(by: float) -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_HOVER, -4.0)
	_touch_controls.set_controls_scale(_touch_controls.get_controls_scale() + by)
	_refresh()


func _toggle_preview() -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -3.5)
	_touch_controls.set_forced_visible(not _touch_controls.uses_touch())
	_refresh()


func _cycle_max_fps() -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -3.5)
	var limit := GameSettings.cycle_max_fps()
	# If the player explicitly picks Unlimited or > 60 FPS while VSync is on, disable VSync
	# so the unlocked frame rate takes effect immediately on 60 Hz displays.
	if GameSettings.vsync and GameSettings.can_toggle_vsync() and (limit == 0 or limit > 60):
		GameSettings.set_vsync(false)
	_refresh()


func _cycle_perf_monitor() -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -3.5)
	var perf := get_tree().root.get_node_or_null("PerformanceDirector") if get_tree() != null else null
	if perf != null and perf.has_method(&"cycle_perf_monitor"):
		perf.call(&"cycle_perf_monitor")
	else:
		GameSettings.set_perf_monitor_mode((GameSettings.perf_monitor_mode + 1) % 3)
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	_music_value.text = "%d%%" % roundi(_music.value * 100.0)
	_sound_value.text = "%d%%" % roundi(_sound.value * 100.0)
	if _vsync != null:
		_vsync.set_pressed_no_signal(GameSettings.vsync)
	if _btn_max_fps != null:
		_btn_max_fps.text = "Max FPS: %s" % GameSettings.get_max_fps_label(GameSettings.max_fps)
	if _btn_perf_monitor != null:
		var mode_val := GameSettings.perf_monitor_mode
		var perf := get_tree().root.get_node_or_null("PerformanceDirector") if get_tree() != null else null
		if perf != null and perf.has_method(&"get_perf_monitor"):
			var mon: PerformanceMonitorOverlay = perf.call(&"get_perf_monitor")
			if mon != null:
				mode_val = int(mon.get_mode())
		_btn_perf_monitor.text = "Performance stats [F9]: %s" % PerformanceMonitorOverlay.get_mode_name(mode_val)
	_touch_section.visible = _touch_controls != null
	if _touch_controls == null:
		return
	var now := _touch_controls.get_controls_scale()
	_size_value.text = "%d%%" % roundi(now * 100.0)
	_btn_smaller.disabled = now <= MobileControlsOverlay.MIN_CONTROLS_SCALE + 0.001
	_btn_bigger.disabled = now >= MobileControlsOverlay.MAX_CONTROLS_SCALE - 0.001
	_btn_preview.visible = not _touch_controls.is_android_platform()
	_btn_preview.text = "Hide touch controls" if _touch_controls.uses_touch() else "Try touch controls here"
