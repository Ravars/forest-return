class_name UIShowcase
extends Node
## Shows the HUD and the screens with sample content, to work on their look. Keys 1 to 4 switch.

@onready var _hud: HudScreen = $HudScreen
@onready var _boon: BoonLiberationScreen = $BoonLiberationScreen
@onready var _trade: RatTradeScreen = $RatTradeScreen
@onready var _death: ReabsorbedSummaryScreen = $ReabsorbedSummaryScreen
@onready var _btn_hud: Button = $SwitcherLayer/Bar/BtnHUD
@onready var _btn_boon: Button = $SwitcherLayer/Bar/BtnBoon
@onready var _btn_trade: Button = $SwitcherLayer/Bar/BtnTrade
@onready var _btn_death: Button = $SwitcherLayer/Bar/BtnDeath

var _screens: Array[CanvasLayer] = []


func _ready() -> void:
	_screens = [_hud, _boon, _trade, _death]
	_hud.set_room_code("FL-01 · RM 02")
	_hud.set_room_progress(2, 5)
	_hud.show_powers(_sample())
	_hud.set_context_prompt("E / ATTACK", "Shop", true)
	_death.set_nemesis("The Harvester", 64, "harvester")
	_btn_hud.pressed.connect(func() -> void: show_screen(0))
	_btn_boon.pressed.connect(func() -> void: show_screen(1))
	_btn_trade.pressed.connect(func() -> void: show_screen(2))
	_btn_death.pressed.connect(func() -> void: show_screen(3))
	show_screen(0)


func show_screen(index: int) -> void:
	for i in _screens.size():
		_screens[i].visible = (i == index)
	if index == 1:
		_boon.present(RunRewards.INFO[&"thorn"], _sample(), _sample())
	elif index == 2:
		_trade.present("Trader Rat", "Buy", false, "trader")


func _sample() -> Array[Dictionary]:
	var sample: Array[Dictionary] = []
	for power in PowerCatalog.all().slice(0, 3):
		sample.append({"power": power, "level": 1 + sample.size()})
	return sample


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match (event as InputEventKey).physical_keycode:
		KEY_1:
			show_screen(0)
		KEY_2:
			show_screen(1)
		KEY_3:
			show_screen(2)
		KEY_4:
			show_screen(3)
