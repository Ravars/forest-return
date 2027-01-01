class_name CollectorRageState
extends CollectorState
## At half health: it curls up, bursts open and pushes everybody away. From here on everything it does goes further.

const BURST := 0.42
const END := 1.1
const RADIUS := 4.2
const DAMAGE := 8.0

var _has_burst: bool = false


func _begin(_context: Dictionary) -> void:
	_has_burst = false
	collector.enraged = true
	collector.movement.halt_immediately()
	collector.guard.raise_for(END)
	play(&"Rage")
	warn_circle(ground(), RADIUS, BURST)


func _tick(_delta: float) -> void:
	if elapsed >= BURST and not _has_burst:
		_has_burst = true
		collector.strike_circle(collector.global_position, RADIUS, DAMAGE, HitData.HitStrength.MID, 13.0)
		collector.shake(0.5)
		SharedFx.shockwave(host(), ground(), RADIUS, CollectorEnemy.COLOR_DANGER, 0.4)
		SharedFx.burst(host(), collector.global_position + Vector3.UP * 1.6, SharedFx.PUFF, Color(0.85, 0.85, 0.85, 0.7), 18, 7.0, 0.8, 1.0, -0.5, Vector3.UP, 180.0)
		_add_embers()
	if elapsed >= END:
		collector.end_attack(0.4)


func _add_embers() -> void:
	var embers := SharedFx.make_particles(SharedFx.SPARK, Color("#FF6A3C"), 12, 2.2, 0.8, 0.24, -3.0)
	embers.local_coords = false
	collector.model_root.add_child(embers)
	embers.position.y = 1.9
	embers.one_shot = false
	embers.emitting = true
