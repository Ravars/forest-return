class_name RunPressure
extends RefCounted
## The Pressure Gauge at the way up, once the last boss has been beaten: valves that make every run harder in the way
## the player picks. Each adds pressure. Scrap grows with it, and winning with more of it than before pays seeds, once
## for each form. HubGarden remembers the valves.

const LAST_BOSS := &"oasis_engine"
const FAST := &"fast"
const HARD := &"hard"
const LEAN := &"lean"
const CROWD := &"crowd"
const BOILER := &"boiler"
const SHIFT := &"shift"

const ORDER: Array[StringName] = [FAST, HARD, LEAN, CROWD, SHIFT, BOILER]
## `about` has one line for every level a valve can be opened to; `worth` is the pressure of one level.
const INFO := {
	FAST: {"title": "HOT GEARS", "worth": 1, "icon": preload("res://assets/ui/icon_dash.svg"),
		"about": ["Robots are 12% faster and wait less", "Robots are 24% faster and wait much less"]},
	HARD: {"title": "HEAVY HANDS", "worth": 1, "icon": preload("res://assets/ui/icon_skull_nemesis.svg"),
		"about": ["You take 20% more damage", "You take 40% more damage"]},
	LEAN: {"title": "DRY SAP", "worth": 1, "icon": preload("res://assets/ui/icon_power_sap.svg"),
		"about": ["All healing is 25% weaker", "All healing is 50% weaker"]},
	CROWD: {"title": "FULL CREW", "worth": 2, "icon": preload("res://assets/ui/icon_fault_alarm.svg"),
		"about": ["One more robot in every wave"]},
	SHIFT: {"title": "SHIFT CLOCK", "worth": 1, "icon": preload("res://assets/ui/icon_ui_clock.svg"),
		"about": ["After 8 minutes on a floor, rust keeps rising", "After 6 minutes on a floor, rust keeps rising"]},
	BOILER: {"title": "OPEN BOILER", "worth": 2, "icon": preload("res://assets/ui/icon_ui_crown.svg"),
		"about": ["Bosses blast steam up through the floor"]},
}
const COLOR := Color("#FF8A4C")

const SPEED: Array[float] = [1.0, 1.12, 1.24]
const WAIT: Array[float] = [1.0, 0.8, 0.6]
const HURT: Array[float] = [1.0, 1.2, 1.4]
const HEALING_LOST: Array[float] = [0.0, 0.25, 0.5]
const SHIFT_SECONDS: Array[float] = [INF, 480.0, 360.0]
const SHIFT_RUST := 10
const SHIFT_RUST_PAUSE := 12.0
const SCRAP_SHARE := 0.05 # of every find, for each point of pressure
const SEEDS_PER_LEVEL := 5

## Time in the fights of this floor. Rat rooms and the boss do not count.
static var floor_seconds: float = 0.0
static var _next_rust: float = 0.0


static func is_unlocked() -> bool:
	return StoryState.count(StoryState.BOSS_BEATEN, LAST_BOSS) > 0


static func most(valve: StringName) -> int:
	return (INFO[valve]["about"] as Array).size()


static func level(valve: StringName) -> int:
	return clampi(HubGarden.valve_level(valve), 0, most(valve)) if is_unlocked() else 0


## One level more; after the last one the valve is shut again.
static func turn(valve: StringName) -> void:
	HubGarden.set_valve(valve, (level(valve) + 1) % (most(valve) + 1))
	RunPowers.revision += 1


static func total() -> int:
	var sum := 0
	for valve in ORDER:
		sum += level(valve) * int(INFO[valve]["worth"])
	return sum


static func scrap_bonus() -> float:
	return SCRAP_SHARE * total()


## What winning now would pay this form.
static func seeds_for(form: StringName) -> int:
	return maxi(total() - HubGarden.best_pressure(form), 0) * SEEDS_PER_LEVEL


## The last boss fell. Returns the seeds paid, already in the purse of the run.
static func win(forms: Array[StringName]) -> int:
	var paid := 0
	for form in forms:
		paid += seeds_for(form)
		HubGarden.set_best_pressure(form, maxi(total(), HubGarden.best_pressure(form)))
	if paid > 0:
		RunPowers.find_seeds(paid)
	return paid


static func shape_enemy(enemy: EnemyBase) -> void:
	var fast := level(FAST)
	if fast == 0:
		return
	var faster := enemy.stats.duplicate() as EnemyStats
	faster.move_speed *= SPEED[fast]
	faster.acceleration *= SPEED[fast]
	faster.state_transition_delay *= WAIT[fast]
	enemy.stats = faster
	enemy.movement.stats = faster


static func start_floor() -> void:
	floor_seconds = 0.0
	_next_rust = 0.0


## Seconds until the shift is over; negative after that.
static func shift_left() -> float:
	return SHIFT_SECONDS[level(SHIFT)] - floor_seconds


## Call while a floor is being played. Returns the rust that is due now.
static func tick(delta: float) -> int:
	if level(SHIFT) == 0:
		return 0
	floor_seconds += delta
	if shift_left() > 0.0 or (RunRust.level >= RunRust.FULL and RunRust.faults.size() == RunRust.INFO.size()):
		return 0
	_next_rust -= delta
	if _next_rust > 0.0:
		return 0
	_next_rust = SHIFT_RUST_PAUSE
	return SHIFT_RUST
