class_name RatDoorSpot
extends Area3D
## Mission 2 ("The Rat Door") & The Lantern Wall in the Hub.
## The ring in front of the door at the end of The Spill: buried until The Spill is cleared, then opens every HubDoor
## of the village to welcome the Elder & Villager home and light up the 8-lantern village tracker.

signal door_opened

const RING_SHADER := preload("res://assets/vfx/tank/shaders/fx_charge_ring.gdshader")
const SFX_CLANK := preload("res://assets/audio/hub/hub_elevator_clank.wav")
const SFX_CHIME := preload("res://assets/audio/hub/plant_liberate_chime.wav")

const LANTERNS: Array[Dictionary] = [
	{"name": "Pup", "fact": StoryState.RAT_PUP_RESCUED, "hint": "Floor 1 · Sprout (Narrow Vent)"},
	{"name": "Elder", "fact": StoryState.RAT_DOOR_OPEN, "hint": "Base · Clear The Spill & open the Rat Door"},
	{"name": "Blacksmith", "fact": StoryState.RAT_BLACKSMITH_RESCUED, "hint": "Floor 1 · Tank (Beat Harvester, smash Blast Bulkhead)"},
	{"name": "Gardener", "fact": StoryState.RAT_GARDENER_RESCUED, "hint": "Floor 2 · Stalker (Vault the Broken Sluice)"},
	{"name": "Trader", "fact": StoryState.RAT_TRADER_HOME, "hint": "Hideouts · Trade 6 times"},
	{"name": "Tinker", "fact": StoryState.RAT_TINKER_RESCUED, "hint": "Base & Floors 1-2 · Two fuses for the Old Dock lift"},
	{"name": "Shaman", "fact": StoryState.RAT_SHAMAN_RESCUED, "hint": "Floor 3 · Briar Rose (Dash between the beams)"},
	{"name": "Sentinel", "fact": StoryState.RAT_SENTINEL_RESCUED, "hint": "Floor 4 · Any form (Hold the line through three Noons)"},
]

@export_range(0.4, 3.0, 0.1) var hold_time: float = 1.2
@export var radius: float = 1.2
## Where the lantern wall stands, seen from the ring: inside the village.
@export var wall_offset: Vector3 = Vector3(6.0, 0.0, 5.7)
## Where the knocking is heard, seen from the ring: on the near side of the trash.
@export var knock_offset: Vector3 = Vector3(0.0, 2.2, -5.5)

var _visitors: Array[Node3D] = []
var _progress: float = 0.0
var _ring_mesh: MeshInstance3D = null
var _ring_mat: ShaderMaterial = null
var _sign_root: Node3D = null
var _sign_title: Label3D = null
var _sign_sub: Label3D = null
var _knock_label: Label3D = null
var _wall_root: Node3D = null
var _wall_label: Label3D = null
var _lantern_bulbs: Array[MeshInstance3D] = []
var _knock_timer: float = 0.0
var _is_open: bool = false
var _can_interact: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius * 0.9
	cyl.height = 2.0
	shape.shape = cyl
	shape.position.y = 1.0
	add_child(shape)

	_build_ring()
	_build_lantern_wall()

	body_entered.connect(func(body: Node3D) -> void:
		if body is PlayerBase and not _visitors.has(body):
			_visitors.append(body))
	body_exited.connect(func(body: Node3D) -> void:
		_visitors.erase(body))

	refresh()


func refresh() -> void:
	var spill_cleared := HubGarden.is_cleared(&"spill")
	var pup_home := StoryState.count(StoryState.RAT_PUP_RESCUED) > 0
	_is_open = StoryState.count(StoryState.RAT_DOOR_OPEN) > 0
	_can_interact = spill_cleared and not _is_open

	_refresh_doors(false)
	if _ring_mesh != null:
		_ring_mesh.visible = _can_interact
	if _sign_root != null:
		_sign_root.visible = _can_interact
	if _knock_label != null:
		_knock_label.visible = (not spill_cleared) and (not _is_open) and pup_home
	if _wall_root != null:
		_wall_root.visible = _is_open
	_refresh_lantern_wall()


func open_door() -> void:
	if _is_open:
		return
	_is_open = true
	_can_interact = false
	_progress = 0.0
	StoryState.record(StoryState.RAT_DOOR_OPEN)
	StoryState.save()

	if _ring_mesh != null:
		_ring_mesh.visible = false
	if _sign_root != null:
		_sign_root.visible = false
	_refresh_doors(true)
	_play_sfx(SFX_CLANK, -4.0, 1.0)
	_play_sfx(SFX_CHIME, -5.0, 1.05)
	if is_inside_tree():
		CentipedeFx.dust_ring(self, global_position + Vector3.UP * 0.15, 1.0, Color(0.35, 0.28, 0.22, 0.85), 14, 2.8, 0.8)
		TankFx.leaves(self, global_position + Vector3.UP * 0.4, 14, 2.4, Vector3.UP, 75.0, 1.4)
	if _wall_root != null:
		_wall_root.visible = true
	_refresh_lantern_wall()
	door_opened.emit()


func _refresh_doors(lively: bool) -> void:
	if is_inside_tree():
		for door: HubDoor in get_tree().get_nodes_in_group(&"hub_doors"):
			door.refresh(lively)


func get_lit_lantern_count() -> int:
	var lit := 0
	for entry: Dictionary in LANTERNS:
		if StoryState.count(entry["fact"]) > 0:
			lit += 1
	return lit


func _physics_process(delta: float) -> void:
	if not _can_interact:
		return
	_visitors = _visitors.filter(func(body: Variant) -> bool: return is_instance_valid(body) and (body as Node3D).is_inside_tree())
	var filling := not _visitors.is_empty()
	_progress = clampf(_progress + (delta if filling else -delta * 2.0) / hold_time, 0.0, 1.0)
	if _ring_mat != null:
		_ring_mat.set_shader_parameter(&"fill", _progress)
	if _progress >= 1.0:
		open_door()


func _process(delta: float) -> void:
	if _knock_label != null and _knock_label.visible:
		_knock_timer += delta
		var pulse := 0.35 + 0.65 * absf(sin(_knock_timer * 2.2))
		_knock_label.modulate = Color(1.0, 0.88, 0.62, pulse)
	if _wall_root != null and _wall_root.visible and _wall_label != null:
		var nearest := 12.0
		for p in CoopPlayerSpawner.get_all_players(self):
			nearest = minf(nearest, p.global_position.distance_to(_wall_root.global_position))
		var alpha := 1.0 - smoothstep(4.5, 9.0, nearest)
		_wall_label.visible = alpha > 0.02
		_wall_label.modulate.a = alpha
		_wall_label.outline_modulate.a = alpha


func _build_ring() -> void:
	_ring_mesh = SharedFx.ground_quad(self, global_position + Vector3.UP * 0.05, radius * 1.25, RING_SHADER)
	_ring_mat = _ring_mesh.material_override as ShaderMaterial
	if _ring_mat != null:
		_ring_mat.set_shader_parameter(&"color", Color("#FFB347"))
		_ring_mat.set_shader_parameter(&"sap", Color("#FFE082"))
		_ring_mat.set_shader_parameter(&"fill", 0.0)

	_sign_root = Node3D.new()
	add_child(_sign_root)
	_sign_title = WorldSign3D.make_label("THE RAT DOOR", Color("#FFD071"))
	_sign_title.position.y = 2.4
	_sign_root.add_child(_sign_title)
	_sign_sub = WorldSign3D.make_label("STAND TO PULL OPEN", Color.WHITE)
	_sign_sub.position.y = 1.9
	_sign_root.add_child(_sign_sub)

	_knock_label = WorldSign3D.make_label("...knock... knock...", Color("#FFD071"))
	_knock_label.position = knock_offset
	_knock_label.visible = false
	add_child(_knock_label)


func _build_lantern_wall() -> void:
	_wall_root = Node3D.new()
	_wall_root.name = "LanternWall"
	_wall_root.position = wall_offset
	add_child(_wall_root)

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color("#4E3929")
	wood_mat.roughness = 0.9

	for sx: float in [-1.8, 1.8]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.18, 2.5, 0.18)
		post.mesh = pm
		post.material_override = wood_mat
		post.position = Vector3(sx, 1.25, 0.0)
		_wall_root.add_child(post)

	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(4.0, 0.16, 0.22)
	beam.mesh = bm
	beam.material_override = wood_mat
	beam.position = Vector3(0.0, 2.45, 0.0)
	_wall_root.add_child(beam)

	_lantern_bulbs.clear()
	for i in LANTERNS.size():
		var bulb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.13
		sm.height = 0.30
		bulb.mesh = sm
		bulb.position = Vector3(-1.55 + float(i) * 0.44, 2.15, 0.0)
		_wall_root.add_child(bulb)
		_lantern_bulbs.append(bulb)

	_wall_label = WorldSign3D.make_label("", Color("#FFD071"))
	_wall_label.position = Vector3(0.0, 3.1, 0.0)
	_wall_label.font_size = 34
	_wall_root.add_child(_wall_label)


func _refresh_lantern_wall() -> void:
	if _lantern_bulbs.is_empty():
		return
	var lit_count := 0
	var next_hint := "All eight lanterns are lit."
	var found_missing := false
	for i in LANTERNS.size():
		var entry: Dictionary = LANTERNS[i]
		var lit := StoryState.count(entry["fact"]) > 0
		if lit:
			lit_count += 1
		elif not found_missing:
			found_missing = true
			next_hint = "Missing: %s — %s" % [entry["name"], entry["hint"]]
		var mat := StandardMaterial3D.new()
		if lit:
			mat.albedo_color = Color("#FFCA58")
			mat.emission_enabled = true
			mat.emission = Color("#FFB03B")
			mat.emission_energy_multiplier = 2.4
		else:
			mat.albedo_color = Color("#2C3230")
			mat.roughness = 0.85
		_lantern_bulbs[i].material_override = mat
	if _wall_label != null:
		_wall_label.text = "LANTERN WALL  (%d / %d)\n%s" % [lit_count, LANTERNS.size(), next_hint]


func _play_sfx(stream: AudioStream, volume_db: float, pitch: float) -> void:
	if not is_inside_tree():
		return
	var s := AudioStreamPlayer.new()
	s.stream = stream
	s.bus = &"SFX"
	s.volume_db = volume_db
	s.pitch_scale = pitch
	add_child(s)
	s.finished.connect(s.queue_free)
	s.play()
