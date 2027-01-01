class_name PowerData
extends Resource
## One run power. Edit the .tres files in resources/powers/ to rebalance; PlayerPowers holds the behaviour.

const FAMILIES: Array[StringName] = [&"thorn", &"sludge", &"sap", &"spore", &"root"]

@export var id: StringName
@export var title: String = ""
## The plant this power belongs to.
@export_enum("thorn", "sludge", "sap", "spore", "root") var family: String = "thorn"
## Set only on combined powers, to another plant: owning one power of each unlocks it.
@export var second_family: String = ""
## Set only on grafts: the form whose weapon it changes. Grafts have one level and no plant.
@export var form: StringName = &""
## {v} is replaced by the value of the current level.
@export_multiline var description: String = ""
## One number per level. The number of entries is the highest level.
@export var values: Array[float] = [10.0, 15.0, 20.0]
## Only offered while one of these powers is owned. Empty means always.
@export var needs_any: Array[StringName] = []
## These forms can use it without `needs_any`.
@export var forms_without_needs: Array[StringName] = []
## A Grove.INFO id: only in the pool once that rare tree is planted at home. Empty means from the start.
@export var needs_tree: StringName = &""
@export var icon: Texture2D
@export var keyword_title: String = ""
@export_multiline var keyword_text: String = ""


func max_level() -> int:
	return values.size()


func value_at(level: int) -> float:
	return values[clampi(level, 1, values.size()) - 1] if not values.is_empty() else 0.0


func is_combined() -> bool:
	return second_family != ""


func is_graft() -> bool:
	return form != &""


## Which UITokens.Rarity colour it wears at this level.
func rarity(level: int) -> int:
	if is_graft():
		return UITokens.Rarity.GRAFT
	return UITokens.Rarity.SYMBIOSIS if is_combined() else level - 1


func describe(level: int) -> String:
	return description.replace("{v}", String.num(value_at(level), 1).trim_suffix(".0"))
