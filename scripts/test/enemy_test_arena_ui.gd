class_name EnemyTestArenaUI
extends CanvasLayer
## Collapsible interactive control panel for EnemyTestArena.
## Provides enemy cycling/selection, multi-spawning, heal/reset actions, God Mode,
## and dynamically generated skill-trigger buttons for whichever enemy is spawned.

@onready var btn_toggle_panel: Button = $Root/BtnTogglePanel
@onready var panel: PanelContainer = $Root/Panel
@onready var btn_prev: Button = $Root/Panel/Margin/VBox/SelectorRow/BtnPrev
@onready var enemy_option: OptionButton = $Root/Panel/Margin/VBox/SelectorRow/EnemyOption
@onready var btn_next: Button = $Root/Panel/Margin/VBox/SelectorRow/BtnNext
@onready var btn_replace: Button = $Root/Panel/Margin/VBox/SpawnRow/BtnReplace
@onready var btn_spawn_more: Button = $Root/Panel/Margin/VBox/SpawnRow/BtnSpawnMore
@onready var btn_clear: Button = $Root/Panel/Margin/VBox/SpawnRow/BtnClear
@onready var btn_prev_encounter: Button = $Root/Panel/Margin/VBox/EncounterSelectorRow/BtnPrevEncounter
@onready var encounter_option: OptionButton = $Root/Panel/Margin/VBox/EncounterSelectorRow/EncounterOption
@onready var btn_next_encounter: Button = $Root/Panel/Margin/VBox/EncounterSelectorRow/BtnNextEncounter
@onready var btn_spawn_encounter: Button = $Root/Panel/Margin/VBox/EncounterActionRow/BtnSpawnEncounter
@onready var btn_clear_wave: Button = $Root/Panel/Margin/VBox/EncounterActionRow/BtnClearWave
@onready var btn_heal_player: Button = $Root/Panel/Margin/VBox/VitalsRow/BtnHealPlayer
@onready var btn_heal_enemies: Button = $Root/Panel/Margin/VBox/VitalsRow/BtnHealEnemies
@onready var btn_reset_all: Button = $Root/Panel/Margin/VBox/UtilityRow/BtnResetAll
@onready var btn_god_mode: Button = $Root/Panel/Margin/VBox/UtilityRow/BtnGodMode
@onready var status_label: Label = $Root/Panel/Margin/VBox/StatusLabel
@onready var skills_vbox: VBoxContainer = $Root/Panel/Margin/VBox/SkillsScroll/SkillsVBox
@onready var btn_main_menu: Button = $Root/Panel/Margin/VBox/BtnMainMenu

var _controller: EnemyTestArenaController = null
## The Power Test Arena keeps this panel folded, so the power icons behind it can be seen.
@export var start_folded: bool = false

var _is_expanded: bool = true
var _queue_preview_label: Label = null
var _btn_next_wave: Button = null
var _btn_restart_queue: Button = null
var _btn_clear_queue: Button = null
var _btn_save_wave: Button = null
var _floating_next_banner: Button = null


func _ready() -> void:
	layer = 38
	panel.add_theme_stylebox_override(
		"panel",
		UITokens.make_panel_style(Color(0.10, 0.11, 0.10, 0.92), UITokens.ACCENT_BRASS, 2, 6, 12, 10)
	)

	btn_toggle_panel.pressed.connect(_on_toggle_panel_pressed)
	btn_prev.pressed.connect(func() -> void:
		if _controller != null:
			_controller.select_prev_enemy(true))
	btn_next.pressed.connect(func() -> void:
		if _controller != null:
			_controller.select_next_enemy(true))
	enemy_option.item_selected.connect(func(idx: int) -> void:
		if _controller != null:
			_controller.select_enemy(idx, true))
	btn_replace.pressed.connect(func() -> void:
		if _controller != null:
			_controller.spawn_selected_replace())
	btn_spawn_more.pressed.connect(func() -> void:
		if _controller != null:
			_controller.spawn_more_same())
	btn_clear.pressed.connect(func() -> void:
		if _controller != null:
			_controller.clear_all_enemies())
	btn_prev_encounter.pressed.connect(func() -> void:
		if _controller != null:
			_controller.select_prev_encounter(false))
	btn_next_encounter.pressed.connect(func() -> void:
		if _controller != null:
			_controller.select_next_encounter(false))
	encounter_option.item_selected.connect(func(idx: int) -> void:
		if _controller != null:
			_controller.select_encounter(idx, false))
	btn_spawn_encounter.pressed.connect(func() -> void:
		if _controller != null:
			_controller.spawn_selected_encounter())
	btn_clear_wave.pressed.connect(func() -> void:
		if _controller != null:
			var n := _controller.clear_current_wave()
			_set_status("Cleared %d wave enemy(ies)" % n))
	btn_heal_player.pressed.connect(func() -> void:
		if _controller != null:
			_controller.heal_player()
			_set_status("Player healed to full HP"))
	btn_heal_enemies.pressed.connect(func() -> void:
		if _controller != null:
			var n := _controller.heal_all_enemies()
			_set_status("Healed %d active enemy(ies)" % n))
	btn_reset_all.pressed.connect(func() -> void:
		if _controller != null:
			_controller.reset_everything()
			_set_status("Arena reset"))
	btn_god_mode.pressed.connect(_on_god_mode_pressed)
	btn_main_menu.pressed.connect(func() -> void:
		if _controller != null:
			_controller.return_to_main_menu())

	_build_wave_queue_ui()
	_set_expanded(not start_folded)


func _unhandled_input(event: InputEvent) -> void:
	if _controller == null:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if (event as InputEventKey).keycode == KEY_N and _controller.has_next_queued_wave():
			if _controller.next_queued_wave():
				get_viewport().set_input_as_handled()


func _build_wave_queue_ui() -> void:
	var vbox := $Root/Panel/Margin/VBox as VBoxContainer
	if vbox == null:
		return

	var sep := HSeparator.new()
	var title := Label.new()
	title.text = "WAVE QUEUE (CHALLENGE)"
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", UITokens.ACCENT_BRASS)

	var build_row := HBoxContainer.new()
	build_row.add_theme_constant_override("separation", 6)

	var btn_add := Button.new()
	btn_add.text = "+ Add Enemy"
	btn_add.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_add.pressed.connect(func() -> void:
		if _controller != null:
			var n := _controller.add_selected_to_draft_wave()
			_set_status("Draft wave: %d enemy(ies)" % n))

	_btn_save_wave = Button.new()
	_btn_save_wave.text = "Save Wave"
	_btn_save_wave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_save_wave.pressed.connect(func() -> void:
		if _controller != null:
			var total := _controller.commit_draft_wave()
			_set_status("Queued wave #%d" % total))

	var btn_q_enc := Button.new()
	btn_q_enc.text = "+ Encounter"
	btn_q_enc.tooltip_text = "Queue all waves from the selected encounter"
	btn_q_enc.pressed.connect(func() -> void:
		if _controller != null:
			var total := _controller.queue_selected_encounter()
			_set_status("Queue now has %d wave(s)" % total))

	build_row.add_child(btn_add)
	build_row.add_child(_btn_save_wave)
	build_row.add_child(btn_q_enc)

	var run_row := HBoxContainer.new()
	run_row.add_theme_constant_override("separation", 6)

	_btn_next_wave = Button.new()
	_btn_next_wave.text = "▶ Next Wave [N]"
	_btn_next_wave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_next_wave.pressed.connect(func() -> void:
		if _controller != null:
			_controller.next_queued_wave())

	_btn_restart_queue = Button.new()
	_btn_restart_queue.text = "↺ Restart"
	_btn_restart_queue.pressed.connect(func() -> void:
		if _controller != null:
			_controller.restart_wave_queue())

	_btn_clear_queue = Button.new()
	_btn_clear_queue.text = "Clear"
	_btn_clear_queue.pressed.connect(func() -> void:
		if _controller != null:
			_controller.clear_wave_queue())

	run_row.add_child(_btn_next_wave)
	run_row.add_child(_btn_restart_queue)
	run_row.add_child(_btn_clear_queue)

	_queue_preview_label = Label.new()
	_queue_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_queue_preview_label.add_theme_font_size_override("font_size", 11)
	_queue_preview_label.add_theme_color_override("font_color", Color(0.84, 0.90, 0.85, 0.95))
	_queue_preview_label.text = "(Queue empty — Add enemies or Queue Encounter)"

	# Insert right before StatusLabel so it sits above skills and stays easy to reach.
	var insert_idx := status_label.get_index() if status_label != null else vbox.get_child_count()
	for node in [sep, title, build_row, run_row, _queue_preview_label]:
		vbox.add_child(node)
		vbox.move_child(node, insert_idx)
		insert_idx += 1

	# Floating top-center Next Wave banner (visible even when panel is collapsed!).
	var root_ctrl := $Root as Control
	if root_ctrl != null:
		_floating_next_banner = Button.new()
		_floating_next_banner.name = "BtnFloatingNextWave"
		_floating_next_banner.text = "WAVE CLEARED — PRESS [N] FOR NEXT WAVE ▶"
		_floating_next_banner.visible = false
		_floating_next_banner.anchor_left = 0.5
		_floating_next_banner.anchor_right = 0.5
		_floating_next_banner.anchor_top = 0.0
		_floating_next_banner.anchor_bottom = 0.0
		_floating_next_banner.offset_left = -210.0
		_floating_next_banner.offset_right = 210.0
		_floating_next_banner.offset_top = 18.0
		_floating_next_banner.offset_bottom = 58.0
		_floating_next_banner.pressed.connect(func() -> void:
			if _controller != null:
				_controller.next_queued_wave())
		root_ctrl.add_child(_floating_next_banner)


func bind_controller(controller: EnemyTestArenaController) -> void:
	_controller = controller
	if _controller == null:
		return
	if not _controller.selection_changed.is_connected(_on_selection_changed):
		_controller.selection_changed.connect(_on_selection_changed)
	if not _controller.enemies_changed.is_connected(_on_enemies_changed):
		_controller.enemies_changed.connect(_on_enemies_changed)
	if not _controller.encounter_selection_changed.is_connected(_on_encounter_selection_changed):
		_controller.encounter_selection_changed.connect(_on_encounter_selection_changed)
	if not _controller.encounter_state_changed.is_connected(_on_encounter_state_changed):
		_controller.encounter_state_changed.connect(_on_encounter_state_changed)
	if not _controller.wave_queue_changed.is_connected(_refresh_wave_queue_ui):
		_controller.wave_queue_changed.connect(_refresh_wave_queue_ui)

	_populate_enemy_dropdown()
	_populate_encounter_dropdown()
	_rebuild_skill_buttons()
	_refresh_wave_queue_ui()
	_refresh_status()


func _process(_delta: float) -> void:
	if _controller == null or not _is_expanded:
		return
	_refresh_status()


func _populate_enemy_dropdown() -> void:
	enemy_option.clear()
	if _controller == null or _controller.catalog == null:
		return
	for entry in _controller.catalog.entries:
		enemy_option.add_item(entry.display_name)
	if enemy_option.item_count > 0:
		enemy_option.select(clampi(_controller.selected_index, 0, enemy_option.item_count - 1))


func _populate_encounter_dropdown() -> void:
	encounter_option.clear()
	if _controller == null:
		return
	for label in _controller.get_encounter_labels():
		encounter_option.add_item(label)
	var has_encounters := encounter_option.item_count > 0
	btn_spawn_encounter.disabled = not has_encounters
	btn_prev_encounter.disabled = not has_encounters
	btn_next_encounter.disabled = not has_encounters
	if has_encounters:
		encounter_option.select(clampi(_controller.selected_encounter_index, 0, encounter_option.item_count - 1))
	_update_encounter_buttons()


func _rebuild_skill_buttons() -> void:
	for child in skills_vbox.get_children():
		child.queue_free()

	if _controller == null:
		return

	var states := _controller.get_available_skill_states()
	if states.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "(No active enemy)"
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		skills_vbox.add_child(empty_lbl)
		return

	for state_name in states:
		var btn := Button.new()
		btn.text = "Use: %s" % String(state_name)
		btn.custom_minimum_size = Vector2(0, 34)
		btn.pressed.connect(_on_skill_button_pressed.bind(state_name))
		skills_vbox.add_child(btn)


func _on_skill_button_pressed(state_name: StringName) -> void:
	if _controller == null:
		return
	var count := _controller.trigger_skill_on_enemies(state_name)
	_set_status("Triggered %s on %d enemy(ies)" % [String(state_name), count])


func _on_selection_changed(index: int, _entry: EnemyTestEntry) -> void:
	if index >= 0 and index < enemy_option.item_count:
		enemy_option.select(index)


func _on_encounter_selection_changed(index: int, _label: String) -> void:
	if index >= 0 and index < encounter_option.item_count:
		encounter_option.select(index)


func _on_encounter_state_changed(_summary: String) -> void:
	_update_encounter_buttons()
	_refresh_status()


func _update_encounter_buttons() -> void:
	if btn_clear_wave == null or _controller == null:
		return
	var wave_active := (
		_controller.wave_director != null
		and _controller.wave_director.state == RoomWaveDirector.DirectorState.WAVE_ACTIVE
	)
	btn_clear_wave.disabled = not wave_active


func _on_enemies_changed(_active_count: int) -> void:
	_rebuild_skill_buttons()
	_refresh_status()


func _on_toggle_panel_pressed() -> void:
	_set_expanded(not _is_expanded)


func _set_expanded(expanded: bool) -> void:
	_is_expanded = expanded
	panel.visible = _is_expanded
	btn_toggle_panel.text = "TEST PANEL ▴" if _is_expanded else "TEST PANEL ▾"


func _on_god_mode_pressed() -> void:
	if _controller == null:
		return
	var next_val := not _controller.player_god_mode
	_controller.set_player_invulnerable(next_val)
	btn_god_mode.text = "God Mode: ON" if next_val else "God Mode: OFF"


func _set_status(msg: String) -> void:
	if status_label != null:
		status_label.text = msg


func _refresh_wave_queue_ui() -> void:
	if _controller == null:
		return
	if _queue_preview_label != null:
		_queue_preview_label.text = _controller.get_wave_queue_preview_lines()
	var has_next := _controller.has_next_queued_wave()
	var has_any := not _controller.wave_queue.is_empty() or not _controller.draft_wave.is_empty()
	if _btn_next_wave != null:
		_btn_next_wave.disabled = not has_next
		if _controller.queue_cursor < 0:
			_btn_next_wave.text = "▶ Start Queue [N]"
		else:
			_btn_next_wave.text = "▶ Next Wave [N]"
	if _btn_save_wave != null:
		_btn_save_wave.disabled = _controller.draft_wave.is_empty()
	if _btn_restart_queue != null:
		_btn_restart_queue.disabled = not has_any
	if _btn_clear_queue != null:
		_btn_clear_queue.disabled = not has_any
	if _floating_next_banner != null:
		var show_banner := _controller.queue_cursor >= 0 and _controller.queue_wave_cleared and has_next
		_floating_next_banner.visible = show_banner
		if show_banner:
			_floating_next_banner.text = "WAVE %d/%d CLEARED — NEXT WAVE [N] ▶" % [_controller.queue_cursor + 1, _controller.wave_queue.size()]


func _refresh_status() -> void:
	if _controller == null or status_label == null:
		return
	_update_encounter_buttons()
	_refresh_wave_queue_ui()
	var primary := _controller.get_primary_enemy()
	var state_str := String(primary.state_machine.get_current_state_name()) if (primary != null and primary.state_machine != null) else "None"
	var queue_status := _controller.get_wave_queue_status_text()
	var enc_status := _controller.get_encounter_status_text()
	if not queue_status.is_empty():
		status_label.text = "%s · Alive: %d" % [queue_status, _controller.get_living_enemy_count()]
	elif not enc_status.is_empty():
		status_label.text = "%s · Alive: %d · %s" % [enc_status, _controller.get_living_enemy_count(), state_str]
	else:
		status_label.text = "Alive: %d  ·  State: %s" % [_controller.get_living_enemy_count(), state_str]
