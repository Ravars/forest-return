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

	_set_expanded(not start_folded)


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

	_populate_enemy_dropdown()
	_populate_encounter_dropdown()
	_rebuild_skill_buttons()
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


func _refresh_status() -> void:
	if _controller == null or status_label == null:
		return
	_update_encounter_buttons()
	var primary := _controller.get_primary_enemy()
	var state_str := String(primary.state_machine.get_current_state_name()) if (primary != null and primary.state_machine != null) else "None"
	var enc_status := _controller.get_encounter_status_text()
	if not enc_status.is_empty():
		status_label.text = "%s · Alive: %d · %s" % [enc_status, _controller.get_living_enemy_count(), state_str]
	else:
		status_label.text = "Alive: %d  ·  State: %s" % [_controller.get_living_enemy_count(), state_str]
