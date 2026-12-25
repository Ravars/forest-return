class_name PowerTestPanel
extends CanvasLayer
## Test panel for run powers and rewards, in every gameplay scene. F2 opens it.
## Its buttons never take keyboard focus, so the game can be played with the panel open.

const WIDTH := 680.0

var rewards: RunRewardFlow
var open_on_start: bool = false
var tryout: PowerTryout

var _panel: PanelContainer
var _list: VBoxContainer
var _status: Label
var _player_index: int = 0
var _player_button: Button
var _form_button: Button
var _rows: Dictionary = {} # power id -> {"buttons": Array[Button], "count": Label}
var _counts: Dictionary = {}
var _powers: PlayerPowers = null
var _seen_revision: int = -1


func _ready() -> void:
	layer = 49
	tryout = PowerTryout.new()
	add_child(tryout)
	_build()
	_panel.visible = false
	if open_on_start:
		toggle()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F2:
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	_panel.visible = not _panel.visible


func is_open() -> bool:
	return _panel.visible


## How often a power has gone off since the count was last reset.
func get_count(id: StringName) -> int:
	return _counts.get(id, 0)


func reset_counts() -> void:
	_counts.clear()
	for id: StringName in _rows:
		(_rows[id]["count"] as Label).text = ""


func get_player() -> PlayerTank:
	return CoopPlayerSpawner.find_player_by_index(self, _player_index)


func try_power(id: StringName) -> void:
	_status.text = "Trying %s" % PowerCatalog.find(id).title.capitalize()
	tryout.try_power(get_player(), id)


func random_build() -> void:
	var player := get_player()
	if player == null:
		return
	for i in range(5):
		var offers := RunPowers.roll_offers(_player_index, player.stats.form_id)
		if not offers.is_empty():
			RunPowers.set_level(_player_index, offers[0]["power"].id, offers[0]["level"])


func _process(_delta: float) -> void:
	var player := get_player()
	var powers := PlayerPowers.of(player) if player != null else null
	if powers != _powers:
		_powers = powers
		if powers != null and not powers.power_triggered.is_connected(_on_power_triggered):
			powers.power_triggered.connect(_on_power_triggered)
	if not _panel.visible:
		return
	if player != null:
		_form_button.text = "Form: %s" % String(PlayerForms.INFO[player.stats.form_id]["title"]).capitalize()
	_player_button.visible = CoopPlayerSpawner.get_all_players(self).size() > 1
	if _seen_revision != RunPowers.revision:
		_seen_revision = RunPowers.revision
		_refresh_levels()


func _on_power_triggered(id: StringName) -> void:
	_counts[id] = get_count(id) + 1
	var label: Label = _rows[id]["count"]
	label.text = "×%d" % _counts[id]
	label.modulate = Color(2.0, 2.0, 2.0)
	create_tween().tween_property(label, ^"modulate", Color.WHITE, 0.4)


func _refresh_levels() -> void:
	for id: StringName in _rows:
		var level := RunPowers.level_of(_player_index, id)
		var buttons: Array = _rows[id]["buttons"]
		for i in buttons.size():
			(buttons[i] as Button).set_pressed_no_signal(i == level)
		(_rows[id]["title"] as Label).modulate.a = 1.0 if level > 0 else 0.6


# --- Building the panel ---------------------------------------------------

func _build() -> void:
	var root := Control.new()
	root.theme = load("res://resources/ui/forest_return_theme.tres")
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -WIDTH - 16.0
	_panel.offset_right = -16.0
	_panel.offset_top = 72.0
	_panel.offset_bottom = -150.0
	_panel.add_theme_stylebox_override("panel", UITokens.make_panel_style(Color(0.10, 0.11, 0.10, 0.95), UITokens.ACCENT_BRASS, 2, 6, 14, 10))
	root.add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_panel.add_child(column)

	var top := _row(column)
	var title := _label(top, "POWERS & REWARDS", 18, UITokens.ACCENT_LANTERN_GLOW)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_player_button = _button(top, "Player 1", func() -> void:
		_player_index = 1 - _player_index
		_player_button.text = "Player %d" % (_player_index + 1)
		_seen_revision = -1)
	_button(top, "Close  F2", toggle)

	var build := _row(column)
	_form_button = _button(build, "Form", _swap_form)
	_button(build, "Random build", random_build)
	_button(build, "All at max", func() -> void:
		for power in PowerCatalog.all():
			RunPowers.set_level(_player_index, power.id, power.max_level()))
	_button(build, "Remove all", func() -> void:
		for power in PowerCatalog.all():
			RunPowers.set_level(_player_index, power.id, 0))
	_button(build, "Reset counts", reset_counts)

	var options := _row(column)
	_toggle(options, "Keep powers after death", RunPowers.keep_between_runs, func(on: bool) -> void: RunPowers.keep_between_runs = on)
	_toggle(options, "Enemies don't attack", false, func(on: bool) -> void: tryout.hold_attacks = on)

	var drop := _row(column)
	_label(drop, "Drop reward", 13, UITokens.TEXT_SECONDARY)
	for id: StringName in RunRewards.INFO:
		var info: Dictionary = RunRewards.INFO[id]
		var button := _button(drop, "", _drop_reward.bind(id))
		button.custom_minimum_size = Vector2(46, 40)
		var icon := TextureRect.new()
		icon.texture = info["icon"]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
		button.add_child(icon)
		button.tooltip_text = String(info["title"]).capitalize()
	_button(drop, "Clear room", _clear_room)
	var rats := _row(column)
	_label(rats, "Rats", 13, UITokens.TEXT_SECONDARY)
	_button(rats, "+100 scrap", func() -> void: RunPowers.scrap += 100)
	_button(rats, "+10 seeds", func() -> void: RunPowers.seeds += 10)
	_button(rats, "Go to a hideout", _go_to_hideout)
	_button(rats, "Lose half health", func() -> void:
		var health := get_player().health
		health.current_health = maxf(health.current_health * 0.5, 1.0)
		health.health_changed.emit(health.current_health, health.max_health))
	_button(rats, "Drop charms", func() -> void:
		for id: StringName in RunCharms.INFO:
			RunPowers.add_charm(_player_index, id, -99))

	var hub := get_tree().get_first_node_in_group(&"hub_life") as HubLife
	if hub != null:
		_build_hub_row(_row(column), hub)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 3)
	scroll.add_child(_list)
	var section := ""
	for power in PowerCatalog.all():
		var name_of := "COMBINED" if power.is_combined() else power.family.to_upper()
		if name_of != section:
			section = name_of
			_label(_list, section, 13, UITokens.ACCENT_SEED if power.is_combined() else RunRewards.INFO[StringName(power.family)]["color"])
		_add_power(power)
	_status = _label(column, "Pick a level, or press Try to see a power work.", 13, UITokens.TEXT_SECONDARY)


func _build_hub_row(row: HBoxContainer, hub: HubLife) -> void:
	_label(row, "Hub", 13, UITokens.TEXT_SECONDARY)
	_button(row, "Clear next area", hub.clear_next)
	_button(row, "Plant all beds", hub.plant_all)
	_button(row, "A run goes by", func() -> void:
		HubGarden.grow_all()
		hub.show_garden(true))
	_button(row, "Bury it again", func() -> void:
		HubGarden.reset()
		get_tree().reload_current_scene())


func _add_power(power: PowerData) -> void:
	var line := _row(_list)
	var title := _label(line, power.title.capitalize(), 16, UITokens.TEXT_PRIMARY)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var count := _label(line, "", 14, UITokens.ACCENT_BRASS_GLOW)
	var buttons: Array[Button] = []
	for level in range(power.max_level() + 1):
		var button := _button(line, "Off" if level == 0 else str(level), func() -> void:
			RunPowers.set_level(_player_index, power.id, level)
			_seen_revision = -1)
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(38, 0)
		buttons.append(button)
	_button(line, "Try", try_power.bind(power.id))
	var about := _label(_list, power.describe(1) if power.max_level() == 1 else _all_levels(power), 12, UITokens.TEXT_SECONDARY)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows[power.id] = {"buttons": buttons, "count": count, "title": title}


func _all_levels(power: PowerData) -> String:
	var parts: Array[String] = []
	for value in power.values:
		parts.append(String.num(value, 1).trim_suffix(".0"))
	return power.description.replace("{v}", "/".join(parts))


func _swap_form() -> void:
	var player := get_player()
	if player == null or player.health.is_dead:
		return
	PlayerForms.story_locks = false
	PlayerForms.swap(player, PlayerForms.select_next(_player_index) if player.stats.form_id == PlayerForms.get_selected(_player_index) else PlayerForms.get_selected(_player_index))


func _drop_reward(id: StringName) -> void:
	rewards.add_reward(id)
	_status.text = "Dropped %s beside the player" % String(RunRewards.INFO[id]["title"]).capitalize()


func _clear_room() -> void:
	if rewards.room_manager == null:
		_status.text = "There are no rooms to clear in this scene"
		return
	rewards.room_manager.force_win_current_room()
	_status.text = "Room cleared: the reward is down and the doors show the next ones"


func _go_to_hideout() -> void:
	if rewards.room_manager == null or rewards.room_manager.room_pool.pick_random_hideout_room() == null:
		_status.text = "This scene has no rat hideouts"
		return
	rewards.room_manager.load_hideout_room()
	_status.text = "In a hideout: walk up to a rat with a sign"


func _row(to: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	to.add_child(row)
	return row


func _label(to: Control, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	to.add_child(label)
	return label


func _button(to: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 13)
	button.pressed.connect(action)
	to.add_child(button)
	return button


func _toggle(to: Control, text: String, on: bool, action: Callable) -> void:
	var check := CheckBox.new()
	check.text = text
	check.button_pressed = on
	check.focus_mode = Control.FOCUS_NONE
	check.add_theme_font_size_override("font_size", 13)
	check.toggled.connect(action)
	to.add_child(check)
