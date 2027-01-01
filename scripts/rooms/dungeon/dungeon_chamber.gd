class_name DungeonChamber
extends Node3D
## Runs a big room that is explored instead of fought in waves. Its children are the parts: zones with their own
## robots, fuses that hold a gate, and finds. The last zone is the goal: beat it and the doors open.
## RoomRunManager loads the room and listens; the rest happens here.

signal enemy_spawned(enemy: EnemyBase)
## What to do next, for the HUD. Empty while there is nothing to say.
signal objective_changed(text: String)
signal clue_found(clue: DungeonClue, first_time: bool)
signal cleared

## How long the view leans towards a gate when something happened to it.
const GLANCE_TIME := 1.3
const GLANCE_PULL := 0.55

@export var title: String = ""
@export var about: String = ""
## The zone behind the gate, which ends the room.
@export var goal_zone: StringName = &""
@export var gate_objective: String = "BREAK THE FUSES"
@export var goal_objective: String = "ENTER THE OFFICE"

var zones: Array[DungeonZone] = []
var fuses: Array[DungeonFuse] = []
var gate: DungeonGate = null
var is_cleared: bool = false
var objective: String = ""

var _glance: int = 0


## The chamber of a room, or null for an ordinary one.
static func find_in(room: Node) -> DungeonChamber:
	return room.get_node_or_null(^"Chamber") as DungeonChamber if room != null else null


func _ready() -> void:
	for node in get_children():
		if node is DungeonZone:
			var zone := node as DungeonZone
			zones.append(zone)
			zone.woken.connect(_on_zone_woken)
			zone.beaten.connect(_on_zone_beaten)
			zone.enemy_spawned.connect(enemy_spawned.emit)
		elif node is DungeonFuse:
			fuses.append(node)
			(node as DungeonFuse).broken.connect(_on_fuse_broken)
		elif node is DungeonGate:
			gate = node
		elif node is DungeonClue:
			(node as DungeonClue).found.connect(clue_found.emit)
	if gate != null:
		gate.set_lock_count(fuses.size())
		gate.opened.connect(_refresh_objective)
	_refresh_objective()


func get_zone(id: StringName) -> DungeonZone:
	for zone in zones:
		if zone.zone_id == id:
			return zone
	return null


func get_broken_count() -> int:
	return fuses.filter(func(f: DungeonFuse) -> bool: return f.is_broken).size()


func get_alive_count() -> int:
	var count := 0
	for zone in zones:
		count += zone.get_alive_count()
	return count


func force_clear() -> void:
	for zone in zones:
		zone.force_beat()
	if gate != null:
		gate.open()


func _on_zone_woken(zone: DungeonZone) -> void:
	# Whoever crawled in opens the gate from the inside, so nobody is left alone in there.
	if zone.zone_id == goal_zone and gate != null and not gate.is_open:
		gate.open()
	_refresh_objective()


func _on_zone_beaten(zone: DungeonZone) -> void:
	CoopPlayerSpawner.revive_downed_players(self, 0.5)
	for fuse in fuses:
		if fuse.zone_id == zone.zone_id:
			fuse.open_up()
	_refresh_objective()
	# A zone somebody woke and left behind has to be beaten too: no robots after the doors open.
	if is_cleared or get_zone(goal_zone).phase != DungeonZone.Phase.BEATEN or get_alive_count() > 0:
		return
	is_cleared = true
	for other in zones:
		other.can_wake = false
	for fuse in fuses:
		fuse.is_guarded = false # A wing nobody woke has nothing left to guard.
	for node in get_children():
		if node is DungeonClue:
			(node as DungeonClue).open_up()
	_refresh_objective()
	cleared.emit()


func _on_fuse_broken(_fuse: DungeonFuse) -> void:
	if gate == null or gate.is_open:
		return
	gate.show_progress(get_broken_count())
	if get_broken_count() >= fuses.size():
		gate.open()
	_refresh_objective()
	_glance_at(gate)


func _refresh_objective() -> void:
	var text := ""
	if is_cleared:
		pass
	elif get_zone(goal_zone).phase == DungeonZone.Phase.BEATEN:
		text = "ROBOTS ARE LEFT IN " + _name_of_fight()
	elif get_zone(goal_zone).phase == DungeonZone.Phase.ASLEEP:
		text = goal_objective if gate == null or gate.is_open else "%s · %d / %d" % [gate_objective, get_broken_count(), fuses.size()]
	if text != objective:
		objective = text
		objective_changed.emit(text)


func _name_of_fight() -> String:
	for zone in zones:
		if zone.phase == DungeonZone.Phase.FIGHTING:
			return zone.title
	return ""


func _glance_at(what: Node3D) -> void:
	var camera := get_tree().get_first_node_in_group(&"main_camera") as IsometricFollowCamera
	if camera == null:
		return
	_glance += 1
	var mine := _glance
	camera.anchor = what
	camera.anchor_pull = GLANCE_PULL
	await get_tree().create_timer(GLANCE_TIME, false).timeout
	if mine == _glance and is_instance_valid(camera):
		camera.anchor = null
