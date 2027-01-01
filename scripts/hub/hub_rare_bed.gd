class_name HubRareBed
extends StaticBody3D
## The platform of one rare tree. Until its seed is found, a faint shape shows what is missing and a sign says where to
## look. Planting is free. From its first run on the tree bears fruit, and each player may carry the fruit of one tree
## (see Grove): press interact to pick it.

signal planted(bed: HubRareBed)
signal fruit_picked(bed: HubRareBed, player: PlayerBase)

const BED := preload("res://assets/environment/hub/Hub_RareBed.glb")
const SIGN_NEAR := 7.0
const SIGN_FAR := 11.0
const DAIS_HEIGHT := 0.4
const COLOR_ASLEEP := Color("#3A4038")

## A Grove.INFO id.
@export var tree_id: StringName = &""

var _spot: HubSpot = null
var _prompt: DungeonPrompt = null
var _plant: Node3D = null
var _ghost: Node3D = null
var _sign: Node3D = null
var _line: Label3D = null
var _light: OmniLight3D = null
var _runes: StandardMaterial3D = null
var _motes: CPUParticles3D = null
var _trunk: CollisionShape3D = null
var _stage: int = -2
var _time: float = 0.0


func _ready() -> void:
	var info: Dictionary = Grove.INFO[tree_id]
	var color: Color = info["color"]
	collision_mask = 0
	collision_layer = 0
	_trunk = CollisionShape3D.new()
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.55
	trunk.height = 3.0
	_trunk.shape = trunk
	_trunk.position.y = 1.5
	add_child(_trunk)
	var bed := BED.instantiate() as Node3D
	# Players walk over the platform as if it were flat, so it must stay low enough not to swallow their feet.
	bed.scale.y = 0.45
	add_child(bed)
	_runes = StandardMaterial3D.new()
	_runes.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for part in bed.find_children("Runes*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).material_override = _runes
	_spot = HubSpot.new()
	_spot.money = HubSpot.Money.SEEDS
	_spot.price = 0
	_spot.title = info["title"]
	_spot.radius = 1.3
	add_child(_spot)
	_spot.paid.connect(_on_paid)
	_prompt = DungeonPrompt.new()
	_prompt.radius = 2.5
	_prompt.label_height = 1.5
	add_child(_prompt)
	_prompt.used.connect(_on_prompt_used)
	_build_sign(info)
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.omni_range = 7.0
	_light.position = Vector3(0.0, 2.4, 1.6)
	add_child(_light)
	_motes = _build_motes(color)
	refresh(false)


func refresh(lively: bool) -> void:
	var age := HubGarden.rare_age(tree_id)
	_spot.open = age == HubGarden.RARE_SEED
	var stage := -1
	if age >= 0:
		stage = 2 if age >= HubGarden.GROWN_AGE else (1 if age >= HubGarden.YOUNG_AGE else 0)
	collision_layer = 1 if stage >= 1 else 0
	_prompt.enabled = Grove.bears_fruit(tree_id)
	_refresh_sign(age)
	if stage == _stage:
		return
	_stage = stage
	for old: Node3D in [_plant, _ghost]:
		if old != null:
			old.queue_free()
	_plant = null
	_ghost = null
	_light.visible = stage >= 0
	_light.light_energy = 1.6 + 1.2 * maxi(stage, 0)
	_motes.emitting = stage >= 1
	var color: Color = Grove.INFO[tree_id]["color"]
	if stage < 0:
		_ghost = _tree(true)
		for part: MeshInstance3D in _ghost.find_children("*", "MeshInstance3D", true, false):
			part.material_override = _ghost_look(color)
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	if stage == 0:
		_plant = HubBed.SAPLING.instantiate() as Node3D
		_plant.scale = Vector3.ONE * 1.5
		add_child(_plant)
		_plant.position.y = DAIS_HEIGHT * 0.5
	else:
		_plant = _tree(stage == 2)
	if lively:
		HubBed.spring_up(self, _plant, stage, color)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	var color: Color = Grove.INFO[tree_id]["color"]
	var age := HubGarden.rare_age(tree_id)
	var glow := 1.0
	if age == HubGarden.RARE_SEED or _carriers() != "":
		glow = 1.15 + 0.45 * sin(_time * 3.2) # Something is waiting here, or this is the tree that goes along.
	_runes.albedo_color = COLOR_ASLEEP if age == HubGarden.RARE_UNKNOWN else color * glow
	var nearest := SIGN_FAR
	for player in CoopPlayerSpawner.get_all_players(self):
		nearest = minf(nearest, player.global_position.distance_to(global_position))
	var shown := 1.0 - smoothstep(SIGN_NEAR, SIGN_FAR, nearest)
	_sign.visible = shown > 0.02
	for label: Label3D in _sign.get_children():
		label.modulate.a = shown
		label.outline_modulate.a = shown


func _tree(grown: bool) -> Node3D:
	var tree := (Grove.INFO[tree_id]["scene"] as PackedScene).instantiate() as Node3D
	add_child(tree)
	tree.position.y = DAIS_HEIGHT * 0.5
	for part in tree.find_children("*", "MeshInstance3D", true, false):
		(part as Node3D).visible = String(part.name).begins_with("Young") != grown
	return tree


## In front of the platform, clear of the leaves.
func _build_sign(info: Dictionary) -> void:
	_sign = Node3D.new()
	_sign.position = Vector3(0.0, 0.55, 2.75)
	add_child(_sign)
	var title := WorldSign3D.make_label(info["title"], info["color"])
	title.font_size = 72
	title.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	title.position.y = 0.34
	_sign.add_child(title)
	_line = WorldSign3D.make_label("", Color.WHITE)
	_line.font_size = 38
	_line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_line.position.y = 0.26
	_sign.add_child(_line)


func _refresh_sign(age: int) -> void:
	var powers: String = Grove.power_names(tree_id)
	if age == HubGarden.RARE_UNKNOWN:
		_line.text = "Seed missing  ·  %s" % Grove.INFO[tree_id]["where"]
	elif age == HubGarden.RARE_SEED:
		_line.text = "Its seed is home. Stand here to plant it"
	elif age < HubGarden.YOUNG_AGE:
		_line.text = "%s can turn up in runs\nBears fruit after your next run" % powers
	else:
		var who := _carriers()
		_line.text = "%s\n%s" % [powers, who if who != "" else "Pick its fruit to be offered one of them first"]
	_prompt.text = "PICK THE %s" % Grove.INFO[tree_id]["fruit"] if _carriers() == "" else "CHANGE THE FRUIT"
	_line.modulate = Color(Grove.INFO[tree_id]["color"] if _carriers() != "" else UITokens.TEXT_SECONDARY, _line.modulate.a)


func _carriers() -> String:
	var who: Array[String] = []
	for player in CoopPlayerSpawner.get_all_players(self):
		if Grove.carried(player.player_index) == tree_id:
			who.append("PLAYER %d" % (player.player_index + 1))
	if who.is_empty():
		return ""
	return "You carry its fruit" if CoopPlayerSpawner.get_all_players(self).size() == 1 else "Its fruit goes with " + " and ".join(who)


func _on_paid() -> void:
	if HubGarden.plant_rare(tree_id):
		refresh(true)
		planted.emit(self)


## Picks the fruit, or puts it back.
func _on_prompt_used(player: PlayerBase) -> void:
	var has_it := Grove.carried(player.player_index) == tree_id
	HubGarden.set_fruit(player.player_index, &"" if has_it else tree_id)
	var color: Color = Grove.INFO[tree_id]["color"]
	if has_it:
		UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -3.0)
	else:
		UIAudioHelper.play(self, UIAudioHelper.SFX_BOON_CHOOSE, -3.0)
		CentipedeFx.burst(self, player.global_position + Vector3.UP * 1.4, CentipedeFx.GLOW, color, 18, 2.4, 1.0, 0.26, -1.0)
		CentipedeFx.shockwave(self, global_position + Vector3.UP * 0.3, 2.6, color, 0.5, 0.14)
	fruit_picked.emit(self, player)


static func _ghost_look(color: Color) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.albedo_color = Color(color, 0.05)
	return look


func _build_motes(color: Color) -> CPUParticles3D:
	var motes := CPUParticles3D.new()
	motes.amount = 14
	motes.lifetime = 4.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 1.7
	motes.position.y = 2.4
	motes.gravity = Vector3(0.0, -0.12, 0.0)
	motes.initial_velocity_max = 0.25
	motes.scale_amount_min = 0.5
	var dot := SphereMesh.new()
	dot.radius = 0.035
	dot.height = 0.07
	dot.radial_segments = 6
	dot.rings = 3
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = color * 1.3
	dot.material = look
	motes.mesh = dot
	add_child(motes)
	return motes
