class_name DemoCompleteScreen
extends CanvasLayer
## Shown at the end of Floor 1 (after defeating The Harvester and boarding the elevator)
## in the Web Demo build instead of loading Floor 2.

signal play_again_pressed
signal return_to_tree_pressed
signal main_menu_pressed

const THEME_RES := preload("res://resources/ui/forest_return_theme.tres")
const BANNER_SCENE := preload("res://scenes/ui/components/ceremony_banner.tscn")
const POWER_ROW_SCENE := preload("res://scenes/ui/components/power_row.tscn")

var _banner: CeremonyBanner = null
var _panels: Array[Control] = []
var _rows: GridContainer = null
var _powers: VBoxContainer = null
var _no_powers: Label = null
var btn_play_again: Button = null
var btn_return_to_tree: Button = null
var btn_main_menu: Button = null


func _ready() -> void:
	layer = 40
	visible = false
	_build_ui()
	visibility_changed.connect(func() -> void:
		if visible:
			_open())


func _build_ui() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = THEME_RES
	add_child(root)

	var dimmer := ColorRect.new()
	dimmer.name = "Dimmer"
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.039, 0.043, 0.027, 0.88)
	root.add_child(dimmer)

	_banner = BANNER_SCENE.instantiate() as CeremonyBanner
	_banner.name = "Banner"
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.offset_left = -800.0
	_banner.offset_top = 48.0
	_banner.offset_right = 800.0
	_banner.offset_bottom = 268.0
	_banner.banner_title = "Demo Complete"
	_banner.subtitle = "You cleared Floor 1: The Trashbin and freed the plant inside The Harvester."
	_banner.accent_color = UITokens.ACCENT_VITAL_HP
	root.add_child(_banner)

	var row := HBoxContainer.new()
	row.name = "Row"
	row.anchor_left = 0.5
	row.anchor_top = 0.5
	row.anchor_right = 0.5
	row.anchor_bottom = 0.5
	row.offset_left = -690.0
	row.offset_top = -225.0
	row.offset_right = 690.0
	row.offset_bottom = 245.0
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 24)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(row)

	# Panel 1: Demo message & full version note
	var about_panel := PanelContainer.new()
	about_panel.name = "AboutDemo"
	about_panel.custom_minimum_size = Vector2(400, 0)
	row.add_child(about_panel)

	var about_col := VBoxContainer.new()
	about_col.alignment = BoxContainer.ALIGNMENT_CENTER
	about_col.add_theme_constant_override(&"separation", 14)
	about_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	about_panel.add_child(about_col)

	var about_head := Label.new()
	about_head.text = "WEB DEMO · FLOOR 1"
	about_head.theme_type_variation = &"MicroLabel"
	about_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about_col.add_child(about_head)

	var crown := TextureRect.new()
	crown.texture = preload("res://assets/ui/icon_ui_crown.svg")
	crown.custom_minimum_size = Vector2(0, 120)
	crown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	about_col.add_child(crown)

	var about_title := Label.new()
	about_title.text = "Thanks for Playing!"
	about_title.theme_type_variation = &"HeadingLabel"
	about_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about_title.add_theme_font_size_override(&"font_size", 36)
	about_col.add_child(about_title)

	var about_body := Label.new()
	about_body.text = "Floors 2–4 (Hydroponics, Conservatory & False Desert), their bosses, and additional enemies are available in the full Desktop and Android builds."
	about_body.theme_type_variation = &"MutedLabel"
	about_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about_col.add_child(about_body)

	# Panel 2: Run ledger
	var ledger_panel := PanelContainer.new()
	ledger_panel.name = "Ledger"
	ledger_panel.custom_minimum_size = Vector2(470, 0)
	row.add_child(ledger_panel)

	var ledger_col := VBoxContainer.new()
	ledger_col.add_theme_constant_override(&"separation", 18)
	ledger_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger_panel.add_child(ledger_col)

	var ledger_head := Label.new()
	ledger_head.text = "THIS RUN"
	ledger_head.theme_type_variation = &"MicroLabel"
	ledger_col.add_child(ledger_head)

	_rows = GridContainer.new()
	_rows.columns = 3
	_rows.add_theme_constant_override(&"h_separation", 16)
	_rows.add_theme_constant_override(&"v_separation", 14)
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger_col.add_child(_rows)

	# Panel 3: Powers grown
	var build_panel := PanelContainer.new()
	build_panel.name = "Build"
	build_panel.custom_minimum_size = Vector2(470, 0)
	row.add_child(build_panel)

	var build_col := VBoxContainer.new()
	build_col.add_theme_constant_override(&"separation", 18)
	build_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_panel.add_child(build_col)

	var build_head := Label.new()
	build_head.text = "WHAT YOU GREW"
	build_head.theme_type_variation = &"MicroLabel"
	build_col.add_child(build_head)

	_no_powers = Label.new()
	_no_powers.text = "No extra powers — a pure Floor 1 clear!"
	_no_powers.theme_type_variation = &"MutedLabel"
	_no_powers.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	build_col.add_child(_no_powers)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	build_col.add_child(scroll)

	_powers = VBoxContainer.new()
	_powers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_powers.add_theme_constant_override(&"separation", 10)
	scroll.add_child(_powers)

	_panels = [about_panel, ledger_panel, build_panel]

	# Bottom action buttons
	var buttons := HBoxContainer.new()
	buttons.name = "Buttons"
	buttons.anchor_left = 0.5
	buttons.anchor_top = 1.0
	buttons.anchor_right = 0.5
	buttons.anchor_bottom = 1.0
	buttons.offset_left = -460.0
	buttons.offset_top = -130.0
	buttons.offset_right = 460.0
	buttons.offset_bottom = -58.0
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 20)
	root.add_child(buttons)

	btn_play_again = Button.new()
	btn_play_again.name = "PlayAgain"
	btn_play_again.text = "Play Floor 1 Again"
	btn_play_again.custom_minimum_size = Vector2(280, 64)
	btn_play_again.pressed.connect(_answer.bind(play_again_pressed))
	buttons.add_child(btn_play_again)

	btn_return_to_tree = Button.new()
	btn_return_to_tree.name = "ReturnToTree"
	btn_return_to_tree.text = "Return to Mother Tree"
	btn_return_to_tree.custom_minimum_size = Vector2(280, 64)
	btn_return_to_tree.pressed.connect(_answer.bind(return_to_tree_pressed))
	buttons.add_child(btn_return_to_tree)

	btn_main_menu = Button.new()
	btn_main_menu.name = "MainMenu"
	btn_main_menu.text = "Main Menu"
	btn_main_menu.custom_minimum_size = Vector2(220, 64)
	btn_main_menu.pressed.connect(_answer.bind(main_menu_pressed))
	buttons.add_child(btn_main_menu)


func _open() -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_CONFIRM, -2.0)
	_fill()
	_banner.appear()
	for i in _panels.size():
		var panel := _panels[i]
		panel.modulate.a = 0.0
		var tween := create_tween()
		tween.tween_interval(0.35 + 0.14 * i)
		tween.tween_property(panel, ^"modulate:a", 1.0, 0.3)
	btn_play_again.grab_focus()


func _fill() -> void:
	for child in _rows.get_children() + _powers.get_children():
		child.queue_free()
	for line: Array in [
		[preload("res://assets/ui/icon_ui_clock.svg"), "Time", RunStats.time_text()],
		[preload("res://assets/ui/icon_ui_door.svg"), "Rooms cleared", str(RunStats.rooms)],
		[preload("res://assets/ui/icon_skull_nemesis.svg"), "Robots broken", str(RunStats.kills)],
		[preload("res://assets/ui/icon_ui_crown.svg"), "Bosses beaten", str(RunStats.bosses)],
		[preload("res://assets/ui/icon_scrap.svg"), "Scrap found", str(RunStats.scrap_found)],
		[preload("res://assets/ui/icon_seed.svg"), "Seeds freed", str(RunStats.seeds_found)],
	]:
		var icon := TextureRect.new()
		icon.texture = line[0]
		icon.custom_minimum_size = Vector2(40, 40)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_rows.add_child(icon)
		var what := Label.new()
		what.text = line[1]
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_rows.add_child(what)
		var value := Label.new()
		value.text = line[2]
		value.theme_type_variation = &"NumberLabel"
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_rows.add_child(value)
	var players := CoopPlayerSpawner.get_all_players(self)
	var count := 0
	for player in players:
		for entry in RunPowers.get_owned(player.player_index):
			var power: PowerData = entry["power"]
			var row := POWER_ROW_SCENE.instantiate()
			_powers.add_child(row)
			(row.get_node(^"Socket") as BoonSocket).configure(
				power.icon,
				UITokens.Rarity.SYMBIOSIS if power.is_combined() else entry["level"] - 1,
				entry["level"]
			)
			(row.get_node(^"Text/Title") as Label).text = UITokens.as_name(power.title)
			(row.get_node(^"Text/About") as Label).text = "Player %d" % (player.player_index + 1) if players.size() > 1 else "Level %d" % entry["level"]
			count += 1
	_no_powers.visible = count == 0
	(_powers.get_parent() as Control).visible = count > 0


func _answer(what: Signal) -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_CONFIRM, -2.5)
	what.emit()
