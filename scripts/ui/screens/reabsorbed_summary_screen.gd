class_name ReabsorbedSummaryScreen
extends CanvasLayer
## Translated Death & Run Summary screen (from Stitch mockup `reabsorbed-summary`).
## Combines Hades ceremony banner + Curse of the Dead Gods tilted Nemesis killer card & ledger,
## with touch- and mouse-friendly Play Again, Return to Base, and Main Menu buttons.

signal play_again_pressed
signal return_to_tree_pressed
signal main_menu_pressed
signal inspect_manual_pressed

@onready var _banner: CeremonyBanner = $Root/TopCenter/Banner
@onready var _nemesis_card: PanelContainer = $Root/SummaryRow/NemesisCard
@onready var _nemesis_icon: TextureRect = $Root/SummaryRow/NemesisCard/VBox/Icon
@onready var _nemesis_name: Label = $Root/SummaryRow/NemesisCard/VBox/EnemyName
@onready var _nemesis_dmg: Label = $Root/SummaryRow/NemesisCard/VBox/DamageLabel
@onready var _ledger_panel: PanelContainer = $Root/SummaryRow/LedgerPanel
@onready var _build_panel: PanelContainer = $Root/SummaryRow/BuildPanel
@onready var _boon_grid: GridContainer = $Root/SummaryRow/BuildPanel/VBox/BoonGrid
@onready var btn_play_again: Button = $Root/BottomBar/BtnPlayAgain
@onready var btn_return_to_tree: Button = $Root/BottomBar/BtnReturnToTree
@onready var btn_main_menu: Button = $Root/BottomBar/BtnMainMenu

const ICON_SKULL := preload("res://assets/ui/icon_skull_nemesis.svg")
const ICON_PLANT := preload("res://assets/ui/icon_plant_core.svg")
const ICON_DASH := preload("res://assets/ui/icon_dash.svg")
const ICON_HAMMER := preload("res://assets/ui/icon_hammer.svg")
const ICON_MASK := preload("res://assets/ui/icon_mask.svg")


func _ready() -> void:
	layer = 40
	_banner.banner_title = "R E A B S O R B E D"
	_banner.subtitle = "THE LAST TREE RECLAIMS YOUR VESSEL"
	_banner.accent_color = UITokens.ACCENT_RUST_GLOW

	_nemesis_card.add_theme_stylebox_override("panel", UITokens.make_panel_style(Color(0.14, 0.08, 0.08, 0.95), UITokens.ACCENT_DANGER_HP, 3, 4, 20, 20))
	_ledger_panel.add_theme_stylebox_override("panel", UITokens.make_panel_style(UITokens.SURFACE_IRON, UITokens.ACCENT_BRASS, 3, 4, 24, 22))
	_build_panel.add_theme_stylebox_override("panel", UITokens.make_panel_style(UITokens.SURFACE_IRON, UITokens.INK_OUTLINE, 3, 4, 20, 20))

	_nemesis_icon.texture = ICON_SKULL
	_nemesis_name.text = "THE HARVESTER"
	_nemesis_dmg.text = "DAMAGE TAKEN: 84"

	btn_play_again.pressed.connect(_on_play_again_button_pressed)
	btn_return_to_tree.pressed.connect(_on_return_to_tree_button_pressed)
	btn_main_menu.pressed.connect(_on_main_menu_button_pressed)

	var sockets := _boon_grid.get_children()
	if sockets.size() >= 4:
		(sockets[0] as BoonSocket).configure(ICON_HAMMER, UITokens.Rarity.CANOPY, 2, true)
		(sockets[1] as BoonSocket).configure(ICON_DASH, UITokens.Rarity.BLOOM, 1, true)
		(sockets[2] as BoonSocket).configure(ICON_PLANT, UITokens.Rarity.SPROUT, 1, true)
		(sockets[3] as BoonSocket).configure(ICON_MASK, UITokens.Rarity.SYMBIOSIS, 0, true)

	visibility_changed.connect(func() -> void:
		if visible:
			UIAudioHelper.play(self, UIAudioHelper.SFX_REABSORBED, -2.0)
			if btn_play_again != null:
				btn_play_again.grab_focus())


func set_nemesis(enemy_name: String, damage_taken: int) -> void:
	_nemesis_name.text = enemy_name
	_nemesis_dmg.text = "DAMAGE TAKEN: %d" % damage_taken


func _on_play_again_button_pressed() -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_CONFIRM, -2.5)
	play_again_pressed.emit()


func _on_return_to_tree_button_pressed() -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_CONFIRM, -2.5)
	return_to_tree_pressed.emit()


func _on_main_menu_button_pressed() -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_CONFIRM, -2.5)
	main_menu_pressed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept"):
		UIAudioHelper.play(self, UIAudioHelper.SFX_CONFIRM, -2.5)
		return_to_tree_pressed.emit()
	elif event.is_action_pressed("ui_focus_next"):
		UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -3.5)
		inspect_manual_pressed.emit()
