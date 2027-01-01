class_name RoomDanger
extends RefCounted
## What makes the room behind a danger door harder. One rule per room; the door shows it before anybody enters.
## In return the room gives a power of at least REWARD_LEVEL, and more scrap.

const SWARM := &"swarm"
const PLATED := &"plated"
const OVERCLOCKED := &"overclocked"
const UNSTABLE := &"unstable"

const INFO := {
	SWARM: {"title": "ONE MORE WAVE", "about": "One more wave than usual"},
	PLATED: {"title": "THICK PLATES", "about": "Robots have 40% more health"},
	OVERCLOCKED: {"title": "OVERCLOCKED", "about": "Robots are faster and wait less"},
	UNSTABLE: {"title": "UNSTABLE", "about": "Robots blow up after they fall"},
}
const COLOR := Color("#FF5A3C")
const DOOR_CHANCE := 0.4
const REWARD_LEVEL := 2
const SCRAP := 15

const PLATE_HEALTH := 1.4
const CLOCK_SPEED := 1.25
const CLOCK_DELAY := 0.5
const BLAST_RADIUS := 2.1
const BLAST_DELAY := 0.95
const BLAST_DAMAGE := 16.0


static func pick() -> StringName:
	return INFO.keys().pick_random()


## The waves of `encounter` under this rule. The original is shared by every room and stays as it is.
static func shape_encounter(encounter: RoomEncounterConfig, danger: StringName) -> RoomEncounterConfig:
	if danger != SWARM or encounter == null or encounter.waves.is_empty():
		return encounter
	var harder := encounter.duplicate() as RoomEncounterConfig
	harder.waves = encounter.waves.duplicate()
	harder.waves.append(encounter.waves.back())
	return harder


## The answer to a broken cage: the hardest wave of an encounter, with one robot more.
static func build_ambush(encounter: RoomEncounterConfig) -> RoomEncounterConfig:
	if encounter == null or encounter.waves.is_empty():
		return null
	var ambush := RoomEncounterConfig.new()
	ambush.encounter_name = "Ambush"
	ambush.waves = [with_one_more(encounter.waves.back())]
	return ambush


## A copy of `wave` with one robot more, of the kind that comes in the largest numbers.
static func with_one_more(wave: EnemyWaveConfig) -> EnemyWaveConfig:
	var bigger := wave.duplicate() as EnemyWaveConfig
	bigger.entries = wave.entries.duplicate()
	var pick := -1
	for i in bigger.entries.size():
		if bigger.entries[i] != null and (pick < 0 or bigger.entries[i].max_count > bigger.entries[pick].max_count):
			pick = i
	if pick >= 0:
		var entry := bigger.entries[pick].duplicate() as EnemyWaveEntry
		entry.min_count += 1
		entry.max_count += 1
		bigger.entries[pick] = entry
	return bigger


## Called for every robot of the waves as it lands.
static func shape_enemy(enemy: EnemyBase, danger: StringName) -> void:
	match danger:
		PLATED:
			enemy.health.max_health *= PLATE_HEALTH
			enemy.health.current_health *= PLATE_HEALTH
			enemy.health.health_changed.emit(enemy.health.current_health, enemy.health.max_health)
		OVERCLOCKED:
			var faster := enemy.stats.duplicate() as EnemyStats
			faster.move_speed *= CLOCK_SPEED
			faster.acceleration *= CLOCK_SPEED
			faster.state_transition_delay *= CLOCK_DELAY
			enemy.stats = faster
			enemy.movement.stats = faster
		UNSTABLE:
			enemy.died.connect(_blow_up_soon)


static func _blow_up_soon(enemy: EnemyBase) -> void:
	var room := enemy.get_parent()
	if room == null or not room.is_inside_tree():
		return
	var at := enemy.global_position
	var ring := SharedFx.telegraph(room, at + Vector3.UP * 0.05, BLAST_RADIUS, BLAST_DELAY, Color("#FF2A5F"))
	var fuse := ring.create_tween()
	fuse.tween_interval(BLAST_DELAY)
	fuse.tween_callback(func() -> void:
		_blast(room, at)
		ring.queue_free())


static func _blast(room: Node, at: Vector3) -> void:
	SharedFx.shockwave(room, at + Vector3.UP * 0.07, BLAST_RADIUS, COLOR, 0.3)
	SharedFx.burst(room, at + Vector3.UP * 0.5, SharedFx.SPARK, Color("#FFD9A0"), 14, 9.0, 0.35, 0.3, 9.0)
	SharedFx.burst(room, at + Vector3.UP * 0.5, SharedFx.PUFF, Color(0.12, 0.1, 0.1, 0.85), 8, 3.0, 0.7, 0.9, -1.0)
	for player in CoopPlayerSpawner.get_all_players(room):
		var away := player.global_position - at
		if player.health.is_dead or absf(away.y) > 2.0 or Vector2(away.x, away.z).length() > BLAST_RADIUS:
			continue
		away.y = 0.0
		player.hurtbox.receive_hit(HitData.create(BLAST_DAMAGE, HitData.HitStrength.MID, 5.0, away.normalized()))
