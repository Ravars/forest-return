class_name StoryCondition
extends Resource
## One thing that must be true before a beat is told, such as "deaths, harvester, at least, 3".

enum Test { AT_LEAST, EXACTLY, AT_MOST, EVERY }

## Something StoryState counts. The list only suggests: facts of your own can be typed.
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, "runs,deaths,kills,boss_met,boss_beaten,rooms_cleared,hideouts") var fact: String = "deaths"
## Only count those about this one: an enemy's scene folder, or a floor code. Empty counts all.
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, "harvester,conduit_centipede,sovereign_glasshouse,FL-01,FL-02,FL-03") var about: String = ""
## EVERY 5 is true at 5, 10, 15...
@export var test: Test = Test.AT_LEAST
@export var amount: int = 1
## Count from the start of the current run (in the hub: the run that just ended) instead of since the game was first played.
@export var this_run: bool = false


func is_met() -> bool:
	var now := StoryState.count(fact, about, this_run)
	match test:
		Test.EXACTLY:
			return now == amount
		Test.AT_MOST:
			return now <= amount
		Test.EVERY:
			return now > 0 and now % maxi(amount, 1) == 0
	return now >= amount


## "deaths harvester: at least 3 (now 1)"
func describe() -> String:
	return "%s%s%s: %s %d (now %d)" % [fact, " " + about if about != "" else "", " this run" if this_run else "",
		(Test.keys()[test] as String).to_lower().replace("_", " "), amount, StoryState.count(fact, about, this_run)]
