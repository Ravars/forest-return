class_name HudScreen
extends CanvasLayer
## Translated Combat HUD & Boss Arena screen (from Stitch mockup `hud-boss-arena`).
## Connects cleanly to PlayerTank and any boss HealthComponent via signals.

signal config_button_pressed

@export var show_backdrop_preview: bool = true

@onready var _preview_backdrop: ColorRect = $PreviewBackdrop
@onready var _top_right: MarginContainer = $Root/TopRight
@onready var _room_label: Label = $Root/TopRight/TopRightRow/RoomLabel
@onready var _config_button: Button = $Root/TopRight/TopRightRow/BtnConfig
@onready var _boss_container: VBoxContainer = $Root/BossContainer
@onready var _boss_name_label: Label = $Root/BossContainer/BossNameLabel
@onready var _boss_gauge: GlassGauge = $Root/BossContainer/BossGauge
@onready var _hp_gauge: GlassGauge = $Root/BottomLeft/VitalsRow/HPGauge
@onready var _special_slot: AbilitySlot = $Root/BottomLeft/VitalsRow/Cooldowns/SpecialSlot
@onready var _heavy_slot: AbilitySlot = $Root/BottomLeft/VitalsRow/Cooldowns/HeavySlot
@onready var _scrap_counter: CurrencyCounter = $Root/BottomRight/ScrapCounter
@onready var _seed_counter: CurrencyCounter = $Root/BottomRight/SeedCounter
@onready var _context_pill: PromptPill = $Root/BottomCenter/ContextPill
@onready var _dash_pips: HBoxContainer = $Root/DashArc/DashPips
@onready var _revive_row: HBoxContainer = $Root/BottomLeft/ReviveRow
@onready var _boon_col: VBoxContainer = $Root/LeftBoonColumn
@onready var _bottom_left: VBoxContainer = $Root/BottomLeft
@onready var _bottom_right: VBoxContainer = $Root/BottomRight
@onready var _dash_arc: VBoxContainer = $Root/DashArc

const ICON_PLANT := preload("res://assets/ui/icon_plant_core.svg")
const ICON_DASH := preload("res://assets/ui/icon_dash.svg")
const ICON_HAMMER := preload("res://assets/ui/icon_hammer.svg")
const ICON_MASK := preload("res://assets/ui/icon_mask.svg")
const ICON_SCRAP := preload("res://assets/ui/icon_scrap.svg")
const ICON_SEED := preload("res://assets/ui/icon_seed.svg")
const ICON_REVIVE := preload("res://assets/ui/icon_revive.svg")

var _bound_player: PlayerTank = null
var _bound_player2: PlayerTank = null
var _bound_boss_health: HealthComponent = null
var _last_ready_pips: int = -1
var _powers_revision: int = -1
var _extra_sockets: GridContainer = null
var _last_special_cd: float = -1.0
var _pip_style_filled: StyleBoxFlat = null
var _pip_style_empty: StyleBoxFlat = null
var _shows_run: bool = false
var _shown_scrap: float = 0.0
var _p2_panel: PanelContainer = null
var _p2_hp_bar: ProgressBar = null
var _p2_hp_label: Label = null


func _ready() -> void:
	_preview_backdrop.visible = show_backdrop_preview
	_pip_style_filled = UITokens.make_panel_style(UITokens.ACCENT_SPIRIT_CYAN, UITokens.INK_OUTLINE, 2, 8, 0, 0)
	_pip_style_empty = UITokens.make_panel_style(UITokens.SURFACE_OBSIDIAN, UITokens.ACCENT_RUST, 2, 8, 0, 0)
	_apply_default_mockup_state()
	if _config_button != null and not _config_button.pressed.is_connected(_on_config_button_pressed):
		_config_button.pressed.connect(_on_config_button_pressed)


func _on_config_button_pressed() -> void:
	config_button_pressed.emit()


## Real scrap and seeds instead of the mock-up numbers.
func show_run_money() -> void:
	_shows_run = true
	_seed_counter.amount = RunPowers.seeds
	_shown_scrap = RunPowers.scrap
	_scrap_counter.amount = RunPowers.scrap
	_show_charms(0)


## Charms of the run above the health bar: one icon per kind, with its count.
func _show_charms(player_index: int) -> void:
	for child in _revive_row.get_children():
		child.queue_free()
	for id: StringName in RunCharms.INFO:
		var count := RunPowers.charm_count(player_index, id)
		if count == 0:
			continue
		var icon := TextureRect.new()
		icon.texture = RunCharms.INFO[id]["icon"]
		icon.custom_minimum_size = Vector2(28, 28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_revive_row.add_child(icon)
		if count > 1:
			var label := Label.new()
			label.text = "×%d" % count
			label.add_theme_font_size_override("font_size", 15)
			label.add_theme_color_override("font_color", RunCharms.INFO[id]["color"])
			_revive_row.add_child(label)


func _process(delta: float) -> void:
	if _shows_run and _seed_counter.amount != RunPowers.seeds:
		_seed_counter.amount = RunPowers.seeds
	if _shows_run and RunPowers.scrap == 0:
		_shown_scrap = 0.0
		_scrap_counter.amount = 0
	elif _shows_run and int(_shown_scrap) != RunPowers.scrap:
		_shown_scrap = move_toward(_shown_scrap, RunPowers.scrap, maxf(absf(RunPowers.scrap - _shown_scrap) * 6.0, 20.0) * delta)
		_scrap_counter.amount = roundi(_shown_scrap)
	if _bound_player == null or not is_instance_valid(_bound_player):
		return
	if _powers_revision != RunPowers.revision:
		_powers_revision = RunPowers.revision
		show_powers(RunPowers.get_owned(_bound_player.player_index))
		if _shows_run:
			_show_charms(_bound_player.player_index)
	var spec_cd: float = _bound_player._special_cooldown_remaining
	if not is_equal_approx(spec_cd, _last_special_cd):
		_last_special_cd = spec_cd
		_special_slot.cooldown_remaining = spec_cd
	var pips := _bound_player.get_dash_pips()
	if pips.x != _last_ready_pips:
		update_dash_pips(pips.x)


func bind_player(player: PlayerTank) -> void:
	_bound_player = player
	if player == null or player.health == null:
		return
	if not player.health.health_changed.is_connected(_on_player_health_changed):
		player.health.health_changed.connect(_on_player_health_changed)
	_on_player_health_changed(player.health.current_health, player.health.max_health)
	_show_form(player)


## Fills the sockets on the left edge. The last one is kept for the mask; more than five powers
## continue in a second block beside them.
func show_powers(owned: Array[Dictionary]) -> void:
	var sockets := _boon_col.get_children().slice(0, 5)
	(_boon_col.get_child(5) as BoonSocket).filled = false
	if _extra_sockets == null:
		_extra_sockets = GridContainer.new()
		_extra_sockets.columns = 2
		_extra_sockets.add_theme_constant_override("h_separation", 8)
		_extra_sockets.add_theme_constant_override("v_separation", 8)
		_boon_col.get_parent().add_child(_extra_sockets)
	while _extra_sockets.get_child_count() + 5 < owned.size():
		var extra := (load("res://scenes/ui/components/boon_socket.tscn") as PackedScene).instantiate() as BoonSocket
		# As wide as the ones in the column, whose level text sits at the right end.
		extra.custom_minimum_size.x = _boon_col.size.x
		_extra_sockets.add_child(extra)
	_extra_sockets.position = _boon_col.position + Vector2(_boon_col.size.x + 8.0, 0.0)
	sockets.append_array(_extra_sockets.get_children())
	for i in sockets.size():
		var socket := sockets[i] as BoonSocket
		if i < owned.size():
			var power: PowerData = owned[i]["power"]
			var level: int = owned[i]["level"]
			socket.configure(power.icon, UITokens.Rarity.SYMBIOSIS if power.is_combined() else level - 1, level, true)
		else:
			socket.filled = false
		socket.visible = i < 5 or i < owned.size()


## Dash name, pip count and heavy icon follow the form being played.
func _show_form(player: PlayerTank) -> void:
	_heavy_slot.icon_texture = player.stats.heavy_icon if player.stats.heavy_icon != null else ICON_HAMMER
	var label := _dash_arc.get_node_or_null(^"DashHint") as Label
	if label != null:
		label.text = "%s [SPACE]" % player.stats.dash_label
	var pips := player.get_dash_pips()
	for i in _dash_pips.get_child_count():
		(_dash_pips.get_child(i) as CanvasItem).visible = i < pips.y
	update_dash_pips(pips.x)


func bind_second_player(player2: PlayerTank) -> void:
	_bound_player2 = player2
	if player2 == null or player2.health == null:
		if _p2_panel != null:
			_p2_panel.visible = false
		return
	_ensure_p2_panel()
	_p2_panel.visible = true
	if not player2.health.health_changed.is_connected(_on_player2_health_changed):
		player2.health.health_changed.connect(_on_player2_health_changed)
	_on_player2_health_changed(player2.health.current_health, player2.health.max_health)


func _ensure_p2_panel() -> void:
	if _p2_panel != null and is_instance_valid(_p2_panel):
		return
	var root_ctrl := get_node_or_null("Root") as Control
	if root_ctrl == null:
		return
	_p2_panel = PanelContainer.new()
	_p2_panel.name = "P2VitalsPanel"
	_p2_panel.offset_left = 24.0
	_p2_panel.offset_top = 24.0
	_p2_panel.offset_right = 290.0
	_p2_panel.offset_bottom = 94.0
	_p2_panel.add_theme_stylebox_override(
		"panel",
		UITokens.make_panel_style(Color(0.09, 0.12, 0.13, 0.90), Color("#4AC8D9"), 2, 6, 10, 8)
	)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	_p2_hp_label = Label.new()
	_p2_hp_label.text = "P2 · 100 / 100"
	_p2_hp_label.add_theme_color_override("font_color", Color("#4AC8D9"))
	_p2_hp_label.add_theme_font_size_override("font_size", 14)
	_p2_hp_bar = ProgressBar.new()
	_p2_hp_bar.custom_minimum_size = Vector2(0, 18)
	_p2_hp_bar.show_percentage = false
	vb.add_child(_p2_hp_label)
	vb.add_child(_p2_hp_bar)
	_p2_panel.add_child(vb)
	root_ctrl.add_child(_p2_panel)


func _on_player2_health_changed(current_hp: float, max_hp: float) -> void:
	if _p2_hp_bar == null or _p2_hp_label == null:
		return
	_p2_hp_bar.max_value = maxf(max_hp, 1.0)
	_p2_hp_bar.value = clampf(current_hp, 0.0, max_hp)
	if current_hp <= 0.0:
		_p2_hp_label.text = "P2 · DOWNED (REVIVES ON CLEAR)"
		_p2_hp_label.add_theme_color_override("font_color", Color("#FF2A5F"))
	else:
		_p2_hp_label.text = "P2 · %d / %d" % [int(round(current_hp)), int(round(max_hp))]
		_p2_hp_label.add_theme_color_override("font_color", Color("#4AC8D9"))


func bind_boss(boss_name: String, boss_health: HealthComponent, phase_ticks: Array[float] = [0.5], phase_labels: Array[String] = ["VACUUM"]) -> void:
	_bound_boss_health = boss_health
	_boss_container.visible = true
	_boss_name_label.text = boss_name
	_boss_gauge.phase_ticks = phase_ticks
	_boss_gauge.phase_tick_labels = phase_labels
	if boss_health != null:
		if not boss_health.health_changed.is_connected(_on_boss_health_changed):
			boss_health.health_changed.connect(_on_boss_health_changed)
		_on_boss_health_changed(boss_health.current_health, boss_health.max_health)


## Floor 2 boss bar: phase ticks plus a live count of intact armour plates.
func bind_centipede(boss: ConduitCentipedeBoss) -> void:
	var ticks: Array[float] = [boss.boss_data.phase2_hp_ratio, boss.boss_data.frenzy_hp_ratio]
	bind_boss(_centipede_title(boss), boss.health, ticks, ["PIPE AMBUSH", "FRENZY"])
	boss.segment_broken.connect(func(_count: int) -> void:
		if _bound_boss_health == boss.health:
			_boss_name_label.text = _centipede_title(boss)
	)


func _centipede_title(boss: ConduitCentipedeBoss) -> String:
	return "THE CONDUIT-CENTIPEDE · ARMOUR %d/%d" % [boss.get_intact_plate_count(), ConduitCentipedeBoss.PLATES.size()]


## Floor 3 boss bar: phase ticks plus the shields it still has.
func bind_sovereign(boss: SovereignGlasshouseBoss) -> void:
	var ticks: Array[float] = [boss.boss_data.phase2_hp_ratio, boss.boss_data.phase3_hp_ratio]
	bind_boss(_sovereign_title(boss), boss.health, ticks, ["DOME CRACKS", "OVERGROWN"])
	boss.shield_broken.connect(func(_index: int) -> void:
		if _bound_boss_health == boss.health:
			_boss_name_label.text = _sovereign_title(boss)
	)


func _sovereign_title(boss: SovereignGlasshouseBoss) -> String:
	return "THE SOVEREIGN GLASSHOUSE · SHIELDS %d/%d" % [boss.get_intact_shield_count(), SovereignGlasshouseBoss.SHIELD_COUNT]


func hide_boss() -> void:
	_boss_container.visible = false
	_bound_boss_health = null


func set_room_code(code: String) -> void:
	_room_label.text = code


func set_currencies(scrap: int, seeds: int) -> void:
	_scrap_counter.amount = scrap
	_seed_counter.amount = seeds


func preview_trade_cost(scrap_cost: int, seed_cost: int) -> void:
	if scrap_cost > 0:
		_scrap_counter.set_preview_cost(scrap_cost)
	else:
		_scrap_counter.clear_preview()
	if seed_cost > 0:
		_seed_counter.set_preview_cost(seed_cost)
	else:
		_seed_counter.clear_preview()


func clear_trade_preview() -> void:
	_scrap_counter.clear_preview()
	_seed_counter.clear_preview()


func set_context_prompt(key_glyph: String, action_text: String, show_prompt: bool = true) -> void:
	_context_pill.visible = show_prompt
	_context_pill.key_text = key_glyph
	_context_pill.action_text = action_text


func set_mobile_layout(enabled: bool) -> void:
	if _bottom_left == null or _bottom_right == null:
		return
	if enabled:
		# Move HP bar + cooldowns to top-left so they never sit behind the virtual joystick.
		_bottom_left.anchor_top = 0.0
		_bottom_left.anchor_bottom = 0.0
		_bottom_left.offset_left = 36.0
		_bottom_left.offset_top = 24.0
		_bottom_left.offset_right = 556.0
		_bottom_left.offset_bottom = 140.0
		# Keep RoomLabel to the left of Android's top-right DEV toggle button.
		if _top_right != null:
			_top_right.add_theme_constant_override("margin_right", 132)
		# Move Scrap/Seed counters to top-right (left of room code/dev button) so right thumb cluster is clear.
		_bottom_right.anchor_top = 0.0
		_bottom_right.anchor_bottom = 0.0
		_bottom_right.offset_left = -460.0
		_bottom_right.offset_top = 64.0
		_bottom_right.offset_right = -132.0
		_bottom_right.offset_bottom = 156.0
		if _dash_arc != null:
			_dash_arc.visible = false
	else:
		if _top_right != null:
			_top_right.add_theme_constant_override("margin_right", 40)
		_bottom_left.anchor_top = 1.0
		_bottom_left.anchor_bottom = 1.0
		_bottom_left.offset_left = 40.0
		_bottom_left.offset_top = -148.0
		_bottom_left.offset_right = 560.0
		_bottom_left.offset_bottom = -32.0
		_bottom_right.anchor_top = 1.0
		_bottom_right.anchor_bottom = 1.0
		_bottom_right.offset_left = -260.0
		_bottom_right.offset_top = -124.0
		_bottom_right.offset_right = -40.0
		_bottom_right.offset_bottom = -32.0
		if _dash_arc != null:
			_dash_arc.visible = true


func update_dash_pips(ready_count: int) -> void:
	_last_ready_pips = ready_count
	var children := _dash_pips.get_children()
	for i in children.size():
		var pip := children[i] as Panel
		if pip == null:
			continue
		var filled := i < ready_count
		pip.add_theme_stylebox_override("panel", _pip_style_filled if filled else _pip_style_empty)


func _on_player_health_changed(current_hp: float, max_hp: float) -> void:
	_hp_gauge.set_values(current_hp, max_hp)


func _on_boss_health_changed(current_hp: float, max_hp: float) -> void:
	_boss_gauge.set_values(current_hp, max_hp)


func _apply_default_mockup_state() -> void:
	_room_label.text = "FL-01 · RM 04"
	_boss_name_label.text = "THE HARVESTER · FURNACE-MECH"
	_boss_gauge.fill_color = UITokens.ACCENT_DANGER_HP
	_boss_gauge.enable_low_danger_shift = false
	_boss_gauge.show_numeric_text = false
	_boss_gauge.left_cap_text = "◆"
	_boss_gauge.phase_ticks = [0.5]
	_boss_gauge.phase_tick_labels = ["VACUUM"]
	_boss_gauge.set_values(62, 100)

	_hp_gauge.fill_color = UITokens.ACCENT_VITAL_HP
	_hp_gauge.set_values(85, 120)

	_special_slot.key_glyph = "Q"
	_special_slot.icon_texture = ICON_PLANT
	_special_slot.cooldown_remaining = 2.0

	_heavy_slot.key_glyph = "RMB"
	_heavy_slot.icon_texture = ICON_HAMMER
	_heavy_slot.cooldown_remaining = 0.0

	_scrap_counter.icon_texture = ICON_SCRAP
	_scrap_counter.accent_color = UITokens.ACCENT_SCRAP_GLOW
	_scrap_counter.amount = 142

	_seed_counter.icon_texture = ICON_SEED
	_seed_counter.accent_color = UITokens.ACCENT_SEED
	_seed_counter.amount = 18

	_context_pill.key_text = "E"
	_context_pill.action_text = "FREE PLANT"

	# Populate left-edge boon column matching mockup
	var sockets := _boon_col.get_children()
	if sockets.size() >= 6:
		(sockets[0] as BoonSocket).configure(ICON_PLANT, UITokens.Rarity.CANOPY, 2, true)
		(sockets[1] as BoonSocket).configure(ICON_DASH, UITokens.Rarity.BLOOM, 1, true)
		(sockets[2] as BoonSocket).filled = false
		(sockets[3] as BoonSocket).filled = false
		(sockets[4] as BoonSocket).filled = false
		(sockets[5] as BoonSocket).configure(ICON_MASK, UITokens.Rarity.SYMBIOSIS, 0, true)

	for rev in _revive_row.get_children():
		if rev is TextureRect:
			rev.texture = ICON_REVIVE

	update_dash_pips(2)
