class_name WeaponRoots
extends RefCounted
## The other ways each weapon can grow. Every form is born with one root and earns two more, each by one feat done with
## that form in a run. At home the Mother Tree grows the weapon out of whichever open root a player picks, for free.
## HubGarden remembers the feats and the picks, RootFeats watches for the feats, RootWeapon puts the weapon in their hands.

const SWINGING_STUMP := &"swinging_stump"
const GATE := &"gate"
const SPLIT_CANE := &"split_cane"
const CROOK := &"crook"
const BRAMBLE_WHIP := &"bramble_whip"
const HORNET_THORN := &"hornet_thorn"

const ORDER := {
	PlayerForms.TANK: [SWINGING_STUMP, GATE],
	PlayerForms.STALKER: [SPLIT_CANE, CROOK],
	PlayerForms.ROSE: [BRAMBLE_WHIP, HORNET_THORN],
}
## What each form is born with. It has no id of its own: an empty pick means this one.
const BORN := {
	PlayerForms.TANK: {"title": "ROOTBOUND MAUL", "icon": preload("res://assets/ui/weapon_root_maul.png"),
		"light": "Three heavy swings. The last one shakes the ground.", "heavy": "Hold to charge one great blow."},
	PlayerForms.STALKER: {"title": "BAMBOO SPEAR", "icon": preload("res://assets/ui/weapon_root_spear.png"),
		"light": "Keep your distance: hits with the tip are stronger and light the joints.", "heavy": "Vault over robots and stab down."},
	PlayerForms.ROSE: {"title": "BRIAR RAPIER", "icon": preload("res://assets/ui/weapon_root_rapier.png"),
		"light": "Four quick steps. Every hit plants a bud.", "heavy": "Fly through a line of robots and make their buds bloom."},
}
## `goal` is how often the feat must be done, or with `at_once` how much of it has to happen in one go.
const INFO := {
	SWINGING_STUMP: {"form": PlayerForms.TANK, "title": "SWINGING STUMP", "icon": preload("res://assets/ui/weapon_root_swinging_stump.png"),
		"moves": "res://resources/player/tank/roots/swinging_stump.tres", "goal": 4, "at_once": true,
		"light": "Long, wide swings that reach a whole crowd.", "heavy": "Hold to whirl the stump around you while you walk. Let go to throw it down far ahead.",
		"feat": "Hit 4 robots with one swing."},
	GATE: {"form": PlayerForms.TANK, "title": "THE GATE", "icon": preload("res://assets/ui/weapon_root_gate.png"),
		"moves": "res://resources/player/tank/roots/gate.tres", "goal": 8, "at_once": false,
		"light": "Short, fast shoves that throw robots back.", "heavy": "Hold to block the front. Each block makes the slam stronger but breaks planks. Block at the last moment and it costs nothing.",
		"feat": "Get hit while you charge, and still land the blow."},
	SPLIT_CANE: {"form": PlayerForms.STALKER, "title": "SPLIT CANE", "icon": preload("res://assets/ui/weapon_root_split_cane.png"),
		"moves": "res://resources/player/stalker/roots/split_cane.tres", "goal": 20, "at_once": false,
		"light": "Two fast blades that never stop while you walk. Close hits light the joints, and every lit joint makes you faster.", "heavy": "Throw one cane. It sticks in a robot: press again to leap there and tear it out.",
		"feat": "Destroy robots that stand right beside you."},
	CROOK: {"form": PlayerForms.STALKER, "title": "SHEPHERD'S CROOK", "icon": preload("res://assets/ui/weapon_root_crook.png"),
		"moves": "res://resources/player/stalker/roots/crook.tres", "goal": 3, "at_once": true,
		"light": "Three slow, wide blows that pull robots to you. The last one gathers everyone ahead.", "heavy": "Hook a robot, swing it around and hurl it at the others. Robots too heavy to lift pull you to them.",
		"feat": "Hit 3 robots with one vault."},
	BRAMBLE_WHIP: {"form": PlayerForms.ROSE, "title": "BRAMBLE WHIP", "icon": preload("res://assets/ui/weapon_root_bramble_whip.png"),
		"moves": "res://resources/player/rose/roots/bramble_whip.tres", "goal": 4, "at_once": true,
		"light": "Long lashes that plant a bud on everyone they touch.", "heavy": "Stay where you are and crack the whip: all buds around you bloom.",
		"feat": "Have buds on 4 robots at the same time."},
	HORNET_THORN: {"form": PlayerForms.ROSE, "title": "HORNET THORN", "icon": preload("res://assets/ui/weapon_root_hornet_thorn.png"),
		"moves": "res://resources/player/rose/roots/hornet_thorn.tres", "goal": 12, "at_once": false,
		"light": "Every stab flies right through the robot and plants two buds.", "heavy": "The lance jumps on from one budded robot to the next.",
		"feat": "Dodge an attack at the last moment."},
}


static func has_roots(form: StringName) -> bool:
	return ORDER.has(form)


static func progress(root: StringName) -> int:
	return mini(HubGarden.feat(root), int(INFO[root]["goal"]))


static func is_open(root: StringName) -> bool:
	return progress(root) >= int(INFO[root]["goal"])


## Notes `amount` of the feat. True when that opened the root.
static func note_feat(root: StringName, amount: int) -> bool:
	if is_open(root):
		return false
	var before := HubGarden.feat(root)
	var now := maxi(before, amount) if INFO[root]["at_once"] else before + amount
	if now != before:
		HubGarden.set_feat(root, now)
	return is_open(root)


## The root this player's weapon grows from, or an empty name for the one the form was born with.
static func worn(player_index: int, form: StringName) -> StringName:
	if not has_roots(form):
		return &""
	var root := HubGarden.weapon_root(form, player_index)
	return root if root in ORDER[form] and is_open(root) else &""


## False when that root is not open yet.
static func choose(player_index: int, form: StringName, root: StringName) -> bool:
	if not has_roots(form) or (root != &"" and not (root in ORDER[form] and is_open(root))):
		return false
	HubGarden.set_weapon_root(form, player_index, root)
	return true


static func info(form: StringName, root: StringName) -> Dictionary:
	return BORN[form] if root == &"" else INFO[root]


static func moves(root: StringName) -> PlayerMoveset:
	return load(INFO[root]["moves"]) as PlayerMoveset
