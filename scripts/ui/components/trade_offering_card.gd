class_name TradeOfferingCard
extends Button
## Merchant offering card for Blacksmith Rat (Scrap) & Shaman Rat (Seeds) trade menus.

signal offering_hovered(card: TradeOfferingCard)
signal offering_selected(card: TradeOfferingCard)

@export var offering_title: String = "GRANITE CAPS"
@export var subtitle: String = "ROOTBOUND MAUL UPGRADE"
@export var tier_label: String = "TIER 2"
@export var scrap_cost: int = 120
@export var seed_cost: int = 0
@export var effects: Array[String] = []
@export var flavor_text: String = ""
@export var icon_texture: Texture2D
@export var affordable: bool = true:
	set(v):
		affordable = v
		_refresh()
## Shown in place of the price, for example what is handed over or why it cannot be bought.
@export var cost_text: String = ""
@export var is_selected: bool = false:
	set(v):
		is_selected = v
		_refresh()

@onready var _tier_label: Label = $VBox/TierLabel
@onready var _icon: TextureRect = $VBox/Icon
@onready var _title_label: Label = $VBox/TitleLabel
@onready var _cost_label: Label = $VBox/CostLabel


func _ready() -> void:
	text = ""
	mouse_entered.connect(_on_hover)
	focus_entered.connect(_on_hover)
	pressed.connect(_on_pressed)
	_refresh()


func configure(data: Dictionary, player_scrap: int, player_seeds: int) -> void:
	offering_title = String(data.get("title", offering_title))
	subtitle = String(data.get("subtitle", subtitle))
	tier_label = String(data.get("tier", tier_label))
	scrap_cost = int(data.get("scrap_cost", 0))
	seed_cost = int(data.get("seed_cost", 0))
	flavor_text = String(data.get("flavor", ""))
	if data.has("effects") and data["effects"] is Array:
		effects.assign(data["effects"])
	if data.has("icon") and data["icon"] is Texture2D:
		icon_texture = data["icon"]
	cost_text = String(data.get("cost_text", ""))
	affordable = player_scrap >= scrap_cost and player_seeds >= seed_cost and bool(data.get("available", true))
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	_tier_label.text = tier_label
	_icon.texture = icon_texture
	_title_label.text = offering_title

	var parts: Array[String] = []
	if scrap_cost > 0:
		parts.append("%d Scrap" % scrap_cost)
	if seed_cost > 0:
		parts.append("%d Seeds" % seed_cost)
	_cost_label.text = " + ".join(parts) if not parts.is_empty() else "FREE"
	if cost_text != "":
		_cost_label.text = cost_text
	_cost_label.add_theme_color_override("font_color", UITokens.ACCENT_SCRAP_GLOW if affordable else UITokens.ACCENT_DANGER_HP)

	var border := UITokens.ACCENT_LANTERN if is_selected else (UITokens.INK_OUTLINE if affordable else UITokens.ACCENT_RUST)
	var bg := UITokens.SURFACE_ENAMEL if is_selected else UITokens.SURFACE_IRON
	var sb := UITokens.make_panel_style(bg, border, 3 if is_selected else 2, 4, 12, 12)
	add_theme_stylebox_override("normal", sb)
	add_theme_stylebox_override("hover", UITokens.make_panel_style(UITokens.SURFACE_ENAMEL, UITokens.ACCENT_LANTERN_GLOW, 3, 4, 12, 12))
	add_theme_stylebox_override("focus", UITokens.make_panel_style(UITokens.SURFACE_ENAMEL, UITokens.ACCENT_LANTERN, 3, 4, 12, 12))
	modulate = Color.WHITE if affordable or is_selected else Color(0.82, 0.78, 0.75, 0.9)


func _on_hover() -> void:
	offering_hovered.emit(self)


func _on_pressed() -> void:
	offering_selected.emit(self)
