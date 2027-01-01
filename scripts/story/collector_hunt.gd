class_name CollectorHunt
extends RefCounted
## What the Collector remembers from run to run. The Steward sends it once the Centipede is beaten: at most one visit a
## run, on Floors 2 to 4. It is driven off three times, loses a piece each time, and is finished at the fourth meeting.
## Damage counts even when it wins. Kept as facts in StoryState.

const STAGE := &"collector_stage" ## How many meetings were won. LAST + 1 means it is finished.
const HURT := &"collector_hurt" ## Percent of this meeting's health it has already lost.
const MET := &"collector_met"
const WAKES_IT := &"conduit_centipede"
const LAST := 3
const CHANCE := 0.3
const FIRST_ROOM := 2

const HEALTH: Array[float] = [420.0, 500.0, 580.0, 680.0]
const FLOOR_HEALTH := {"FL-03": 1.2, "FL-04": 1.4}
const SCRAP: Array[int] = [60, 70, 80, 200]
const SEEDS: Array[int] = [3, 4, 5, 12]
const LAST_REWARD_LEVEL := 3
const COLOR := Color("#FF4A5E")
## Its words when it lands, and what is said when it loses the fight.
const GREETINGS: Array[String] = ["It was sent for you", "It is back, and it remembers", "One arm left, and still it comes", "This time it cannot run away"]
const LOSSES: Array[String] = ["It lost its coat. It will be back", "It lost an arm. It will be back", "It lost its hat. Next time, finish it", "Nobody collects you"]

static var came_this_run: bool = false
static var floor_code: String = ""


static func stage() -> int:
	return StoryState.count(STAGE)


static func is_finished() -> bool:
	return stage() > LAST


static func is_sent() -> bool:
	return not is_finished() and StoryState.count(StoryState.BOSS_BEATEN, WAKES_IT) > 0


static func rolls(at_floor: String, room_index: int) -> bool:
	return is_sent() and not came_this_run and at_floor != "FL-01" and room_index >= FIRST_ROOM and randf() < CHANCE


static func max_health() -> float:
	return HEALTH[mini(stage(), LAST)] * float(FLOOR_HEALTH.get(floor_code, 1.0))


## The share of its health it comes with.
static func health_left() -> float:
	return 1.0 - clampf(StoryState.count(HURT) / 100.0, 0.0, 0.9)


static func remember(share_left: float) -> void:
	StoryState.set_count(HURT, roundi((1.0 - share_left) * 100.0))


static func beat() -> void:
	StoryState.set_count(HURT, 0)
	StoryState.set_count(STAGE, stage() + 1)
