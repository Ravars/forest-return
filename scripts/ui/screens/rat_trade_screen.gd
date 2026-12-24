class_name RatTradeScreen
extends CanvasLayer
## Translated Rat Society Trade Menu (from Stitch mockup `rat-trade-menu`).
## Curse of the Dead Gods-inspired left ~48% vertical dark-iron panel with Warm Lantern Amber
## trim, leaving the right side open to the lantern-lit hub + live currency delta preview.

signal trade_confirmed(offering_title: String)
signal closed
## Real deals (see present): the index taken, or -1 to leave.
signal deal_picked(index: int)
signal cost_previewed(scrap: int, seeds: int)

## Presses are ignored for this long after opening, so a swing still being mashed buys nothing.
const INPUT_GUARD := 0.35
## Height of the bottom buttons when they are pressed with a thumb.
const TOUCH_BUTTON_HEIGHT := 96.0
const CARD_SCENE := preload("res://scenes/ui/components/trade_offering_card.tscn")

@onready var _left_banner: PanelContainer = $Root/LeftBanner
@onready var _tab_blacksmith: Button = $Root/LeftBanner/BannerVBox/TabRow/BlacksmithTab
@onready var _tab_shaman: Button = $Root/LeftBanner/BannerVBox/TabRow/ShamanTab
@onready var _offerings_row: HBoxContainer = $Root/LeftBanner/BannerVBox/OfferingsRow
@onready var _detail_panel: PanelContainer = $Root/LeftBanner/BannerVBox/DetailPanel
@onready var _detail_title: Label = $Root/LeftBanner/BannerVBox/DetailPanel/DetailVBox/DetailTitle
@onready var _detail_subtitle: Label = $Root/LeftBanner/BannerVBox/DetailPanel/DetailVBox/DetailSubtitle
@onready var _detail_effects: Label = $Root/LeftBanner/BannerVBox/DetailPanel/DetailVBox/DetailEffects
@onready var _detail_flavor: Label = $Root/LeftBanner/BannerVBox/DetailPanel/DetailVBox/DetailFlavor
@onready var _buy_button: Button = $Root/LeftBanner/BannerVBox/ActionRow/BuyButton
@onready var _back_button: Button = $Root/LeftBanner/BannerVBox/ActionRow/BackButton
@onready var _scrap_counter: CurrencyCounter = $Root/BottomRight/ScrapCounter
@onready var _seed_counter: CurrencyCounter = $Root/BottomRight/SeedCounter

const ICON_HAMMER := preload("res://assets/ui/icon_hammer.svg")
const ICON_SHIELD := preload("res://assets/ui/icon_shield_break.svg")
const ICON_MASK := preload("res://assets/ui/icon_mask.svg")
const ICON_PLANT := preload("res://assets/ui/icon_plant_core.svg")
const ICON_SCRAP := preload("res://assets/ui/icon_scrap.svg")
const ICON_SEED := preload("res://assets/ui/icon_seed.svg")

var player_scrap: int = 142
var player_seeds: int = 18
var _active_tab: int = 0
var _selected_card: TradeOfferingCard = null
var _is_live: bool = false
var _touch: bool = false
var _guard: float = 0.0
var _cards: Array[TradeOfferingCard] = []
var _grid: GridContainer = null
var _heading: Label = null
var _line: Label = null
var _purse: Label = null
var _fade: ColorRect = null

var _blacksmith_items: Array[Dictionary] = [
	{
		"title": "GRANITE CAPS",
		"subtitle": "ROOTBOUND MAUL UPGRADE",
		"tier": "TIER 2",
		"scrap_cost": 120,
		"seed_cost": 0,
		"icon": ICON_HAMMER,
		"effects": ["▸ +25% Heavy Impact Damage", "▸ Cracks Glass Domes in 1 Hit"],
		"flavor": "\"Heavier stone means fewer swings before the bolts fly.\"",
	},
	{
		"title": "IRON BANDS",
		"subtitle": "ROOTBOUND MAUL UPGRADE",
		"tier": "TIER 2",
		"scrap_cost": 180,
		"seed_cost": 0,
		"icon": ICON_SHIELD,
		"effects": ["▸ +30% Armor-Break Value", "▸ Stronger Knockback vs. Compactors"],
		"flavor": "\"Rat-forged scrap bands bolted straight into heartwood.\"",
	},
	{
		"title": "RUNE ETCHING",
		"subtitle": "AWAKENED MAUL TIER",
		"tier": "TIER 3",
		"scrap_cost": 90,
		"seed_cost": 8,
		"icon": ICON_PLANT,
		"effects": ["▸ Spirit-Cyan Shockwave on Charged Slam", "▸ +15% Special Cooldown Speed"],
		"flavor": "\"Carves luminous channels straight through the granite face.\"",
	},
]

var _shaman_items: Array[Dictionary] = [
	{
		"title": "MOSS VISOR",
		"subtitle": "SHAMAN CARVED MASK",
		"tier": "MASK 1",
		"scrap_cost": 0,
		"seed_cost": 10,
		"icon": ICON_MASK,
		"effects": ["▸ Acid Puddles deal -50% Slow", "▸ Mask Eye Glow shifts Bio-Mint"],
		"flavor": "\"Breathe through damp moss instead of boiler smoke.\"",
	},
	{
		"title": "SAP ANTLERS",
		"subtitle": "SHAMAN CARVED MASK",
		"tier": "MASK 2",
		"scrap_cost": 40,
		"seed_cost": 14,
		"icon": ICON_PLANT,
		"effects": ["▸ Freeing a Plant restores +18 HP", "▸ +10 Max HP per Floor"],
		"flavor": "\"Every root remembers where it used to grow.\"",
	},
	{
		"title": "EMBER MASK",
		"subtitle": "BLIGHTED CARVED MASK",
		"tier": "MASK 3",
		"scrap_cost": 80,
		"seed_cost": 22,
		"icon": ICON_SHIELD,
		"effects": ["▸ +25% Crit vs. Stunned Robots", "▸ +10% Damage Taken"],
		"flavor": "\"Stolen from a furnace hatch before the glass cooled.\"",
	},
]


func _ready() -> void:
	_left_banner.add_theme_stylebox_override("panel", UITokens.make_panel_style(Color(0.11, 0.118, 0.105, 0.96), UITokens.ACCENT_LANTERN, 3, 2, 28, 28))
	_detail_panel.add_theme_stylebox_override("panel", UITokens.make_panel_style(UITokens.SURFACE_OBSIDIAN, UITokens.ACCENT_BRASS, 2, 4, 20, 16))

	_scrap_counter.icon_texture = ICON_SCRAP
	_scrap_counter.accent_color = UITokens.ACCENT_SCRAP_GLOW
	_scrap_counter.amount = player_scrap

	_seed_counter.icon_texture = ICON_SEED
	_seed_counter.accent_color = UITokens.ACCENT_SEED
	_seed_counter.amount = player_seeds

	_tab_blacksmith.pressed.connect(func() -> void: _switch_tab(0, true))
	_tab_shaman.pressed.connect(func() -> void: _switch_tab(1, true))
	_buy_button.pressed.connect(_on_buy_pressed)
	_back_button.pressed.connect(func() -> void:
		if _is_live:
			_leave()
			return
		UIAudioHelper.play(self, UIAudioHelper.SFX_BACK, -3.0)
		closed.emit())

	_switch_tab(0, false)


## Turns the mock-up into the real thing. The room stays visible beside the panel.
## With `touch`, tapping a card only selects it and the button below confirms.
func present(heading: String, button_text: String, touch: bool) -> void:
	if not _is_live:
		_build_live()
	_touch = touch
	_guard = INPUT_GUARD
	_heading.text = heading
	_buy_button.text = button_text
	_back_button.text = "LEAVE"
	for button: Button in [_buy_button, _back_button]:
		button.custom_minimum_size.y = TOUCH_BUTTON_HEIGHT if touch else 0.0
	_selected_card = null


func show_deals(deals: Array[RatDeal], player: PlayerTank, line: String) -> void:
	var keep := _cards.find(_selected_card)
	_line.text = line
	_purse.text = "HEALTH  %d / %d      SCRAP  %d      SEEDS  %d" % [ceili(player.health.current_health), roundi(player.health.max_health), RunPowers.scrap, RunPowers.seeds]
	while _cards.size() < deals.size():
		var card := CARD_SCENE.instantiate() as TradeOfferingCard
		card.custom_minimum_size = Vector2(186, 178)
		_grid.add_child(card)
		card.offering_hovered.connect(_on_card_hovered)
		card.offering_selected.connect(_on_deal_pressed)
		_cards.append(card)
	for i in _cards.size():
		_cards[i].visible = i < deals.size()
		if i < deals.size():
			_cards[i].configure(deals[i].card(player), RunPowers.scrap, RunPowers.seeds)
	keep = clampi(keep, 0, deals.size() - 1)
	_on_card_hovered(_cards[keep])
	_cards[keep].grab_focus()


## A warm darkness while the player rests.
func fade_to_rest() -> void:
	_left_banner.visible = false
	var tween := create_tween()
	tween.tween_property(_fade, ^"color:a", 1.0, 0.45)
	tween.tween_interval(0.35)
	await tween.finished
	var back := create_tween()
	back.tween_property(_fade, ^"color:a", 0.0, 0.5)
	await back.finished
	_left_banner.visible = true


func _build_live() -> void:
	_is_live = true
	($HubBackdrop as CanvasItem).visible = false
	($Root/HubHint as CanvasItem).visible = false
	($Root/BottomRight as CanvasItem).visible = false # The HUD behind shows the scrap.
	(_tab_blacksmith.get_parent() as CanvasItem).visible = false
	_offerings_row.visible = false
	var column := _offerings_row.get_parent()
	_heading = _add_label(column, 0, 30, UITokens.ACCENT_LANTERN_GLOW)
	_line = _add_label(column, 1, 16, UITokens.TEXT_SECONDARY)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_purse = _add_label(column, 2, 18, UITokens.TEXT_PRIMARY)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	column.add_child(_grid)
	column.move_child(_grid, 3)
	_fade = ColorRect.new()
	_fade.color = Color(0.09, 0.05, 0.02, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Root.add_child(_fade)


func _add_label(to: Node, at: int, size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	to.add_child(label)
	to.move_child(label, at)
	return label


func _process(delta: float) -> void:
	_guard = maxf(_guard - delta, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if _is_live and visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()


func _leave() -> void:
	if _guard > 0.0:
		return
	UIAudioHelper.play(self, UIAudioHelper.SFX_BACK, -3.0)
	deal_picked.emit(-1)


func _on_deal_pressed(card: TradeOfferingCard) -> void:
	_on_card_hovered(card)
	if not _touch:
		_pick(card)


func _pick(card: TradeOfferingCard) -> void:
	if _guard > 0.0 or card == null or not _left_banner.visible:
		return
	if not card.affordable:
		UIAudioHelper.play(self, UIAudioHelper.SFX_DENIED, -2.5)
		return
	deal_picked.emit(_cards.find(card))


func _switch_tab(tab_index: int, play_sfx: bool = false) -> void:
	if play_sfx:
		UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -4.0)
	_active_tab = tab_index
	_tab_blacksmith.add_theme_color_override("font_color", UITokens.ACCENT_LANTERN_GLOW if tab_index == 0 else UITokens.TEXT_SECONDARY)
	_tab_shaman.add_theme_color_override("font_color", UITokens.ACCENT_SEED if tab_index == 1 else UITokens.TEXT_SECONDARY)
	_buy_button.text = "[A] FORGE UPGRADE" if tab_index == 0 else "[A] CARVE MASK"

	var items := _blacksmith_items if tab_index == 0 else _shaman_items
	var cards := _offerings_row.get_children()
	for i in cards.size():
		var card := cards[i] as TradeOfferingCard
		if card == null or i >= items.size():
			continue
		card.configure(items[i], player_scrap, player_seeds)
		if not card.offering_hovered.is_connected(_on_card_hovered):
			card.offering_hovered.connect(_on_card_hovered)
		if not card.offering_selected.is_connected(_on_card_hovered):
			card.offering_selected.connect(_on_card_hovered)

	if cards.size() > 0 and cards[0] is TradeOfferingCard:
		_on_card_hovered(cards[0] as TradeOfferingCard)


func _on_card_hovered(card: TradeOfferingCard) -> void:
	_selected_card = card
	for child in _grid.get_children() if _is_live else _offerings_row.get_children():
		if child is TradeOfferingCard:
			(child as TradeOfferingCard).is_selected = (child == card)

	_detail_title.text = card.offering_title
	_detail_subtitle.text = card.subtitle
	_detail_effects.text = "\n".join(card.effects)
	_detail_flavor.text = card.flavor_text
	_buy_button.disabled = not card.affordable

	if _is_live:
		var priced := card.affordable or card.cost_text == ""
		cost_previewed.emit(card.scrap_cost if priced else 0, card.seed_cost if priced else 0)
		return

	# Live currency delta preview (Curse of the Dead Gods pattern!)
	if card.scrap_cost > 0:
		_scrap_counter.set_preview_cost(card.scrap_cost)
	else:
		_scrap_counter.clear_preview()
	if card.seed_cost > 0:
		_seed_counter.set_preview_cost(card.seed_cost)
	else:
		_seed_counter.clear_preview()


func _on_buy_pressed() -> void:
	if _is_live:
		_pick(_selected_card)
		return
	if _selected_card == null or not _selected_card.affordable:
		UIAudioHelper.play(self, UIAudioHelper.SFX_DENIED, -2.5)
		return
	UIAudioHelper.play(self, UIAudioHelper.SFX_FORGE if _active_tab == 0 else UIAudioHelper.SFX_MASK, -1.5)
	player_scrap = max(player_scrap - _selected_card.scrap_cost, 0)
	player_seeds = max(player_seeds - _selected_card.seed_cost, 0)
	_scrap_counter.amount = player_scrap
	_seed_counter.amount = player_seeds
	trade_confirmed.emit(_selected_card.offering_title)
	_switch_tab(_active_tab, false)
