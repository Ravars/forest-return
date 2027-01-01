class_name CollectorDrainState
extends CollectorState
## Kneels and drinks from the sprout in its cage to heal. Enough damage breaks the lock: the sprout gives what was taken
## to the players, and the Collector is left reeling. Hits from behind land on the cage and count double.

const WARNING := 0.6
const TIME := 3.4
## Share of its health it wins back if nobody stops it.
const HEAL := 0.16
## Damage the lock takes, as a share of its health.
const LOCK := 0.07
const BEHIND := 2.0
const STAGGER := 3.2
const GIVES_BACK := 12.0

var _lock_left: float = 0.0
var _next_drop: float = 0.0
var _beam: MeshInstance3D = null


func _begin(_context: Dictionary) -> void:
	_lock_left = collector.health.max_health * LOCK
	_next_drop = WARNING
	collector.begin_attack(name)
	play(&"Drain", 0.25)
	collector.callout("BREAK THE CAGE", CollectorEnemy.COLOR_SAP)
	collector.note_changed.emit("BREAK THE CAGE")
	_beam = SharedFx.column(host(), collector.rig.bone_position(&"Cage"), 0.35, 0.8, 3.2, Color(CollectorEnemy.COLOR_SAP, 0.75), 1.0)


func exit() -> void:
	if is_instance_valid(_beam):
		_beam.queue_free()
	collector.rig.set_sap(1.0)
	collector.note_changed.emit("")


func _tick(delta: float) -> void:
	collector.rig.set_sap(2.5 + 1.5 * sin(elapsed * 14.0))
	if elapsed < WARNING:
		return
	if elapsed < WARNING + TIME:
		collector.health.heal(collector.health.max_health * HEAL / TIME * delta)
	else:
		collector.end_attack(0.5)
		return
	if elapsed >= _next_drop:
		_next_drop += 0.3
		SharedFx.burst(host(), collector.rig.bone_position(&"Cage") + Vector3.UP * 0.3, SharedFx.DROP, CollectorEnemy.COLOR_SAP, 5, 2.5, 0.5, 0.3, 3.0)
		SharedFx.shockwave(host(), ground(), 1.8, Color(CollectorEnemy.COLOR_SAP, 0.6), 0.5)


func on_hit_received(hit_data: HitData) -> bool:
	var from_behind := hit_data.knockback_direction.dot(collector.movement.get_forward()) > 0.3
	_lock_left -= hit_data.damage * (BEHIND if from_behind else 1.0)
	SharedFx.burst(host(), collector.rig.bone_position(&"Cage"), SharedFx.SPARK, CollectorEnemy.COLOR_SAP, 6, 6.0, 0.3, 0.26, 9.0)
	if _lock_left <= 0.0:
		_break()
	return true


func _break() -> void:
	var at := collector.rig.bone_position(&"Cage")
	SharedFx.burst(host(), at, SharedFx.PETAL, CollectorEnemy.COLOR_SAP, 22, 7.0, 0.9, 0.4, 3.0)
	SharedFx.burst(host(), at, SharedFx.SHARD, Color("#EAC479"), 12, 8.0, 0.5, 0.28, 13.0)
	SharedFx.shockwave(host(), ground(), 4.0, CollectorEnemy.COLOR_SAP, 0.45)
	collector.cue("res://assets/audio/shared/shared_hybrid_liberate.wav", 1.0)
	collector.shake(0.4)
	for player in CoopPlayerSpawner.get_all_players(collector):
		if not player.health.is_dead:
			player.health.heal(GIVES_BACK)
	collector.stagger(STAGGER, "CAGE BROKEN")
