class_name StoryCast
extends RefCounted
## Everyone who can speak in a beat. The portrait is a file of assets/ui/portraits; without one, the tree icon is shown.

const NARRATOR := &"narrator" ## No name and no picture.
const PLAYER := &"player" ## The form of player 1.
const TREE_ICON := preload("res://assets/ui/icon_ui_tree.svg")
const INFO := {
	NARRATOR: {"name": "", "portrait": ""},
	PLAYER: {"name": "", "portrait": ""},
	&"mother_tree": {"name": "The Mother Tree", "portrait": ""},
	&"stalker": {"name": "A Voice Behind the Glass", "portrait": "stalker"},
	&"elder": {"name": "Rat Elder", "portrait": "elder"},
	&"trader": {"name": "Trader Rat", "portrait": "trader"},
	&"keeper": {"name": "Tea Keeper", "portrait": "keeper"},
	&"pup": {"name": "Rat Pup", "portrait": "pup"},
	&"blacksmith": {"name": "Rat Blacksmith", "portrait": "blacksmith"},
	&"gardener": {"name": "Rat Gardener", "portrait": "gardener"},
	&"harvester": {"name": "The Harvester", "portrait": "harvester"},
	&"conduit_centipede": {"name": "The Conduit-Centipede", "portrait": "conduit_centipede"},
	&"sovereign_glasshouse": {"name": "The Sovereign Glasshouse", "portrait": "sovereign_glasshouse"},
	&"oasis_engine": {"name": "The Oasis Engine", "portrait": "oasis_engine"},
}


static func has(speaker: StringName) -> bool:
	return INFO.has(speaker)


static func name_of(speaker: StringName) -> String:
	if speaker == PLAYER:
		return UITokens.as_name(PlayerForms.INFO[PlayerForms.get_selected(0)]["title"])
	return INFO[speaker]["name"]


## Null for the narrator.
static func picture_of(speaker: StringName) -> Texture2D:
	if speaker == NARRATOR:
		return null
	if speaker == PLAYER:
		return UITokens.portrait(PlayerForms.portrait_id(PlayerForms.get_selected(0)))
	var picture := UITokens.portrait(INFO[speaker]["portrait"])
	return picture if picture != null else TREE_ICON
