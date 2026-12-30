extends CanvasLayer
## Unified Dev Console (Step 1): opens in any scene via the key above Tab (physical KEY_QUOTELEFT).
## Owns the sandbox, command engine, persistent god mode, autocomplete, history, and SANDBOX badge.

const DevSandboxScript := preload("res://scripts/dev/dev_sandbox.gd")
const DevCommandsScript := preload("res://scripts/dev/dev_commands.gd")
const CmdStory := preload("res://scripts/dev/commands/cmd_story.gd")
const CmdWorld := preload("res://scripts/dev/commands/cmd_world.gd")
const CmdItems := preload("res://scripts/dev/commands/cmd_items.gd")
const CmdTools := preload("res://scripts/dev/commands/cmd_tools.gd")
const PagePointsScript := preload("res://scripts/dev/pages/page_points.gd")
const PageStoryScript := preload("res://scripts/dev/pages/page_story.gd")
const PagePowersScript := preload("res://scripts/dev/pages/page_powers.gd")
const PageEnemiesScript := preload("res://scripts/dev/pages/page_enemies.gd")
const PageAudioScript := preload("res://scripts/dev/pages/page_audio.gd")
const DevHitboxVisualizerScript := preload("res://scripts/dev/dev_hitbox_visualizer.gd")
const DevFreeCameraScript := preload("res://scripts/dev/dev_free_camera.gd")

const PAGE_ORDER: Array[StringName] = [&"console", &"points", &"story", &"powers", &"enemies", &"audio"]
const PAGE_LABELS := {
	&"console": "Console",
	&"points": "Points",
	&"story": "Story",
	&"powers": "Powers",
	&"enemies": "Enemies",
	&"audio": "Audio",
}

const HISTORY_PATH := "user://dev/history.txt"
const BINDS_PATH := "user://dev/binds.cfg"
const SCRIPTS_DIR := "user://dev/scripts"
const BUNDLED_SCRIPTS_DIR := "res://scripts/dev/scripts"
const MAX_HISTORY := 80

const BINDABLE_KEYS := {
	"f5": KEY_F5, "f6": KEY_F6, "f7": KEY_F7, "f8": KEY_F8,
	"f10": KEY_F10, "f11": KEY_F11, "f12": KEY_F12,
}
const RENDER_MODES := {
	"normal": Viewport.DEBUG_DRAW_DISABLED,
	"lighting": Viewport.DEBUG_DRAW_LIGHTING,
	"unshaded": Viewport.DEBUG_DRAW_UNSHADED,
	"wireframe": Viewport.DEBUG_DRAW_WIREFRAME,
	"overdraw": Viewport.DEBUG_DRAW_OVERDRAW,
	"normals": Viewport.DEBUG_DRAW_NORMAL_BUFFER,
}

var sandbox: Variant = null
var commands: Variant = null
var tryout: PowerTryout = null
var hitbox_visualizer: Node = null
var free_camera: Node = null
var is_open: bool = false
var is_pinned: bool = false
var dev_paused: bool = false
var render_mode: String = "normal"
var current_page: StringName = &"console"
var god_mode: bool = false
var auto_change_scene: bool = true
var mobile_dev_button: Button = null

var _paused_by_console: bool = false
var _forced_mobile_toggle: bool = false
var _audio_preview: AudioStreamPlayer = null
var _binds: Dictionary = {} # key_name -> command string
var _last_line: String = ""
var _panel: PanelContainer = null
var _header_badge: Label = null
var _pin_button: Button = null
var _tab_buttons: Dictionary = {} # page_id -> Button
var _pages: Dictionary = {} # page_id -> Control
var _corner_badge: PanelContainer = null
var _corner_badge_label: Label = null
var _status_strip: PanelContainer = null
var _status_strip_label: Label = null
var _log: RichTextLabel = null
var _input_line: LineEdit = null
var _suggestions_box: VBoxContainer = null
var _suggestions_panel: PanelContainer = null

var _history: Array[String] = []
var _history_idx: int = -1
var _suggestions: Array[Dictionary] = []
var _suggestion_idx: int = 0


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.set_debug_generate_wireframes(true)
	sandbox = DevSandboxScript.new()
	sandbox.sandbox_changed.connect(_on_sandbox_changed)
	tryout = PowerTryout.new()
	tryout.name = "DevPowerTryout"
	add_child(tryout)
	hitbox_visualizer = DevHitboxVisualizerScript.new()
	hitbox_visualizer.name = "DevHitboxVisualizer"
	add_child(hitbox_visualizer)
	free_camera = DevFreeCameraScript.new()
	free_camera.name = "DevFreeCamera"
	free_camera.call(&"setup", self)
	add_child(free_camera)
	_audio_preview = AudioStreamPlayer.new()
	_audio_preview.name = "DevAudioPreview"
	_audio_preview.set_meta(AudioMonitor.PREVIEW_META, true)
	add_child(_audio_preview)
	commands = DevCommandsScript.new()
	CmdStory.register_all(commands, self)
	CmdWorld.register_all(commands, self)
	CmdItems.register_all(commands, self)
	CmdTools.register_all(commands, self)
	_load_history()
	_load_binds()
	_build_ui()
	_update_sandbox_badges(false, &"")
	get_tree().node_added.connect(_on_tree_node_added)


func _exit_tree() -> void:
	if (dev_paused or _paused_by_console) and get_tree() != null:
		get_tree().paused = false
		dev_paused = false
		_paused_by_console = false
	if render_mode != "normal":
		set_render_mode("normal")
	if sandbox != null and sandbox.is_active:
		sandbox.disable()
	TimeScaleCoordinator.release(&"dev_console_speed")
	if commands != null and commands.has_method(&"clear_all"):
		commands.clear_all()
	commands = null
	sandbox = null
	_pages.clear()
	_tab_buttons.clear()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_QUOTELEFT or key.keycode == KEY_F1:
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not is_open:
		_handle_hotkey(key)
		return
	if is_pinned or current_page != &"console":
		if key.keycode == KEY_ESCAPE and not is_pinned:
			close_console()
			get_viewport().set_input_as_handled()
		return
	if key.keycode == KEY_ESCAPE:
		close_console()
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_TAB:
		_accept_suggestion()
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_UP:
		if not _suggestions.is_empty():
			_suggestion_idx = maxi(0, _suggestion_idx - 1)
			_render_suggestions()
		else:
			_step_history(-1)
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_DOWN:
		if not _suggestions.is_empty():
			_suggestion_idx = mini(_suggestions.size() - 1, _suggestion_idx + 1)
			_render_suggestions()
		else:
			_step_history(1)
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if is_open:
		close_console()
	else:
		open_console()


func open_console() -> void:
	if is_open:
		return
	is_open = true
	if not is_pinned and get_tree() != null and not get_tree().paused:
		get_tree().paused = true
		_paused_by_console = true
	for p in CoopPlayerSpawner.get_all_players(self):
		p.input_controller.clear_virtual_inputs()
	_panel.visible = true
	select_page(current_page)


func open_page(page_id: StringName) -> void:
	if not PAGE_ORDER.has(page_id):
		return
	current_page = page_id
	if not is_open:
		open_console()
	else:
		select_page(page_id)


func select_page(page_id: StringName) -> void:
	if not PAGE_ORDER.has(page_id):
		return
	current_page = page_id
	if page_id == &"console" and is_pinned:
		set_pinned(false)
	for pid: StringName in PAGE_ORDER:
		if _pages.has(pid):
			(_pages[pid] as Control).visible = (pid == page_id)
		if _tab_buttons.has(pid):
			var tb: Button = _tab_buttons[pid]
			if pid == page_id:
				tb.add_theme_color_override("font_color", UITokens.ACCENT_LANTERN_GLOW)
			else:
				tb.remove_theme_color_override("font_color")
	if _pin_button != null:
		_pin_button.visible = (page_id != &"console")
	if page_id == &"console":
		if is_open and _input_line != null:
			_input_line.grab_focus()
			_input_line.caret_column = _input_line.text.length()
	else:
		if _suggestions_panel != null:
			_suggestions_panel.visible = false
		var page: Node = _pages.get(page_id, null)
		if page != null and page.has_method(&"refresh"):
			page.call(&"refresh")


func set_pinned(enabled: bool) -> void:
	var next_pinned := enabled and current_page != &"console"
	is_pinned = next_pinned
	if _pin_button != null:
		_pin_button.text = "Unpin" if is_pinned else "Pin"
	_apply_panel_layout()
	if not is_open or get_tree() == null:
		return
	if is_pinned:
		if _paused_by_console and not dev_paused:
			get_tree().paused = false
			_paused_by_console = false
	else:
		if not get_tree().paused:
			get_tree().paused = true
			_paused_by_console = true


func set_dev_paused(paused_on: bool) -> void:
	dev_paused = paused_on
	if get_tree() != null:
		if dev_paused:
			get_tree().paused = true
			_paused_by_console = false
		else:
			if is_open and not is_pinned:
				get_tree().paused = true
				_paused_by_console = true
			else:
				get_tree().paused = false
				_paused_by_console = false
	refresh_status_strip()


func step_frames(count: int = 1) -> void:
	if get_tree() == null:
		return
	var n := clampi(count, 1, 60)
	dev_paused = true
	_paused_by_console = false
	get_tree().paused = false
	for _i in n:
		await get_tree().physics_frame
	if is_inside_tree() and get_tree() != null and dev_paused:
		get_tree().paused = true
	refresh_status_strip()


func set_free_camera(on: bool) -> void:
	if free_camera != null:
		free_camera.call(&"set_enabled", on)
	refresh_status_strip()


func set_render_mode(mode: String) -> bool:
	var key := mode.strip_edges().to_lower()
	if not RENDER_MODES.has(key):
		return false
	render_mode = key
	var vp := get_viewport()
	if vp != null:
		vp.debug_draw = int(RENDER_MODES[key]) as Viewport.DebugDraw
	refresh_status_strip()
	return true


func refresh_status_strip() -> void:
	if _status_strip == null or _status_strip_label == null:
		return
	var fc_on := free_camera != null and bool(free_camera.get(&"enabled"))
	var parts: Array[String] = []
	if dev_paused:
		parts.append("PAUSED (no menu)")
	if render_mode != "normal":
		parts.append("RENDER: %s" % render_mode.to_upper())
	if fc_on:
		parts.append("FREECAM · Drag: Look · WASD/QE: Fly · Shift: Fast · Wheel: Speed · R: Reset")
	if parts.is_empty():
		_status_strip.visible = false
	else:
		_status_strip_label.text = "   |   ".join(parts) + "   ·   F1: Console"
		_status_strip.visible = true


func set_mobile_toggle_forced(forced: bool) -> void:
	_forced_mobile_toggle = forced
	if mobile_dev_button != null:
		mobile_dev_button.visible = _is_android() or _forced_mobile_toggle


func _is_android() -> bool:
	return OS.has_feature("android") or OS.get_name() == "Android"


func _apply_panel_layout() -> void:
	if _panel == null:
		return
	if is_pinned:
		_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		_panel.offset_left = 14.0
		_panel.offset_right = 760.0
		_panel.offset_top = 64.0
		_panel.offset_bottom = -80.0
	else:
		_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_panel.offset_left = 24.0
		_panel.offset_right = -24.0
		_panel.offset_top = 18.0
		_panel.offset_bottom = 520.0
	for pid: StringName in _pages.keys():
		var pg: Node = _pages[pid]
		if pg != null and pg.has_method(&"set_compact_layout"):
			pg.call(&"set_compact_layout", is_pinned)


func close_console() -> void:
	if not is_open:
		return
	is_open = false
	is_pinned = false
	if _pin_button != null:
		_pin_button.text = "Pin"
	_apply_panel_layout()
	_panel.visible = false
	_suggestions_panel.visible = false
	if _paused_by_console and get_tree() != null:
		get_tree().paused = false
		_paused_by_console = false


func run_line(raw_line: String) -> Dictionary:
	var trimmed := raw_line.strip_edges()
	if trimmed.is_empty():
		return {"ok": true, "text": ""}
	_append_log("[color=#FFD27D]> %s[/color]" % trimmed.xml_escape())
	_last_line = trimmed
	_record_history(trimmed)
	var res: Dictionary = commands.execute(trimmed)
	var text := String(res.get("text", ""))
	if not text.is_empty():
		var color := "#E6ECE4" if bool(res.get("ok", false)) else "#FF7A7A"
		_append_log("[color=%s]%s[/color]" % [color, text.xml_escape()])
	return res


func clear_log() -> void:
	if _log != null:
		_log.clear()


func set_god_mode(enabled: bool) -> void:
	god_mode = enabled
	for p in CoopPlayerSpawner.get_all_players(self):
		if p.hurtbox != null:
			p.hurtbox.ignores_hits = enabled


func goto_place(place: String, reset_run: bool = true) -> void:
	var path: String = CmdWorld.PLACES.get(place, "")
	if path.is_empty():
		return
	if reset_run:
		RunPowers.start_new_run()
	if not auto_change_scene or get_tree() == null:
		return
	var perf := get_tree().root.get_node_or_null("PerformanceDirector")
	if perf != null and perf.has_method(&"change_scene"):
		perf.call_deferred(&"change_scene", path)
	else:
		get_tree().call_deferred(&"change_scene_to_file", path)


func resolve_players(selector: String) -> Array[PlayerBase]:
	var all := CoopPlayerSpawner.get_all_players(self)
	if all.is_empty():
		return []
	if selector == "@all":
		return all
	if selector == "@2":
		for p in all:
			if p.player_index == 1:
				return [p]
		return []
	for p in all:
		if p.player_index == 0:
			return [p]
	return [all[0]]


func find_room_manager() -> RoomRunManager:
	var scene := get_tree().current_scene if get_tree() != null else null
	if scene is RoomRunManager:
		return scene as RoomRunManager
	if scene != null:
		for child in scene.get_children():
			if child is RoomRunManager:
				return child as RoomRunManager
	return null


func find_story_director() -> StoryDirector:
	var scene := get_tree().current_scene if get_tree() != null else null
	if scene == null:
		return null
	var ui := scene.get_node_or_null(^"GameUI") as GameUIController
	return ui.story if ui != null else null


func is_in_hub() -> bool:
	var scene := get_tree().current_scene if get_tree() != null else null
	return scene != null and scene.get_node_or_null(^"HubLife") != null


func refresh_hub_if_open() -> void:
	var scene := get_tree().current_scene if get_tree() != null else null
	if scene == null:
		return
	var life := scene.get_node_or_null(^"HubLife") as HubLife
	if life != null:
		life.refresh_pup_and_pedestals()
	var ui := scene.get_node_or_null(^"GameUI") as GameUIController
	if ui != null and ui.hud != null and life != null:
		ui.hud.show_home_money()


func _on_tree_node_added(node: Node) -> void:
	if not god_mode:
		return
	var p := node as PlayerBase
	if p != null:
		call_deferred(&"_apply_god_to", p)


func _apply_god_to(p: PlayerBase) -> void:
	if god_mode and is_instance_valid(p) and p.hurtbox != null:
		p.hurtbox.ignores_hits = true


func _on_sandbox_changed(active: bool, point_name: StringName) -> void:
	_update_sandbox_badges(active, point_name)


func _update_sandbox_badges(active: bool, point_name: StringName) -> void:
	var label_text := "SANDBOX: %s" % (String(point_name) if point_name != &"" else "ON")
	if _header_badge != null:
		_header_badge.visible = active
		_header_badge.text = label_text
	if _corner_badge != null:
		_corner_badge.visible = active
		_corner_badge_label.text = label_text


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://resources/ui/forest_return_theme.tres"):
		root.theme = load("res://resources/ui/forest_return_theme.tres")
	add_child(root)

	# Always-visible corner badge while sandbox is active.
	_corner_badge = PanelContainer.new()
	_corner_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_corner_badge.offset_left = -290.0
	_corner_badge.offset_right = -14.0
	_corner_badge.offset_top = 12.0
	_corner_badge.offset_bottom = 44.0
	_corner_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corner_badge.add_theme_stylebox_override("panel", UITokens.make_panel_style(Color(0.22, 0.14, 0.05, 0.9), Color("#FFA940"), 2, 4, 10, 4))
	_corner_badge_label = Label.new()
	_corner_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_corner_badge_label.add_theme_font_size_override("font_size", 14)
	_corner_badge_label.add_theme_color_override("font_color", Color("#FFD27D"))
	_corner_badge.add_child(_corner_badge_label)
	_corner_badge.visible = false
	root.add_child(_corner_badge)

	# Unobtrusive bottom strip for menu-free Pause & Freecam indicators.
	_status_strip = PanelContainer.new()
	_status_strip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_status_strip.offset_left = -460.0
	_status_strip.offset_right = 460.0
	_status_strip.offset_top = -42.0
	_status_strip.offset_bottom = -10.0
	_status_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_strip.add_theme_stylebox_override("panel", UITokens.make_panel_style(Color(0.07, 0.09, 0.10, 0.85), UITokens.ACCENT_BRASS, 1, 4, 10, 4))
	_status_strip_label = Label.new()
	_status_strip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_strip_label.add_theme_font_size_override("font_size", 13)
	_status_strip_label.add_theme_color_override("font_color", UITokens.ACCENT_LANTERN_GLOW)
	_status_strip.add_child(_status_strip_label)
	_status_strip.visible = false
	root.add_child(_status_strip)

	# Mobile DEV toggle button (opens directly on Points page, no typing needed).
	mobile_dev_button = Button.new()
	mobile_dev_button.name = "MobileDevPointsButton"
	mobile_dev_button.text = "DEV"
	mobile_dev_button.focus_mode = Control.FOCUS_NONE
	mobile_dev_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mobile_dev_button.offset_left = -82.0
	mobile_dev_button.offset_right = -14.0
	mobile_dev_button.offset_top = 52.0
	mobile_dev_button.offset_bottom = 92.0
	mobile_dev_button.add_theme_font_size_override("font_size", 15)
	mobile_dev_button.visible = _is_android() or _forced_mobile_toggle
	mobile_dev_button.pressed.connect(func() -> void:
		if is_open and current_page == &"points":
			close_console()
		else:
			open_page(&"points"))
	root.add_child(mobile_dev_button)

	# Main console panel.
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UITokens.make_panel_style(Color(0.07, 0.08, 0.08, 0.95), UITokens.ACCENT_BRASS, 2, 6, 14, 10))
	_apply_panel_layout()
	_panel.visible = false
	root.add_child(_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_panel.add_child(col)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	col.add_child(header)
	for pid: StringName in PAGE_ORDER:
		var tb := Button.new()
		tb.text = String(PAGE_LABELS[pid])
		tb.focus_mode = Control.FOCUS_NONE
		tb.add_theme_font_size_override("font_size", 14)
		var captured := pid
		tb.pressed.connect(func() -> void: select_page(captured))
		header.add_child(tb)
		_tab_buttons[pid] = tb

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	_header_badge = Label.new()
	_header_badge.add_theme_font_size_override("font_size", 13)
	_header_badge.add_theme_color_override("font_color", Color("#FF9E2C"))
	_header_badge.visible = false
	header.add_child(_header_badge)

	_pin_button = Button.new()
	_pin_button.text = "Pin"
	_pin_button.focus_mode = Control.FOCUS_NONE
	_pin_button.add_theme_font_size_override("font_size", 13)
	_pin_button.visible = false
	_pin_button.pressed.connect(func() -> void: set_pinned(not is_pinned))
	header.add_child(_pin_button)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_size_override("font_size", 13)
	close_btn.pressed.connect(close_console)
	header.add_child(close_btn)

	# Console page
	var console_page := VBoxContainer.new()
	console_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	console_page.add_theme_constant_override("separation", 6)
	col.add_child(console_page)
	_pages[&"console"] = console_page

	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.selection_enabled = true
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.add_theme_font_size_override("normal_font_size", 15)
	console_page.add_child(_log)

	_input_line = LineEdit.new()
	_input_line.placeholder_text = "Type a command, e.g. point blacksmith.active  (F1 / ` to close · Tab complete · F5 repeat)"
	_input_line.add_theme_font_size_override("font_size", 16)
	_input_line.text_submitted.connect(_on_input_line_submitted)
	_input_line.text_changed.connect(_on_input_line_changed)
	console_page.add_child(_input_line)

	# Visual pages: Points, Story, Powers, Audio
	var page_specs := {
		&"points": PagePointsScript,
		&"story": PageStoryScript,
		&"powers": PagePowersScript,
		&"enemies": PageEnemiesScript,
		&"audio": PageAudioScript,
	}
	for pid: StringName in page_specs.keys():
		var page := (page_specs[pid] as Script).new() as Control
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		page.visible = false
		col.add_child(page)
		page.call(&"setup", self)
		_pages[pid] = page

	_suggestions_panel = PanelContainer.new()
	_suggestions_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_suggestions_panel.offset_left = 24.0
	_suggestions_panel.offset_right = -24.0
	_suggestions_panel.offset_top = 526.0
	_suggestions_panel.offset_bottom = 730.0
	_suggestions_panel.add_theme_stylebox_override("panel", UITokens.make_panel_style(Color(0.09, 0.10, 0.10, 0.96), UITokens.ACCENT_BRASS, 1, 4, 10, 6))
	_suggestions_panel.visible = false
	root.add_child(_suggestions_panel)
	_suggestions_box = VBoxContainer.new()
	_suggestions_box.add_theme_constant_override("separation", 2)
	_suggestions_panel.add_child(_suggestions_box)


func _on_input_line_submitted(text: String) -> void:
	_input_line.text = ""
	_suggestions.clear()
	_suggestions_panel.visible = false
	_history_idx = -1
	run_line(text)


func _on_input_line_changed(text: String) -> void:
	_suggestions = commands.complete(text)
	_suggestion_idx = 0
	_render_suggestions()


func _render_suggestions() -> void:
	for child in _suggestions_box.get_children():
		child.queue_free()
	if _suggestions.is_empty():
		_suggestions_panel.visible = false
		return
	_suggestions_panel.visible = true
	for i in _suggestions.size():
		var item: Dictionary = _suggestions[i]
		var lbl := Label.new()
		var prefix := "▸ " if i == _suggestion_idx else "  "
		var hint := String(item.get("hint", ""))
		lbl.text = "%s%-20s %s" % [prefix, String(item["value"]), hint]
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", UITokens.ACCENT_LANTERN_GLOW if i == _suggestion_idx else UITokens.TEXT_SECONDARY)
		_suggestions_box.add_child(lbl)


func _accept_suggestion() -> void:
	if _suggestions.is_empty():
		return
	var pick := String(_suggestions[_suggestion_idx]["value"])
	var text := _input_line.text
	var last_space := maxi(text.rfind(" "), text.rfind(";"))
	if last_space < 0:
		_input_line.text = pick + " "
	else:
		var sep := text[last_space]
		_input_line.text = text.left(last_space + 1) + (" " if sep == ";" else "") + pick + " "
	_input_line.caret_column = _input_line.text.length()
	_on_input_line_changed(_input_line.text)


func _append_log(bbcode_line: String) -> void:
	if _log != null:
		_log.append_text(bbcode_line + "\n")


func _step_history(dir: int) -> void:
	if _history.is_empty():
		return
	if _history_idx < 0:
		_history_idx = _history.size()
	_history_idx = clampi(_history_idx + dir, 0, _history.size() - 1)
	_input_line.text = _history[_history_idx]
	_input_line.caret_column = _input_line.text.length()


func _record_history(line: String) -> void:
	if not _history.is_empty() and _history[_history.size() - 1] == line:
		return
	_history.append(line)
	if _history.size() > MAX_HISTORY:
		_history.pop_front()
	_save_history()


func _load_history() -> void:
	if not FileAccess.file_exists(HISTORY_PATH):
		return
	var txt := FileAccess.get_file_as_string(HISTORY_PATH)
	for raw in txt.split("\n", false):
		var clean := raw.strip_edges()
		if not clean.is_empty():
			_history.append(clean)


func _save_history() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://dev"))
	var f := FileAccess.open(HISTORY_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_history))
		f.close()


func play_audio_preview(stream: AudioStream) -> void:
	if _audio_preview != null:
		_audio_preview.stream = stream
		_audio_preview.play()


func stop_audio_preview() -> void:
	if _audio_preview != null:
		_audio_preview.stop()


func bind_key(key_name: String, cmd_line: String) -> Dictionary:
	if not BINDABLE_KEYS.has(key_name):
		return {"ok": false, "text": "Unsupported key '%s'. Use one of: %s" % [key_name, ", ".join(BINDABLE_KEYS.keys())]}
	_binds[key_name] = cmd_line
	_save_binds()
	return {"ok": true, "text": "Bound %s -> %s" % [key_name.to_upper(), cmd_line]}


func unbind_key(key_name: String) -> Dictionary:
	if not _binds.has(key_name):
		return {"ok": false, "text": "No binding on '%s'." % key_name}
	_binds.erase(key_name)
	_save_binds()
	return {"ok": true, "text": "Unbound %s." % key_name.to_upper()}


func list_binds() -> Dictionary:
	var lines: Array[String] = ["  F5  -> (repeat last command unless rebound)"]
	var keys := _binds.keys()
	keys.sort()
	for k: String in keys:
		lines.append("  %-3s -> %s" % [k.to_upper(), String(_binds[k])])
	return {"ok": true, "text": "\n".join(lines)}


func _handle_hotkey(key: InputEventKey) -> void:
	for k: String in _binds.keys():
		if int(BINDABLE_KEYS.get(k, -1)) == key.keycode:
			get_viewport().set_input_as_handled()
			run_line(String(_binds[k]))
			return
	if key.keycode == KEY_F5 and not _last_line.is_empty():
		get_viewport().set_input_as_handled()
		run_line(_last_line)


func _load_binds() -> void:
	if not FileAccess.file_exists(BINDS_PATH):
		return
	var cfg := ConfigFile.new()
	if cfg.load(BINDS_PATH) != OK or not cfg.has_section("binds"):
		return
	for k: String in cfg.get_section_keys("binds"):
		if BINDABLE_KEYS.has(k):
			_binds[k] = String(cfg.get_value("binds", k, ""))


func _save_binds() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://dev"))
	var cfg := ConfigFile.new()
	for k: String in _binds.keys():
		cfg.set_value("binds", k, _binds[k])
	cfg.save(BINDS_PATH)


func run_script_file(script_name: String) -> Dictionary:
	var clean := script_name.strip_edges()
	if not clean.ends_with(".txt"):
		clean += ".txt"
	var path := SCRIPTS_DIR.path_join(clean)
	if not FileAccess.file_exists(path):
		var bundled := BUNDLED_SCRIPTS_DIR.path_join(clean)
		if FileAccess.file_exists(bundled):
			path = bundled
		else:
			return {"ok": false, "text": "No script found at '%s' or '%s'." % [path, bundled]}
	var content := FileAccess.get_file_as_string(path)
	var outputs: Array[String] = []
	var count := 0
	for raw in content.split("\n"):
		var line := raw.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var res := run_line(line)
		count += 1
		if not String(res.get("text", "")).is_empty():
			outputs.append(String(res["text"]))
		if not bool(res.get("ok", false)):
			return {"ok": false, "text": "Script '%s' stopped at line %d:\n%s" % [clean, count, "\n".join(outputs)]}
	return {"ok": true, "text": "Ran %d command(s) from %s." % [count, clean]}


func list_script_files() -> Array[String]:
	var seen: Dictionary = {}
	for dir_path: String in [SCRIPTS_DIR, BUNDLED_SCRIPTS_DIR]:
		var abs_dir := ProjectSettings.globalize_path(dir_path)
		if not DirAccess.dir_exists_absolute(abs_dir):
			continue
		var d := DirAccess.open(dir_path)
		if d == null:
			continue
		d.list_dir_begin()
		var entry := d.get_next()
		while entry != "":
			if not d.current_is_dir() and entry.ends_with(".txt"):
				seen[entry.trim_suffix(".txt")] = true
			entry = d.get_next()
		d.list_dir_end()
	var out: Array[String] = []
	for k: String in seen.keys():
		out.append(k)
	out.sort()
	return out
