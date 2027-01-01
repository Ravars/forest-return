class_name CollectorSweepState
extends CollectorState
## For whoever stays too close: a full turn with the saw. Raging, it does not stop turning: it chases the player like a
## spinning top and is dizzy afterwards.

const WARNING := 0.7
const END := 1.5
const RADIUS := 3.1
const DAMAGE := 15.0
const WHIRL_TIME := 2.0
const WHIRL_RADIUS := 2.3
const WHIRL_DAMAGE := 9.0
const WHIRL_BEAT := 0.5
const WHIRL_SPEED := 1.35
const DIZZY := 1.7

var _has_hit: bool = false
var _whirl: float = -1.0 # Seconds into the chase; negative before it.
var _next: float = 0.0


func _begin(_context: Dictionary) -> void:
	_has_hit = false
	_whirl = -1.0
	collector.begin_attack(name)
	play(&"Sweep")
	warn_circle(ground(), RADIUS, WARNING)


func exit() -> void:
	collector.set_player_body_passthrough(false)


func _tick(delta: float) -> void:
	if _whirl >= 0.0:
		_chase(delta)
		return
	if elapsed >= WARNING and not _has_hit:
		_has_hit = true
		collector.strike_circle(collector.global_position, RADIUS, DAMAGE, HitData.HitStrength.MID, 8.0)
		_ring(RADIUS)
		collector.shake(0.2)
		if collector.enraged:
			_whirl = 0.0
			_next = WHIRL_BEAT * 1.3 # Time to get out after the first turn.
			play(&"Whirl", 0.05)
			collector.set_player_body_passthrough(true)
			return
	if elapsed >= END:
		collector.end_attack()


func _chase(delta: float) -> void:
	_whirl += delta
	collector.movement.set_move_direction(collector.aim(), WHIRL_SPEED, 0.6)
	if _whirl >= _next:
		_next += WHIRL_BEAT
		collector.strike_circle(collector.global_position, WHIRL_RADIUS, WHIRL_DAMAGE, HitData.HitStrength.LIGHT, 7.0)
		_ring(WHIRL_RADIUS)
	if _whirl >= WHIRL_TIME:
		state_machine.transition_to(&"Stagger", {"time": DIZZY, "text": "DIZZY"})


func _ring(radius: float) -> void:
	SharedFx.shockwave(host(), ground(), radius, CollectorEnemy.COLOR_SPARK, 0.3)
	var at := collector.global_transform
	at.origin += Vector3.UP * 1.2
	SharedFx.slash(host(), at, radius * 0.5, radius, 90.0, 340.0, CollectorEnemy.COLOR_SPARK, 0.26)
	collector.cue(CollectorEnemy.SAW_SWING, -1.0)
