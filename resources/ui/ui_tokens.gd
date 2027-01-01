class_name UITokens
extends RefCounted
## Single source of truth for Forest Return's Dystopic Solarpunk UI design system.
## Matches forest-return/DESIGN.md and EnemyArtAndCombatBible.md color/material rules.

# Core Surfaces & Ink Outlines
const INK_OUTLINE := Color("#0E0F0A")
const INK_SEAM := Color("#1B1E1A")
const SURFACE_OBSIDIAN := Color(0.086, 0.092, 0.066, 0.94)
const SURFACE_IRON := Color("#2C2D23")
const SURFACE_ENAMEL := Color("#414232")
const SURFACE_PARCHMENT := Color("#D8CEB6")
const SURFACE_PARCHMENT_INK := Color("#1E1B16")

const TEXT_PRIMARY := Color("#F4EEDC")
const TEXT_SECONDARY := Color("#BDB9A0")
const TEXT_DISABLED := Color("#7F7C68")

# Semantic & Currency Accents
const ACCENT_LANTERN := Color("#E89B3C")
const ACCENT_LANTERN_GLOW := Color("#FFD27D")
const ACCENT_SCRAP := Color("#C88A2E")
const ACCENT_SCRAP_GLOW := Color("#E8A848")
const ACCENT_SEED := Color("#4DFFBE")
const ACCENT_SEED_GLOW := Color("#A6FFE0")
const ACCENT_VITAL_HP := Color("#7ED63A")
const ACCENT_VITAL_HP_GLOW := Color("#B8FF9E")
const ACCENT_SPIRIT_CYAN := Color("#66FFF0")
const ACCENT_MASK_EYE := Color("#D9FF26")
const ACCENT_DANGER_HP := Color("#D91E41")
const ACCENT_DANGER_GLOW := Color("#FF6B8B")
const ACCENT_ARMOR_BREAK := Color("#FFE14D")
const ACCENT_SHORT_CIRCUIT := Color("#40C4FF")
const ACCENT_BRASS := Color("#B8924A")
const ACCENT_BRASS_GLOW := Color("#E5B526")
const ACCENT_RUST := Color("#8C3B2B")
const ACCENT_RUST_GLOW := Color("#C46529")

# Floor Theme Trim Colors
enum FloorTheme {
	HUB,
	FLOOR_1_TRASHBIN,
	FLOOR_2_HYDROPONICS,
	FLOOR_3_CONSERVATORY,
	FLOOR_4_FALSE_DESERT,
}

# Boon / Upgrade Rarity Tiers
enum Rarity {
	SPROUT,    # Common
	BLOOM,     # Rare
	CANOPY,    # Epic
	SYMBIOSIS, # Synergy / Duo
	BLIGHT,    # Corrupted / Risk
	GRAFT,     # Changes a weapon
}

const RARITY_DATA := {
	Rarity.SPROUT: {"label": "SPROUT", "color": Color("#C9D1BC"), "border": Color("#7A856D")},
	Rarity.BLOOM: {"label": "BLOOM", "color": Color("#3FD4E8"), "border": Color("#1C8AA8")},
	Rarity.CANOPY: {"label": "CANOPY", "color": Color("#B26BFF"), "border": Color("#6E35B8")},
	Rarity.SYMBIOSIS: {"label": "SYMBIOSIS", "color": Color("#4DFFBE"), "border": Color("#E5B526")},
	Rarity.BLIGHT: {"label": "BLIGHT", "color": Color("#FF2A5F"), "border": Color("#8F1414")},
	Rarity.GRAFT: {"label": "GRAFT", "color": Color("#FFA05C"), "border": Color("#A8552A")},
}

# Fonts: names and titles, reading, small stencilled labels
const FONT_TITLE := preload("res://resources/ui/fonts/title.tres")
const FONT_TEXT := preload("res://resources/ui/fonts/text.tres")
const FONT_BOLD := preload("res://resources/ui/fonts/bold.tres")
const FONT_LABEL := preload("res://resources/ui/fonts/label.tres")

# Spacing Grid (8px base unit)
const SPACE_MICRO := 4
const SPACE_TIGHT := 8
const SPACE_INNER := 12
const SPACE_STD := 16
const SPACE_SECTION := 24
const SPACE_SAFE_X := 40
const SPACE_SAFE_Y := 32


static func get_rarity_label(rarity: int) -> String:
	var entry: Dictionary = RARITY_DATA.get(rarity, RARITY_DATA[Rarity.SPROUT])
	return String(entry["label"])


static func get_rarity_color(rarity: int) -> Color:
	var entry: Dictionary = RARITY_DATA.get(rarity, RARITY_DATA[Rarity.SPROUT])
	return entry["color"]


static func get_rarity_border(rarity: int) -> Color:
	var entry: Dictionary = RARITY_DATA.get(rarity, RARITY_DATA[Rarity.SPROUT])
	return entry["border"]


static func get_floor_accent(floor_theme: int) -> Color:
	match floor_theme:
		FloorTheme.HUB:
			return ACCENT_LANTERN
		FloorTheme.FLOOR_1_TRASHBIN:
			return ACCENT_SCRAP
		FloorTheme.FLOOR_2_HYDROPONICS:
			return Color("#29D9E8")
		FloorTheme.FLOOR_3_CONSERVATORY:
			return ACCENT_SEED
		FloorTheme.FLOOR_4_FALSE_DESERT:
			return Color("#F2A84B")
		_:
			return ACCENT_BRASS


## The leaf-cut plate in any colour. `border_color` becomes the thin rim inside the ink edge.
static func make_panel_style(
	bg_color: Color = SURFACE_IRON,
	border_color: Color = INK_OUTLINE,
	border_width: int = 3,
	corner_radius: int = 4,
	pad_x: int = SPACE_STD,
	pad_y: int = SPACE_INNER
) -> InkPlate:
	var plate := InkPlate.new()
	plate.fill_top = Color(bg_color.lightened(0.05), bg_color.a)
	plate.fill_bottom = Color(bg_color.darkened(0.32), bg_color.a)
	plate.rim = border_color
	plate.rim_width = maxf(border_width - 1.0, 1.0)
	plate.edge_width = 2.0 if border_width < 3 else 3.0
	plate.leaf = 10.0 + corner_radius * 2.0
	plate.nick = 5.0
	plate.content_margin_left = pad_x
	plate.content_margin_right = pad_x
	plate.content_margin_top = pad_y
	plate.content_margin_bottom = pad_y
	return plate


static func make_bar_style(
	fill_color: Color,
	border_color: Color = INK_OUTLINE,
	border_width: int = 2,
	corner_radius: int = 2
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill_color
	sb.border_color = border_color
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(corner_radius)
	return sb


## Picture of a character: "tank", "rose", "trader", or the name of an enemy's scene. Null when there is none.
static func portrait(id: String) -> Texture2D:
	var path := "res://assets/ui/portraits/%s.png" % id
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Names are written "Like This" in the title font.
static func as_name(text: String) -> String:
	return text.to_lower().capitalize() if text == text.to_upper() else text
