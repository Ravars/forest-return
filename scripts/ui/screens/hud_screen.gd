class_name HudScreen
extends CanvasLayer
## Translated Combat HUD & Boss Arena screen (from Stitch mockup `hud-boss-arena`).
## Connects cleanly to PlayerTank and any boss HealthComponent via signals.

@export var show_backdrop_preview: bool = true

@onready var _preview_backdrop: ColorRect = $PreviewBackdrop
@onready var _room_label: Label = $Root/TopRight/RoomLabel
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

const ICON_PLANT := preload("res://assets/ui/icon_plant_core.svg")
const ICON_DASH := preload("res://assets/ui/icon_dash.svg")
const ICON_HAMMER := preload("res://assets/ui/icon_hammer.svg")
const ICON_MASK := preload("res://assets/ui/icon_mask.svg")
const ICON_SCRAP := preload("res://assets/ui/icon_scrap.svg")
const ICON_SEED := preload("res://assets/ui/icon_seed.svg")
const ICON_REVIVE := preload("res://assets/ui/icon_revive.svg")

var _bound_player: PlayerTank = null
var _bound_boss_health: HealthComponent = null


func _ready() -> void:
	_preview_backdrop.visible = show_backdrop_preview
	_apply_default_mockup_state()


func _process(_delta: float) -> void:
	if _bound_player == null or not is_instance_valid(_bound_player):
		return
	_special_slot.cooldown_remaining = _bound_player._special_cooldown_remaining
	_heavy_slot.cooldown_remaining = 0.0
	var ready_pips := 3 if _bound_player.can_dash() else 1
	update_dash_pips(ready_pips)


func bind_player(player: PlayerTank) -> void:
	_bound_player = player
	if player == null or player.health == null:
		return
	if not player.health.health_changed.is_connected(_on_player_health_changed):
		player.health.health_changed.connect(_on_player_health_changed)
	_on_player_health_changed(player.health.current_health, player.health.max_health)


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


func update_dash_pips(ready_count: int) -> void:
	var children := _dash_pips.get_children()
	for i in children.size():
		var pip := children[i] as Panel
		if pip == null:
			continue
		var filled := i < ready_count
		pip.add_theme_stylebox_override(
			"panel",
			UITokens.make_panel_style(
				UITokens.ACCENT_SPIRIT_CYAN if filled else UITokens.SURFACE_OBSIDIAN,
				UITokens.INK_OUTLINE if filled else UITokens.ACCENT_RUST,
				2, 8, 0, 0
			)
		)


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
