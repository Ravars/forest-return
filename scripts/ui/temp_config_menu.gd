class_name TempConfigMenu
extends CanvasLayer
## Temporary in-game configuration menu opened from the HUD Config button.
## Allows resizing mobile touch buttons (Smaller / Bigger + quick presets) with live preview.

signal closed

const STEP_SIZE := 0.10

@onready var _panel: PanelContainer = $Root/Center/Panel
@onready var _value_label: Label = $Root/Center/Panel/VBox/SizeRow/ValueLabel
@onready var _btn_smaller: Button = $Root/Center/Panel/VBox/SizeRow/BtnSmaller
@onready var _btn_bigger: Button = $Root/Center/Panel/VBox/SizeRow/BtnBigger
@onready var _btn_small: Button = $Root/Center/Panel/VBox/PresetsRow/BtnSmall
@onready var _btn_normal: Button = $Root/Center/Panel/VBox/PresetsRow/BtnNormal
@onready var _btn_large: Button = $Root/Center/Panel/VBox/PresetsRow/BtnLarge
@onready var _btn_xl: Button = $Root/Center/Panel/VBox/PresetsRow/BtnXL
@onready var _btn_preview: Button = $Root/Center/Panel/VBox/BtnPreviewDesktop
@onready var _btn_reset: Button = $Root/Center/Panel/VBox/FooterRow/BtnReset
@onready var _btn_close: Button = $Root/Center/Panel/VBox/FooterRow/BtnClose

var _mobile_controls: MobileControlsOverlay = null
var _desktop_preview_on: bool = false


func _ready() -> void:
	layer = 50
	visible = false
	_panel.add_theme_stylebox_override("panel", UITokens.make_panel_style(UITokens.SURFACE_IRON, UITokens.ACCENT_LANTERN, 3, 6, 24, 20))

	_btn_smaller.pressed.connect(func() -> void: _adjust_scale(-STEP_SIZE))
	_btn_bigger.pressed.connect(func() -> void: _adjust_scale(STEP_SIZE))
	_btn_small.pressed.connect(func() -> void: _set_scale(0.80))
	_btn_normal.pressed.connect(func() -> void: _set_scale(1.00))
	_btn_large.pressed.connect(func() -> void: _set_scale(1.20))
	_btn_xl.pressed.connect(func() -> void: _set_scale(1.40))
	_btn_preview.pressed.connect(_on_toggle_desktop_preview)
	_btn_reset.pressed.connect(func() -> void: _set_scale(MobileControlsOverlay.DEFAULT_CONTROLS_SCALE))
	_btn_close.pressed.connect(close_menu)

	_refresh_ui()


func bind_mobile_controls(mobile: MobileControlsOverlay) -> void:
	_mobile_controls = mobile
	if _mobile_controls != null and not _mobile_controls.controls_scale_changed.is_connected(_on_scale_changed):
		_mobile_controls.controls_scale_changed.connect(_on_scale_changed)
	_refresh_ui()


func open_menu() -> void:
	visible = true
	UIAudioHelper.play(self, UIAudioHelper.SFX_CONFIRM, -3.5)
	_refresh_ui()


func close_menu() -> void:
	if not visible:
		return
	visible = false
	UIAudioHelper.play(self, UIAudioHelper.SFX_BACK, -3.5)
	closed.emit()


func toggle_menu() -> void:
	if visible:
		close_menu()
	else:
		open_menu()


func _adjust_scale(delta: float) -> void:
	if _mobile_controls == null:
		return
	_set_scale(_mobile_controls.get_controls_scale() + delta)


func _set_scale(target_scale: float) -> void:
	if _mobile_controls == null:
		return
	UIAudioHelper.play(self, UIAudioHelper.SFX_HOVER, -4.0)
	_mobile_controls.set_controls_scale(target_scale, true)
	_refresh_ui()


func _on_toggle_desktop_preview() -> void:
	if _mobile_controls == null:
		return
	_desktop_preview_on = not _desktop_preview_on
	UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -3.5)
	_mobile_controls.set_forced_visible(_desktop_preview_on)
	_refresh_ui()


func _on_scale_changed(_new_scale: float) -> void:
	_refresh_ui()


func _refresh_ui() -> void:
	if not is_node_ready():
		return
	var cur := _mobile_controls.get_controls_scale() if _mobile_controls != null else 1.0
	var pct := int(round(cur * 100.0))
	var tag := "NORMAL"
	if pct <= 85:
		tag = "SMALL"
	elif pct >= 135:
		tag = "XL"
	elif pct >= 115:
		tag = "LARGE"
	_value_label.text = "%d%% (%s)" % [pct, tag]

	_btn_smaller.disabled = cur <= MobileControlsOverlay.MIN_CONTROLS_SCALE + 0.001
	_btn_bigger.disabled = cur >= MobileControlsOverlay.MAX_CONTROLS_SCALE - 0.001

	var on_android := _mobile_controls != null and _mobile_controls.is_android_platform()
	_btn_preview.visible = not on_android
	_btn_preview.text = "HIDE MOBILE PREVIEW" if _desktop_preview_on else "SHOW MOBILE PREVIEW (DESKTOP)"
