class_name RatTradeScreen
extends CanvasLayer
## Dealing with a rat: who it is, what it says, what it offers. RatServiceFlow opens it.
## The room stays visible beside the panel.

## The index taken, or -1 to leave.
signal deal_picked(index: int)
signal cost_previewed(scrap: int, seeds: int)

## Presses are ignored for this long after opening, so a swing still being mashed buys nothing.
const INPUT_GUARD := 0.35
## Height of the bottom buttons when they are pressed with a thumb.
const TOUCH_BUTTON_HEIGHT := 96.0
const CARD_SCENE := preload("res://scenes/ui/components/trade_offering_card.tscn")

@onready var _left_banner: PanelContainer = $Root/LeftBanner
@onready var _portrait: TextureRect = $Root/LeftBanner/Column/Header/Portrait/Image
@onready var _heading: Label = $Root/LeftBanner/Column/Header/Words/Heading
@onready var _line: Label = $Root/LeftBanner/Column/Header/Words/Speech/Line
@onready var _health: Label = $Root/LeftBanner/Column/Purse/Health
@onready var _scrap: Label = $Root/LeftBanner/Column/Purse/Scrap
@onready var _seeds: Label = $Root/LeftBanner/Column/Purse/Seeds
@onready var _grid: GridContainer = $Root/LeftBanner/Column/Cards
@onready var _detail_title: Label = $Root/LeftBanner/Column/Detail/Column/Title
@onready var _detail_subtitle: Label = $Root/LeftBanner/Column/Detail/Column/Subtitle
@onready var _detail_effects: Label = $Root/LeftBanner/Column/Detail/Column/Effects
@onready var _detail_flavor: Label = $Root/LeftBanner/Column/Detail/Column/Flavor
@onready var _buy_button: Button = $Root/LeftBanner/Column/Actions/Buy
@onready var _back_button: Button = $Root/LeftBanner/Column/Actions/Leave
@onready var _fade: ColorRect = $Root/Fade

var _selected_card: TradeOfferingCard = null
var _touch: bool = false
var _guard: float = 0.0
var _cards: Array[TradeOfferingCard] = []


func _ready() -> void:
	_buy_button.pressed.connect(func() -> void: _pick(_selected_card))
	_back_button.pressed.connect(_leave)


## With `touch`, tapping a card only selects it and the button below confirms.
func present(heading: String, button_text: String, touch: bool, portrait_id: String = "") -> void:
	_touch = touch
	_guard = INPUT_GUARD
	_heading.text = heading
	_portrait.texture = UITokens.portrait(portrait_id)
	_buy_button.text = button_text
	for button: Button in [_buy_button, _back_button]:
		button.custom_minimum_size.y = TOUCH_BUTTON_HEIGHT if touch else 60.0
	_selected_card = null
	_left_banner.modulate.a = 0.0
	var rest := _left_banner.position.x
	_left_banner.position.x = rest - 80.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_left_banner, ^"modulate:a", 1.0, 0.2)
	tween.tween_property(_left_banner, ^"position:x", rest, 0.28).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


func show_deals(deals: Array[RatDeal], player: PlayerBase, line: String, home_purse: bool = false) -> void:
	var keep := _cards.find(_selected_card)
	_line.text = line
	_health.text = "%d / %d" % [ceili(player.health.current_health), roundi(player.health.max_health)]
	var avail_scrap := HubGarden.scrap if home_purse else RunPowers.scrap
	var avail_seeds := HubGarden.seeds if home_purse else RunPowers.seeds
	_scrap.text = str(avail_scrap)
	_seeds.text = str(avail_seeds)
	while _cards.size() < deals.size():
		var card := CARD_SCENE.instantiate() as TradeOfferingCard
		_grid.add_child(card)
		card.offering_hovered.connect(_on_card_hovered)
		card.offering_selected.connect(_on_deal_pressed)
		_cards.append(card)
	for i in _cards.size():
		_cards[i].visible = i < deals.size()
		if i < deals.size():
			_cards[i].configure(deals[i].card(player), avail_scrap, avail_seeds)
	if deals.is_empty():
		_selected_card = null
		_buy_button.disabled = true
		cost_previewed.emit(0, 0)
		return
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


func _process(delta: float) -> void:
	_guard = maxf(_guard - delta, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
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
	var lower_title := card.offering_title.to_lower()
	if lower_title.contains("mask") or lower_title.contains("shaman"):
		UIAudioHelper.play(self, UIAudioHelper.SFX_SHAMAN_MASK_EQUIP, -2.0)
		UIAudioHelper.play(self, UIAudioHelper.SFX_INTERACT_TRADEMASK, -4.0)
	else:
		UIAudioHelper.play(self, UIAudioHelper.SFX_BLACKSMITH_UPGRADE, -2.0)
	deal_picked.emit(_cards.find(card))


func _on_card_hovered(card: TradeOfferingCard) -> void:
	if _selected_card != null and _selected_card != card:
		UIAudioHelper.play(self, UIAudioHelper.SFX_HOVER, -6.0)
	_selected_card = card
	for other in _cards:
		other.is_selected = other == card
	_detail_title.text = UITokens.as_name(card.offering_title)
	_detail_subtitle.text = card.subtitle
	_detail_effects.text = "\n".join(card.effects)
	_detail_flavor.text = card.flavor_text
	_buy_button.disabled = not card.affordable
	var priced := card.affordable or card.cost_text == ""
	cost_previewed.emit(card.scrap_cost if priced else 0, card.seed_cost if priced else 0)
