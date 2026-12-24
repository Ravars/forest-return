class_name TradeOfferingCard
extends Button
## One thing a rat offers, with its price.

signal offering_hovered(card: TradeOfferingCard)
signal offering_selected(card: TradeOfferingCard)

@export var offering_title: String = ""
@export var subtitle: String = ""
@export var tier_label: String = ""
@export var scrap_cost: int = 0
@export var seed_cost: int = 0
@export var effects: Array[String] = []
@export var flavor_text: String = ""
@export var icon_texture: Texture2D
@export var affordable: bool = true
## Shown in place of the price, for example what is handed over or why it cannot be bought.
@export var cost_text: String = ""
@export var is_selected: bool = false:
	set(v):
		is_selected = v
		_refresh()

@onready var _tier_label: Label = $Column/Tier
@onready var _icon: TextureRect = $Column/Icon
@onready var _title_label: Label = $Column/Title
@onready var _price: HBoxContainer = $Column/Price
@onready var _price_icon: TextureRect = $Column/Price/Icon
@onready var _price_label: Label = $Column/Price/Label


func _ready() -> void:
	mouse_entered.connect(func() -> void: offering_hovered.emit(self))
	focus_entered.connect(func() -> void: offering_hovered.emit(self))
	pressed.connect(func() -> void: offering_selected.emit(self))
	_refresh()


func configure(data: Dictionary, player_scrap: int, player_seeds: int) -> void:
	offering_title = String(data.get("title", ""))
	subtitle = String(data.get("subtitle", ""))
	tier_label = String(data.get("tier", ""))
	scrap_cost = int(data.get("scrap_cost", 0))
	seed_cost = int(data.get("seed_cost", 0))
	flavor_text = String(data.get("flavor", ""))
	effects.assign(data.get("effects", []))
	icon_texture = data.get("icon")
	cost_text = String(data.get("cost_text", ""))
	affordable = player_scrap >= scrap_cost and player_seeds >= seed_cost and bool(data.get("available", true))
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	_tier_label.text = tier_label
	_icon.texture = icon_texture
	_title_label.text = UITokens.as_name(offering_title)
	_price_icon.visible = cost_text == "" and scrap_cost + seed_cost > 0
	_price_icon.texture = preload("res://assets/ui/icon_seed.svg") if seed_cost > 0 else preload("res://assets/ui/icon_scrap.svg")
	_price_label.text = cost_text if cost_text != "" else ("Free" if scrap_cost + seed_cost == 0 else str(scrap_cost + seed_cost))
	if cost_text == cost_text.to_upper():
		_price_label.text = cost_text.capitalize() if cost_text != "" else _price_label.text
	var small := cost_text != ""
	_price_label.add_theme_font_size_override(&"font_size", 19 if small else 25)
	_price_label.add_theme_color_override(&"font_color", UITokens.ACCENT_DANGER_GLOW if not affordable else (UITokens.TEXT_SECONDARY if small else (UITokens.ACCENT_SEED if seed_cost > 0 else UITokens.ACCENT_LANTERN_GLOW)))
	add_theme_stylebox_override(&"normal", get_theme_stylebox(&"hover") if is_selected else _resting())
	modulate = Color.WHITE if affordable or is_selected else Color(0.72, 0.7, 0.67)


func _resting() -> StyleBox:
	remove_theme_stylebox_override(&"normal")
	return get_theme_stylebox(&"normal")
