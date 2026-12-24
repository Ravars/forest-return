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


func _refresh() -> void:
	if not is_node_ready():
		return
	_music_value.text = "%d%%" % roundi(_music.value * 100.0)
	_sound_value.text = "%d%%" % roundi(_sound.value * 100.0)
	_touch_section.visible = _touch_controls != null
	if _touch_controls == null:
		return
	var now := _touch_controls.get_controls_scale()
	_size_value.text = "%d%%" % roundi(now * 100.0)
	_btn_smaller.disabled = now <= MobileControlsOverlay.MIN_CONTROLS_SCALE + 0.001
	_btn_bigger.disabled = now >= MobileControlsOverlay.MAX_CONTROLS_SCALE - 0.001
	_btn_preview.visible = not _touch_controls.is_android_platform()
	_btn_preview.text = "Hide touch controls" if _touch_controls.uses_touch() else "Try touch controls here"
