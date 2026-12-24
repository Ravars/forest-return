@tool
class_name RatOutfit
extends Resource
## One rat: which pieces of RatKit.glb it wears, its colours, build and habits.
## To make a new rat, duplicate a .tres in resources/allies/rats and change the lists in the inspector.

enum Hands { FREE, CARRY, ARMED }

const SLOTS: Array[StringName] = [&"hat", &"face", &"neck", &"torso", &"over", &"arms", &"waist", &"legs", &"feet", &"back"]
const PROP_SLOTS: Array[StringName] = [&"right_hand", &"left_hand", &"on_back", &"on_belt"]

@export var display_name: String = "Rat"

@export_group("Clothes")
@export var hat: StringName = &""
@export var face: StringName = &""
@export var neck: StringName = &""
@export var torso: StringName = &"Torso_Tunic"
@export var over: StringName = &""
@export var arms: StringName = &""
@export var waist: StringName = &""
@export var legs: StringName = &""
@export var feet: StringName = &""
@export var back: StringName = &""
## Any further pieces, for example a second item on the belt.
@export var extra_pieces: Array[StringName] = []

@export_group("Equipment")
@export var right_hand: StringName = &""
@export var left_hand: StringName = &""
@export var on_back: StringName = &""
@export var on_belt: StringName = &""

@export_group("Colours")
@export var fur: Color = Color("#C9A27C")
@export var cloth_a: Color = Color("#5F8058")
@export var cloth_b: Color = Color("#A5683F")

@export_group("Build")
@export_range(0.5, 1.4, 0.01) var height: float = 1.0
@export_range(-0.3, 1.0, 0.05) var stout: float = 0.0
@export_range(0.8, 1.5, 0.01) var head_size: float = 1.0

@export_group("Habits")
## Decides which walk, run and wave are used: empty hands, right hand up, or both hands up.
@export var hands: Hands = Hands.FREE
@export var idle_clip: StringName = &"Idle"
@export var greet_clip: StringName = &"Wave"
## Played once on every loop of the idle clip, for example a hammer blow.
@export var work_sound: AudioStream = null
@export_range(0.0, 5.0, 0.01) var work_sound_time: float = 0.0


func get_pieces() -> Array[StringName]:
	var found: Array[StringName] = []
	for slot in SLOTS:
		var piece: StringName = get(slot)
		if piece != &"":
			found.append(piece)
	for piece in extra_pieces:
		if piece != &"" and not found.has(piece):
			found.append(piece)
	return found


## Everything the merged mesh depends on.
func get_mesh_key() -> String:
	return "%s|%s|%s|%s|%.2f|%.2f" % [get_pieces(), fur.to_html(), cloth_a.to_html(), cloth_b.to_html(), stout, head_size]


## A different passer-by for every seed, for crowds.
static func make_villager(seed_value: int) -> RatOutfit:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pick := func(options: Array) -> Variant: return options[rng.randi_range(0, options.size() - 1)]
	var rat := RatOutfit.new()
	rat.display_name = "Villager"
	rat.torso = pick.call([&"Torso_Tunic", &"Torso_Shirt", &"Torso_Dress", &"Torso_Robe"])
	if rat.torso != &"Torso_Robe" and rat.torso != &"Torso_Dress":
		rat.legs = pick.call([&"Legs_Trousers", &"Legs_Shorts"])
	rat.over = pick.call([&"", &"Over_Vest", &"Over_Poncho", &""])
	rat.hat = pick.call([&"", &"Hat_Hood", &"Hat_FlatCap", &"Hat_Bandana", &"Hat_Kerchief", &"Hat_StrawHat"])
	if rat.hat == &"Hat_Hood" and rat.over == &"Over_Poncho":
		rat.hat = &"Hat_FlatCap"
	if rat.hat != &"Hat_Hood" and rat.over != &"Over_Poncho":
		rat.neck = pick.call([&"", &"Neck_Scarf", &"Neck_Cowl"])
	if rat.over != &"Over_Poncho":
		rat.waist = pick.call([&"Waist_Belt", &"Waist_Sash", &"Waist_Satchel"])
	rat.feet = pick.call([&"", &"Feet_Wraps", &"Feet_Boots"])
	rat.fur = pick.call([Color("#C9A27C"), Color("#A88664"), Color("#D2CCC2"), Color("#8C7A6E"), Color("#E2C49A"), Color("#75655C")])
	var cloths: Array = [Color("#5F8058"), Color("#A5683F"), Color("#6E7496"), Color("#B5894A"), Color("#96543F"), Color("#8A8F6A"), Color("#B8A27E")]
	rat.cloth_a = pick.call(cloths)
	rat.cloth_b = pick.call(cloths.filter(func(c: Color) -> bool: return c != rat.cloth_a))
	rat.height = rng.randf_range(0.9, 1.06)
	rat.stout = rng.randf_range(0.0, 0.5)
	return rat


## Lists the pieces that exist in the kit, so the inspector shows menus.
func _validate_property(property: Dictionary) -> void:
	if not Engine.is_editor_hint():
		return
	var names: Array[StringName] = []
	if SLOTS.has(property.name):
		names = RatKit.get_pieces_in(property.name)
	elif PROP_SLOTS.has(property.name):
		names = RatKit.get_prop_names()
	elif property.name == "idle_clip" or property.name == "greet_clip":
		names = RatKit.get_clip_names()
	else:
		return
	property.hint = PROPERTY_HINT_ENUM_SUGGESTION
	property.hint_string = ",".join(names)
