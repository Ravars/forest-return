class_name ReabsorbedSummaryScreen
extends CanvasLayer
## After a fall: who did it, what the run achieved, and what was grown along the way.

signal play_again_pressed
signal return_to_tree_pressed
signal main_menu_pressed

@onready var _banner: CeremonyBanner = $Root/Banner
@onready var _panels: Array[Control] = [$Root/Row/Killer, $Root/Row/Ledger, $Root/Row/Build]
@onready var _nemesis_icon: TextureRect = $Root/Row/Killer/Column/Portrait
@onready var _nemesis_name: Label = $Root/Row/Killer/Column/Name
@onready var _nemesis_dmg: Label = $Root/Row/Killer/Column/Damage
@onready var _rows: GridContainer = $Root/Row/Ledger/Column/Rows
@onready var _powers: VBoxContainer = $Root/Row/Build/Column/Scroll/Powers
@onready var _no_powers: Label = $Root/Row/Build/Column/Empty
@onready var btn_play_again: Button = $Root/Buttons/PlayAgain
@onready var btn_return_to_tree: Button = $Root/Buttons/ReturnToTree
@onready var btn_main_menu: Button = $Root/Buttons/MainMenu


func _ready() -> void:
	btn_play_again.pressed.connect(_answer.bind(play_again_pressed))
	btn_return_to_tree.pressed.connect(_answer.bind(return_to_tree_pressed))
	btn_main_menu.pressed.connect(_answer.bind(main_menu_pressed))
	visibility_changed.connect(func() -> void:
		if visible:
			_open())


func set_nemesis(enemy_name: String, damage_taken: int, portrait_id: String = "") -> void:
	_nemesis_name.text = UITokens.as_name(enemy_name)
	_nemesis_dmg.text = "%d damage to you" % damage_taken
	var picture := UITokens.portrait(portrait_id)
	_nemesis_icon.texture = picture if picture != null else preload("res://assets/ui/icon_skull_nemesis.svg")


func _open() -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_REABSORBED, -2.0)
	_fill()
	_banner.appear()
	for i in _panels.size():
		var panel := _panels[i]
		panel.modulate.a = 0.0
		var tween := create_tween()
		tween.tween_interval(0.35 + 0.14 * i)
		tween.tween_property(panel, ^"modulate:a", 1.0, 0.3)
	btn_play_again.grab_focus()


func _fill() -> void:
	for child in _rows.get_children() + _powers.get_children():
		child.queue_free()
	for line: Array in [
		[preload("res://assets/ui/icon_ui_clock.svg"), "Time", RunStats.time_text()],
		[preload("res://assets/ui/icon_ui_door.svg"), "Rooms cleared", str(RunStats.rooms)],
		[preload("res://assets/ui/icon_skull_nemesis.svg"), "Robots broken", str(RunStats.kills)],
		[preload("res://assets/ui/icon_ui_crown.svg"), "Bosses beaten", str(RunStats.bosses)],
		[preload("res://assets/ui/icon_scrap.svg"), "Scrap found", str(RunStats.scrap_found)],
		[preload("res://assets/ui/icon_seed.svg"), "Seeds freed", str(RunStats.seeds_found)],
	]:
		var icon := TextureRect.new()
		icon.texture = line[0]
		icon.custom_minimum_size = Vector2(40, 40)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_rows.add_child(icon)
		var what := Label.new()
		what.text = line[1]
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_rows.add_child(what)
		var value := Label.new()
		value.text = line[2]
		value.theme_type_variation = &"NumberLabel"
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_rows.add_child(value)
	var players := CoopPlayerSpawner.get_all_players(self)
	var count := 0
	for player in players:
		for entry in RunPowers.get_owned(player.player_index):
			var power: PowerData = entry["power"]
			var row := preload("res://scenes/ui/components/power_row.tscn").instantiate()
			_powers.add_child(row)
			(row.get_node(^"Socket") as BoonSocket).configure(power.icon, UITokens.Rarity.SYMBIOSIS if power.is_combined() else entry["level"] - 1, entry["level"])
			(row.get_node(^"Text/Title") as Label).text = UITokens.as_name(power.title)
			(row.get_node(^"Text/About") as Label).text = "Player %d" % (player.player_index + 1) if players.size() > 1 else "Level %d" % entry["level"]
			count += 1
	_no_powers.visible = count == 0
	(_powers.get_parent() as Control).visible = count > 0


func _answer(what: Signal) -> void:
	UIAudioHelper.play(self, UIAudioHelper.SFX_CONFIRM, -2.5)
	what.emit()
