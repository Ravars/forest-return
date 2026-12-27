class_name StoryBeat
extends Resource
## One conversation, and when it may be told. Every .tres in resources/story is a beat; see StoryGuide.md.

enum Moment {
	DEATH, ## All players are down, before the summary. About: the killer.
	HUB, ## Back at the Mother Tree. About: who ended the last run, or nobody.
	BOSS_START, ## Before a boss fight. About: the boss.
	BOSS_BEATEN, ## A boss was freed. About: the boss.
	ROOM_CLEARED, ## A normal room was cleared. About: the floor.
	HIDEOUT, ## Inside a rat hideout. About: the floor.
	QUEST_EVENT, ## Scripted story quest moments (e.g. narrow vent blocked, pup freed).
}

@export var moment: Moment = Moment.DEATH
## Only when the moment is about this one. Empty: always.
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, "harvester,conduit_centipede,sovereign_glasshouse,oasis_engine,FL-01,FL-02,FL-03,FL-04") var about: String = ""
## All of them must be true.
@export var conditions: Array[StoryCondition] = []
## Beats (file names without .tres) that must have been told before this one.
@export var after: Array[StringName] = []
## Never told once any of these was.
@export var unless_told: Array[StringName] = []
## Told every time it fits, instead of once.
@export var repeatable: bool = false
## The highest one that fits is told; the others wait for the next time. On a tie, one with `about` goes first.
@export var priority: int = 0
## One speech per line, "speaker: words". The speakers are in StoryCast. A line without one continues the last speech.
@export_multiline var script_text: String = ""
@export_group("Side Effects")
## Fact recorded once when this beat is first told (e.g. "rat_pup_quest_active").
@export var grants_fact: StringName = &""
## Hub scrap/seeds awarded once when this beat is first told.
@export var grant_scrap: int = 0
@export var grant_seeds: int = 0

## The file name. The save remembers it, so a beat that is renamed counts as new.
var id: StringName:
	get:
		return StringName(resource_name if resource_name != "" else resource_path.get_file().get_basename())


func fits(p_moment: Moment, p_about: StringName) -> bool:
	return moment == p_moment and (about == "" or about == String(p_about)) and what_is_missing().is_empty()


## Why this beat would not be told yet, apart from its moment. Empty when it is ready.
func what_is_missing() -> Array[String]:
	var missing: Array[String] = []
	if not repeatable and StoryState.was_told(id):
		missing.append("already told")
	for other in after:
		if not StoryState.was_told(other):
			missing.append("after %s" % other)
	for other in unless_told:
		if StoryState.was_told(other):
			missing.append("%s was told" % other)
	for condition in conditions:
		if condition != null and not condition.is_met():
			missing.append(condition.describe())
	return missing


## [{"speaker": StringName, "text": String}]
func get_speeches() -> Array[Dictionary]:
	var speeches: Array[Dictionary] = []
	for raw in script_text.split("\n"):
		var line := raw.strip_edges()
		if line == "":
			continue
		var colon := line.find(":")
		var speaker := StringName(line.left(colon).strip_edges()) if colon > 0 else &""
		if StoryCast.has(speaker):
			speeches.append({"speaker": speaker, "text": line.substr(colon + 1).strip_edges()})
		elif speeches.is_empty():
			speeches.append({"speaker": StoryCast.NARRATOR, "text": line})
		else:
			speeches[-1]["text"] += "\n" + line
	return speeches
