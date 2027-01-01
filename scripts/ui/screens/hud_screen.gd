class_name HudScreen
extends CanvasLayer
## What the player sees while playing. Everything stays at the edges; the middle belongs to the fight.
## GameUIController binds it to the players, the room manager and the bosses.

signal pause_pressed

const ICON_HAMMER := preload("res://assets/ui/icon_hammer.svg")
const ICON_SLAM := preload("res://assets/ui/icon_move_slam.svg")
const SOCKET := preload("res://scenes/ui/components/boon_socket.tscn")
const FLOOR_NAMES := {"FL-01": "The Trashbin", "FL-02": "Hydroponics Labs", "FL-03": "The Conservatory", "FL-04": "The False Desert", "BASE": "The Mother Tree"}
const P2_COLOR := Color("#4AC8D9")

## A plain colour behind the HUD, to look at the scene on its own.
@export var show_backdrop_preview: bool = true

@onready var banner: CeremonyBanner = $Root/Banner
@onready var _danger_edge: TextureRect = $Root/DangerEdge
@onready var _top_right: Control = $Root/TopRight
@onready var _floor_label: Label = $Root/TopRight/Place/Floor
@onready var _room_label: Label = $Root/TopRight/Place/Code
@onready var _room_buds: Control = $Root/TopRight/Place/Buds
@onready var _pause_button: Button = $Root/TopRight/Pause
@onready var _boss_container: Control = $Root/BossContainer
@onready var _boss_portrait: TextureRect = $Root/BossContainer/Portrait/Image
@onready var _boss_name_label: Label = $Root/BossContainer/Column/Names/Name
@onready var _boss_note: Label = $Root/BossContainer/Column/Names/Note
@onready var _boss_gauge: GlassGauge = $Root/BossContainer/Column/Gauge
@onready var _bottom_left: Control = $Root/BottomLeft
@onready var _portrait: TextureRect = $Root/BottomLeft/Portrait/Image
@onready var _revive_row: HBoxContainer = $Root/BottomLeft/Column/Charms
@onready var _hp_gauge: GlassGauge = $Root/BottomLeft/Column/HPGauge
@onready var _moves: Control = $Root/BottomLeft/Column/Moves
@onready var _dash_slot: AbilitySlot = $Root/BottomLeft/Column/Moves/Dash
@onready var _heavy_slot: AbilitySlot = $Root/BottomLeft/Column/Moves/Heavy
@onready var _special_slot: AbilitySlot = $Root/BottomLeft/Column/Moves/Special
@onready var _boon_col: GridContainer = $Root/Powers
@onready var _dash_pips: Control = $Root/DashPips
@onready var _bottom_right: Control = $Root/BottomRight
@onready var _scrap_counter: CurrencyCounter = $Root/BottomRight/Column/Scrap
@onready var _seed_counter: CurrencyCounter = $Root/BottomRight/Column/Seeds
@onready var _context_pill: PromptPill = $Root/BottomCenter/ContextPill
@onready var _p2_panel: Control = $Root/Player2
@onready var _p2_portrait: TextureRect = $Root/Player2/Row/Portrait
@onready var _p2_gauge: GlassGauge = $Root/Player2/Row/Column/Gauge
@onready var _p2_label: Label = $Root/Player2/Row/Column/Label

var _bound_player: PlayerBase = null
var _bound_player2: PlayerBase = null
var _bound_boss_health: HealthComponent = null
var _boss_phase_names: Array[String] = []
var _boss_phase: int = 0
var _pips := Vector2i(-1, -1)
var _pips_shown: float = 0.0
var _powers_revision: int = -1
var _shows_run: bool = false
var _shown_scrap: float = 0.0
var _at_home: bool = false
var _touch: bool = false
var _room_now: int = 0
var _room_count: int = 0
var _rust_meter := RustMeter.new()
var _pressure_tag := PressureTag.new()


func _ready() -> void:
	($PreviewBackdrop as CanvasItem).visible = show_backdrop_preview
	_pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	_dash_pips.draw.connect(_draw_dash_pips)
	_room_buds.draw.connect(_draw_room_buds)
	_danger_edge.modulate.a = 0.0
	_danger_edge.visible = false
	_dash_pips.visible = false
	_boss_container.visible = false
	_p2_panel.visible = false
	banner.visible = false
	for socket in _boon_col.get_children():
		(socket as Control).visible = false
	_rust_meter.visible = false
	$Root/TopRight/Place.add_child(_rust_meter)
	$Root/TopRight/Place.add_child(_pressure_tag)


## Scrap and seeds of the run. New finds are counted up.
func show_run_money() -> void:
	_shows_run = true
	_at_home = false
	_shown_scrap = RunPowers.scrap
	_scrap_counter.amount = RunPowers.scrap
	_seed_counter.amount = RunPowers.seeds
	_show_charms(0)


## In the hub: what was brought home so far.
func show_home_money() -> void:
	_at_home = true
	if is_instance_valid(_rust_meter):
		_rust_meter.queue_free() # Rust belongs to a run.
	if is_instance_valid(_pressure_tag):
		_pressure_tag.queue_free()
	_shown_scrap = HubGarden.scrap
	_scrap_counter.amount = HubGarden.scrap
	_seed_counter.amount = HubGarden.seeds


func _process(delta: float) -> void:
	if _shows_run or _at_home:
		_count_money(delta)
	if not is_instance_valid(_bound_player):
		return
	if _powers_revision != RunPowers.revision:
		_powers_revision = RunPowers.revision
		show_powers(RunPowers.get_owned(_bound_player.player_index))
		if _shows_run:
			_show_charms(_bound_player.player_index)
	_special_slot.cooldown_remaining = _bound_player.get_special_cooldown_remaining()
	var pips := _bound_player.get_dash_pips()
	if pips != _pips:
		_pips = pips
		_dash_slot.max_charges = pips.y
		_dash_slot.charges = pips.x
		_dash_pips.queue_redraw()
	# The pips under the player's feet only matter while a dash is missing.
	var target_pips := 1.0 if pips.x < pips.y else 0.0
	if not is_equal_approx(_pips_shown, target_pips):
		_pips_shown = move_toward(_pips_shown, target_pips, delta * (8.0 if target_pips > 0.0 else 2.5))
		_dash_pips.modulate.a = _pips_shown
		_dash_pips.visible = _pips_shown > 0.001
	if _pips_shown > 0.001:
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			_dash_pips.position = camera.unproject_position(_bound_player.global_position) + Vector2(-_dash_pips.size.x * 0.5, 22.0)
	var edge := 0.55 + 0.25 * sin(Time.get_ticks_msec() * 0.006) if _hp_gauge.is_in_danger() else 0.0
	if not is_equal_approx(_danger_edge.modulate.a, edge):
		_danger_edge.modulate.a = move_toward(_danger_edge.modulate.a, edge, delta * 2.0)
		_danger_edge.visible = _danger_edge.modulate.a > 0.001


func _count_money(delta: float) -> void:
	var scrap := HubGarden.scrap if _at_home else RunPowers.scrap
	var seeds := HubGarden.seeds if _at_home else RunPowers.seeds
	if _seed_counter.amount != seeds:
		_seed_counter.amount = seeds
	if scrap == 0:
		_shown_scrap = 0.0
	elif int(_shown_scrap) != scrap:
		_shown_scrap = move_toward(_shown_scrap, scrap, maxf(absf(scrap - _shown_scrap) * 6.0, 20.0) * delta)
	if _scrap_counter.amount != roundi(_shown_scrap):
		_scrap_counter.amount = roundi(_shown_scrap)


## Charms above the health bar: one icon per kind, with its count.
func _show_charms(player_index: int) -> void:
	for child in _revive_row.get_children():
		child.queue_free()
	for id: StringName in RunCharms.INFO:
		var count := RunPowers.charm_count(player_index, id)
		if count == 0:
			continue
		var icon := TextureRect.new()
		icon.texture = RunCharms.INFO[id]["icon"]
		icon.custom_minimum_size = Vector2(38, 38)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_revive_row.add_child(icon)
		if count > 1:
			var label := Label.new()
			label.text = "×%d" % count
			label.theme_type_variation = &"BoldLabel"
			_revive_row.add_child(label)


func bind_player(player: PlayerBase) -> void:
	_bound_player = player
	if player == null or player.health == null:
		return
	if not player.health.health_changed.is_connected(_on_player_health_changed):
		player.health.health_changed.connect(_on_player_health_changed)
	_on_player_health_changed(player.health.current_health, player.health.max_health)
	_portrait.texture = UITokens.portrait(PlayerForms.portrait_id(player.stats.form_id))
	_heavy_slot.icon_texture = player.stats.heavy_icon if player.stats.heavy_icon != null else ICON_HAMMER
	_special_slot.icon_texture = player.stats.special_icon if player.stats.special_icon != null else ICON_SLAM
	_special_slot.cooldown_total = 0.0
	_heavy_slot.visible = player.heavy_attack != null
	_special_slot.visible = player.special_attack != null
	_pips = Vector2i(-1, -1)


## Every owned power is a leaf at the left edge; more than six make a second row beside the first.
func show_powers(owned: Array[Dictionary]) -> void:
	while _boon_col.get_child_count() < owned.size():
		_boon_col.add_child(SOCKET.instantiate())
	_boon_col.columns = 1 if owned.size() <= 6 else 2
	for i in _boon_col.get_child_count():
		var socket := _boon_col.get_child(i) as BoonSocket
		socket.visible = i < owned.size()
		if i < owned.size():
			var power: PowerData = owned[i]["power"]
			var level: int = owned[i]["level"]
			if socket.icon_texture != power.icon or socket.level != level or not socket.filled:
				socket.configure(power.icon, power.rarity(level), level, true)
		else:
			socket.filled = false


func bind_second_player(player2: PlayerBase) -> void:
	_bound_player2 = player2
	_p2_panel.visible = player2 != null and player2.health != null
	if not _p2_panel.visible:
		return
	_p2_portrait.texture = UITokens.portrait(PlayerForms.portrait_id(player2.stats.form_id))
	if not player2.health.health_changed.is_connected(_on_player2_health_changed):
		player2.health.health_changed.connect(_on_player2_health_changed)
	_on_player2_health_changed(player2.health.current_health, player2.health.max_health)


func _on_player2_health_changed(current_hp: float, max_hp: float) -> void:
	_p2_gauge.set_values(current_hp, max_hp)
	_p2_label.text = "PLAYER 2 · DOWN UNTIL THE ROOM IS CLEAR" if current_hp <= 0.0 else "PLAYER 2"
	_p2_label.add_theme_color_override(&"font_color", UITokens.ACCENT_DANGER_GLOW if current_hp <= 0.0 else P2_COLOR)


## `phase_names` are shown beside the name as the health passes each tick.
func bind_boss(boss_name: String, boss_health: HealthComponent, phase_ticks: Array[float] = [0.5], phase_names: Array[String] = [""], portrait_id: String = "") -> void:
	_bound_boss_health = boss_health
	_boss_container.visible = true
	_boss_name_label.text = boss_name
	_boss_note.text = ""
	_boss_phase = 0
	_boss_phase_names = phase_names
	_boss_gauge.phase_ticks = phase_ticks
	_boss_portrait.texture = UITokens.portrait(portrait_id)
	(_boss_portrait.get_parent() as CanvasItem).visible = _boss_portrait.texture != null
	if boss_health != null:
		if not boss_health.health_changed.is_connected(_on_boss_health_changed):
			boss_health.health_changed.connect(_on_boss_health_changed)
		_on_boss_health_changed(boss_health.current_health, boss_health.max_health)


## Attaches a live boss guard counter (e.g., armour plates or shields) without importing concrete boss classes.
func bind_boss_guard(boss: Node, broken: Signal, line: String, left: Callable, total: int) -> void:
	_boss_note.text = line % [left.call(), total]
	broken.connect(func(_which: int) -> void:
		if is_instance_valid(boss) and _boss_container.visible:
			_boss_note.text = line % [left.call(), total])


func set_boss_note(text: String) -> void:
	_boss_note.text = text


func hide_boss() -> void:
	_boss_container.visible = false
	_bound_boss_health = null


## "FL-01 · RM 02": the floor's name is written out above the code.
func set_room_code(code: String) -> void:
	_room_label.text = code
	_floor_label.text = FLOOR_NAMES.get(code.get_slice(" ", 0), "")
	_floor_label.visible = _floor_label.text != ""


## A bud for every room before the boss; 0 hides them.
func set_room_progress(now: int, count: int) -> void:
	_room_now = now
	_room_count = count
	_room_buds.visible = count > 0
	_room_buds.queue_redraw()


func preview_trade_cost(scrap_cost: int, seed_cost: int) -> void:
	_scrap_counter.set_preview_cost(scrap_cost)
	_seed_counter.set_preview_cost(seed_cost)


func clear_trade_preview() -> void:
	preview_trade_cost(0, 0)


func set_context_prompt(key_glyph: String, action_text: String, show_prompt: bool = true) -> void:
	_context_pill.visible = show_prompt
	_context_pill.key_text = key_glyph
	_context_pill.action_text = action_text


## With touch controls the thumbs own the bottom corners, so health and money move to the top.
func set_mobile_layout(enabled: bool) -> void:
	_touch = enabled
	_moves.visible = not enabled
	_place(_bottom_left, Vector2(0, 0) if enabled else Vector2(0, 1), Vector2(28, 4) if enabled else Vector2(32, -212))
	_place(_bottom_right, Vector2(1, 0) if enabled else Vector2(1, 1), Vector2(-196, 150) if enabled else Vector2(-196, -136))
	_place(_p2_panel, Vector2.ZERO, Vector2(112, 200) if enabled else Vector2(32, 28))


func _place(what: Control, anchor: Vector2, at: Vector2) -> void:
	var size_now := what.size
	what.anchor_left = anchor.x
	what.anchor_right = anchor.x
	what.anchor_top = anchor.y
	what.anchor_bottom = anchor.y
	what.offset_left = at.x
	what.offset_top = at.y
	what.offset_right = at.x + size_now.x
	what.offset_bottom = at.y + size_now.y


func _on_player_health_changed(current_hp: float, max_hp: float) -> void:
	if current_hp < _hp_gauge.current_value and is_inside_tree():
		_portrait.modulate = Color(1.9, 0.75, 0.7)
		# The bigger the bite, the redder the edge; it fades on its own.
		var bite := (_hp_gauge.current_value - current_hp) / maxf(max_hp, 1.0)
		if bite > 0.03:
			_danger_edge.visible = true
			_danger_edge.modulate.a = maxf(_danger_edge.modulate.a, clampf(0.3 + bite * 2.5, 0.0, 0.85))
		create_tween().tween_property(_portrait, ^"modulate", Color.WHITE, 0.35)
	_hp_gauge.set_values(current_hp, max_hp)


func _on_boss_health_changed(current_hp: float, max_hp: float) -> void:
	_boss_gauge.set_values(current_hp, max_hp)
	while _boss_phase < _boss_gauge.phase_ticks.size() and current_hp / maxf(max_hp, 1.0) <= _boss_gauge.phase_ticks[_boss_phase] and current_hp > 0.0:
		if _boss_phase < _boss_phase_names.size():
			_flash_phase(_boss_phase_names[_boss_phase])
		_boss_phase += 1


func _flash_phase(phase_name: String) -> void:
	if phase_name == "" or not is_inside_tree():
		return
	var label := $Root/BossContainer/Phase as Label
	label.text = phase_name
	label.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(1.6)
	tween.tween_property(label, ^"modulate:a", 0.0, 0.6)


static func _bud(canvas: Control, at: Vector2, r: float, color: Color) -> void:
	for ring: Array in [[r, UITokens.INK_OUTLINE], [r - 3.0, color]]:
		var s: float = ring[0]
		canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -s), at + Vector2(s, 0), at + Vector2(0, s), at + Vector2(-s, 0)]), ring[1])


func _draw_dash_pips() -> void:
	for i in _pips.y:
		_bud(_dash_pips, Vector2(_dash_pips.size.x * 0.5 + 22.0 * (i - (_pips.y - 1) * 0.5), 12.0), 9.0, UITokens.ACCENT_SPIRIT_CYAN if i < _pips.x else Color("#3A3B2E"))


func _draw_room_buds() -> void:
	for i in _room_count + 1:
		var at := Vector2(_room_buds.size.x - 12.0 - 24.0 * (_room_count - i), 12.0)
		var is_boss := i == _room_count
		var color := UITokens.ACCENT_VITAL_HP if i < _room_now - 1 else (UITokens.ACCENT_LANTERN_GLOW if i == _room_now - 1 else Color("#4A4B3C"))
		_bud(_room_buds, at, 12.0 if is_boss else 8.5, UITokens.ACCENT_DANGER_HP if is_boss else color)
