class_name BoonLiberationScreen
extends CanvasLayer
## Translated Plant Liberation / Boon Selection modal (from Stitch mockup `boon-liberation-modal`).
## Hades-inspired 3-card vertical choice stack + overlapping portrait + right keyword tooltips.

signal boon_chosen(boon_title: String)
signal closed

@onready var _modal_panel: PanelContainer = $Root/Center/Layout/ModalPanel
@onready var _portrait_panel: PanelContainer = $Root/Center/Layout/PortraitFrame
@onready var _portrait_icon: TextureRect = $Root/Center/Layout/PortraitFrame/PortraitVBox/Icon
@onready var _cards_container: VBoxContainer = $Root/Center/Layout/ModalPanel/ModalVBox/CardsContainer
@onready var _tooltip_stack: VBoxContainer = $Root/Center/Layout/TooltipStack
@onready var _prompt_choose: PromptPill = $Root/BottomBar/ChoosePrompt
@onready var _prompt_inspect: PromptPill = $Root/BottomBar/InspectPrompt

const ICON_PLANT := preload("res://assets/ui/icon_plant_core.svg")
const ICON_DASH := preload("res://assets/ui/icon_dash.svg")
const ICON_HAMMER := preload("res://assets/ui/icon_hammer.svg")
const KEYWORD_TOOLTIP_SCENE := preload("res://scenes/ui/components/keyword_tooltip.tscn")

var _default_boons: Array[Dictionary] = [
	{
		"title": "SAP-SURGE SLAM",
		"rarity": UITokens.Rarity.CANOPY,
		"description": "Root-Slam leaves glowing moss that weakens armor.",
		"stat": "▸ +35% Armor / Glass Break",
		"icon": ICON_HAMMER,
		"keywords": [
			{"title": "GLASS-BREAK", "body": "Shattering enemy fluid domes staggers and exposes weak cores.", "color": UITokens.ACCENT_ARMOR_BREAK},
			{"title": "STAGGER", "body": "Interrupts windups and leaves enemies open to crits.", "color": UITokens.ACCENT_SHORT_CIRCUIT},
		],
	},
	{
		"title": "BARK-THORN GUARD",
		"rarity": UITokens.Rarity.BLOOM,
		"description": "Root-Step dash spawns thorny knockback spines.",
		"stat": "▸ 22 dmg on Root-Step",
		"icon": ICON_DASH,
		"keywords": [
			{"title": "ROOT-STEP", "body": "Tank's forceful shoulder-dash with brief i-frames.", "color": UITokens.ACCENT_SPIRIT_CYAN},
		],
	},
	{
		"title": "IRON-VINE CLEAVE",
		"rarity": UITokens.Rarity.SPROUT,
		"description": "Combo Hit 1–2 sweep wider across scrap packs.",
		"stat": "▸ +18% Sweep Width",
		"icon": ICON_PLANT,
		"keywords": [
			{"title": "CLEAVE", "body": "Hits multiple adjacent enemies in a single wide arc.", "color": UITokens.ACCENT_VITAL_HP},
		],
	},
]


func _ready() -> void:
	_modal_panel.add_theme_stylebox_override("panel", UITokens.make_panel_style(UITokens.SURFACE_IRON, UITokens.ACCENT_BRASS, 3, 6, 24, 20))
	_portrait_panel.add_theme_stylebox_override("panel", UITokens.make_panel_style(UITokens.SURFACE_OBSIDIAN, UITokens.ACCENT_SEED, 3, 6, 20, 20))
	_portrait_icon.texture = ICON_PLANT

	_prompt_choose.key_text = "A / Click"
	_prompt_choose.action_text = "CHOOSE"
	_prompt_inspect.key_text = "Tab"
	_prompt_inspect.action_text = "INSPECT BUILD"

	populate_boons(_default_boons)
	visibility_changed.connect(func() -> void:
		if visible:
			UIAudioHelper.play(self, UIAudioHelper.SFX_BOON_OPEN, -2.5))


func populate_boons(boons: Array[Dictionary]) -> void:
	var cards := _cards_container.get_children()
	for i in cards.size():
		var card := cards[i] as BoonChoiceCard
		if card == null or i >= boons.size():
			continue
		card.configure(boons[i])
		card.is_highlighted = (i == 0)
		if not card.boon_hovered.is_connected(_on_card_hovered):
			card.boon_hovered.connect(_on_card_hovered)
		if not card.boon_selected.is_connected(_on_card_selected):
			card.boon_selected.connect(_on_card_selected)

	# Wire controller vertical focus loop
	for i in cards.size():
		var c := cards[i] as Control
		c.focus_neighbor_top = cards[(i - 1 + cards.size()) % cards.size()].get_path()
		c.focus_neighbor_bottom = cards[(i + 1) % cards.size()].get_path()

	if cards.size() > 0 and cards[0] is BoonChoiceCard:
		_show_keywords(cards[0] as BoonChoiceCard)


func _on_card_hovered(card: BoonChoiceCard) -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_HOVER, -5.0)
	for child in _cards_container.get_children():
		if child is BoonChoiceCard:
			(child as BoonChoiceCard).is_highlighted = (child == card)
	_show_keywords(card)


func _on_card_selected(card: BoonChoiceCard) -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_BOON_CHOOSE, -1.5)
	boon_chosen.emit(card.boon_title)
	closed.emit()


func _show_keywords(card: BoonChoiceCard) -> void:
	for child in _tooltip_stack.get_children():
		child.queue_free()
	for kw in card.keywords:
		var tip := KEYWORD_TOOLTIP_SCENE.instantiate() as KeywordTooltip
		_tooltip_stack.add_child(tip)
		tip.configure(
			String(kw.get("title", "KEYWORD")),
			String(kw.get("body", "")),
			kw.get("color", UITokens.ACCENT_ARMOR_BREAK)
		)
