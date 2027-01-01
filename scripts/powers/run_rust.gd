class_name RunRust
extends RefCounted
## The price of greed. Danger doors and sealed cages add rust; a full meter turns into a Fault that stays for the
## rest of the run, or until a beaten boss or the rats' tea cleans it. Shared by both players.

const BLACKOUT := &"blackout"
const LEAKS := &"leaks"
const ALARM := &"alarm"

const INFO := {
	BLACKOUT: {"title": "BLACKOUT", "about": "You only see what is near you", "icon": preload("res://assets/ui/icon_fault_blackout.svg")},
	LEAKS: {"title": "LEAKS", "about": "Robots leave acid where they fall", "icon": preload("res://assets/ui/icon_fault_leaks.svg")},
	ALARM: {"title": "ALARM", "about": "One more robot in every wave", "icon": preload("res://assets/ui/icon_fault_alarm.svg")},
}
const ICON := preload("res://assets/ui/icon_rust.svg")
const COLOR := Color("#E07A3A")

const FULL := 100
const DANGER_DOOR := 35
const CAGE := 35
## What cleaning takes off when there is no Fault to remove.
const CLEAN_AMOUNT := 50

const LEAK_DATA := preload("res://resources/enemies/mulch_spitter/mulch_spitter_lob.tres")
const LEAK_RADIUS := 1.3
const LEAK_TIME := 3.5
## Most robots fall at the player's feet: this is the time to step away.
const LEAK_DELAY := 0.6

static var level: int = 0
static var faults: Array[StringName] = []


static func clear() -> void:
	level = 0
	faults.clear()
	RunPowers.revision += 1


static func has(fault: StringName) -> bool:
	return fault in faults


static func is_clean() -> bool:
	return level == 0 and faults.is_empty()


## Returns the Fault this brought, or an empty name. With every Fault already there, the meter just stays full.
static func add(amount: int) -> StringName:
	level += amount
	RunPowers.revision += 1
	if level < FULL:
		return &""
	var left := INFO.keys().filter(func(id: StringName) -> bool: return not has(id))
	if left.is_empty():
		level = FULL
		return &""
	level -= FULL
	var fault: StringName = left.pick_random()
	faults.append(fault)
	return fault


## Takes away the newest Fault, or some rust when there is none. Returns what was cleaned, for a sign; empty if nothing.
static func clean() -> String:
	RunPowers.revision += 1
	if not faults.is_empty():
		return "%s IS GONE" % INFO[faults.pop_back()]["title"]
	var before := level
	level = maxi(level - CLEAN_AMOUNT, 0)
	return "-%d RUST" % (before - level) if before > 0 else ""


## How many robots the Alarm and the valve Full Crew add to a wave.
static func extra_robots() -> int:
	return int(has(ALARM)) + RunPressure.level(RunPressure.CROWD)


static func shape_wave(wave: EnemyWaveConfig) -> EnemyWaveConfig:
	for i in extra_robots():
		wave = RoomDanger.with_one_more(wave)
	return wave


## The original is shared by every room and stays as it is.
static func shape_encounter(encounter: RoomEncounterConfig) -> RoomEncounterConfig:
	if extra_robots() == 0 or encounter == null:
		return encounter
	var louder := encounter.duplicate() as RoomEncounterConfig
	louder.waves = []
	for wave in encounter.waves:
		louder.waves.append(shape_wave(wave))
	return louder


## Leaks: acid grows where a robot fell.
static func leak(enemy: EnemyBase) -> void:
	var room := enemy.get_parent()
	if not has(LEAKS) or room == null or not room.is_inside_tree():
		return
	var at := enemy.global_position
	var ring := SharedFx.telegraph(room, at + Vector3.UP * 0.05, LEAK_RADIUS, LEAK_DELAY, AcidMossPuddle.COLOR_SLUDGE)
	var drip := ring.create_tween()
	drip.tween_interval(LEAK_DELAY)
	drip.tween_callback(func() -> void:
		AcidMossPuddle.spawn(room, at, LEAK_DATA, LEAK_RADIUS, LEAK_TIME, false)
		ring.queue_free())
