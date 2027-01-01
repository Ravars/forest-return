class_name PauseMenu
extends CanvasLayer
## Esc, Start or the button at the top right: stops the game and shows the build, the run and the settings.

signal toggled(open: bool)
signal leave_requested
signal main_menu_requested

@onready var settings: SettingsPanel = $Root/Settings
@onready var _menu: Control = $Root/Menu
@onready var _build: Control = $Root/Build
@onready var _btn_resume: Button = $Root/Menu/Column/Resume
@onready var _btn_settings: Button = $Root/Menu/Column/Settings
@onready var _btn_leave: Button = $Root/Menu/Column/Leave
@onready var _btn_main_menu: Button = $Root/Menu/Column/MainMenu
@onready var _powers: VBoxContainer = $Root/Build/Column/Scroll/Powers
@onready var _empty: Label = $Root/Build/Column/Empty
@onready var _run_line: Label = $Root/Build/Column/RunLine

## Asked before opening: false while another screen has the game stopped.
var may_open: Callable = func() -> bool: return true
var _paused_by_us: bool = false
var _sure: Button = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_btn_resume.pressed.connect(close_menu)
	_btn_settings.pressed.connect(func() -> void:
		UIAudioHelper.play(self, UIAudioHelper.SFX_CONFIRM, -3.5)
		_show_settings(true))
	settings.closed.connect(_show_settings.bind(false))
	_btn_leave.pressed.connect(func() -> void: _ask(_btn_leave, "Really give up this run?", leave_requested))
	_btn_main_menu.pressed.connect(func() -> void: _ask(_btn_main_menu, "Really quit this run?", main_menu_requested))


func _unhandled_input(event: InputEvent) -> void:
	var wants: bool = event.is_action_pressed(&"ui_cancel") if visible else event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode in [KEY_ESCAPE, KEY_P]
	wants = wants or (event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START)
	if not wants:
		return
	if visible and settings.visible:
		settings.close()
	elif visible:
		close_menu()
	elif not open_menu():
		return
	get_viewport().set_input_as_handled()


func open_menu() -> bool:
	if visible or get_tree().paused or not may_open.call():
		return false
	get_tree().paused = true
	_paused_by_us = true
	_fill_build()
	_calm()
	visible = true
	_show_settings(false)
	UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -3.0)
	toggled.emit(true)
	return true


func close_menu() -> void:
	if not visible:
		return
	visible = false
	_unpause()
	UIAudioHelper.play(self, UIAudioHelper.SFX_BACK, -3.5)
	toggled.emit(false)


## Off where there is no run to give up.
func show_leave(on: bool) -> void:
	_btn_leave.visible = on
	_btn_main_menu.set_meta(&"no_run", not on)


func toggle_menu() -> void:
	if visible:
		close_menu()
	else:
		open_menu()


func _show_settings(on: bool) -> void:
	_menu.visible = not on
	_build.visible = not on
	# The touch controls behind stay visible, so their size can be judged while it changes.
	($Root/Dimmer as ColorRect).color.a = 0.4 if on else 0.74
	if on:
		settings.open()
	else:
		settings.hide()
		_btn_resume.grab_focus()


## The first press asks, the second one does it.
func _ask(button: Button, question: String, then: Signal) -> void:
	if _sure == button or button.has_meta(&"no_run") and button.get_meta(&"no_run"):
		_unpause()
		visible = false
		then.emit()
		return
	_calm()
	_sure = button
	button.set_meta(&"text", button.text)
	button.text = question
	UIAudioHelper.play(self, UIAudioHelper.SFX_DENIED, -4.0)


func _calm() -> void:
	if _sure != null:
		_sure.text = _sure.get_meta(&"text")
	_sure = null


func _fill_build() -> void:
	for child in _powers.get_children():
		child.queue_free()
	var players := CoopPlayerSpawner.get_all_players(self)
	var nothing := true
	for player in players:
		var index := player.player_index
		if players.size() > 1:
			var who := Label.new()
			who.text = "PLAYER %d" % (index + 1)
			who.theme_type_variation = &"MicroLabel"
			_powers.add_child(who)
		for entry in RunPowers.get_owned(index):
			var power: PowerData = entry["power"]
			_add_row(power.icon, UITokens.as_name(power.title), power.describe(entry["level"]), entry["level"], power.rarity(entry["level"]))
			nothing = false
		for id: StringName in RunCharms.INFO:
			var count := RunPowers.charm_count(index, id)
			if count > 0:
				_add_row(RunCharms.INFO[id]["icon"], UITokens.as_name(RunCharms.INFO[id]["title"]) + (" ×%d" % count if count > 1 else ""), RunCharms.describe(id), 0, UITokens.Rarity.SPROUT)
				nothing = false
	if _btn_leave.visible and not RunRust.is_clean():
		nothing = false
		_add_row(RunRust.ICON, "Rust %d / %d" % [RunRust.level, RunRust.FULL], "Danger doors and cages add to it. Full, it brings a Fault. Bosses and rat tea clean it.", 0, UITokens.Rarity.SPROUT)
		for fault in RunRust.faults:
			_add_row(RunRust.INFO[fault]["icon"], "Fault: " + UITokens.as_name(RunRust.INFO[fault]["title"]), RunRust.INFO[fault]["about"], 0, UITokens.Rarity.SPROUT)
	if _btn_leave.visible:
		for valve in RunPressure.ORDER:
			var level := RunPressure.level(valve)
			if level > 0:
				nothing = false
				_add_row(RunPressure.INFO[valve]["icon"], "Valve: " + UITokens.as_name(RunPressure.INFO[valve]["title"]), RunPressure.INFO[valve]["about"][level - 1], 0, UITokens.Rarity.SPROUT)
	_empty.visible = nothing
	(_powers.get_parent() as Control).visible = not nothing
	_run_line.visible = _btn_leave.visible
	_run_line.text = "%s   ·   %d ROOMS   ·   %d ROBOTS BROKEN" % [RunStats.time_text(), RunStats.rooms, RunStats.kills]


func _add_row(icon: Texture2D, title: String, about: String, level: int, rarity: int) -> void:
	var row := preload("res://scenes/ui/components/power_row.tscn").instantiate()
	_powers.add_child(row)
	(row.get_node(^"Socket") as BoonSocket).configure(icon, rarity, level)
	(row.get_node(^"Text/Title") as Label).text = title
	(row.get_node(^"Text/About") as Label).text = about


func _unpause() -> void:
	if _paused_by_us:
		get_tree().paused = false
		_paused_by_us = false


func _exit_tree() -> void:
	_unpause()
