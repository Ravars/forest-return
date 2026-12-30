class_name SovereignVines
extends Node
## Phase 3: the four vines that burst out of the dome strike at whoever comes close to their corner of the
## throne. Each shows its lane first, lashes along it and then hangs limp for a while.

const SIDES := 4
const FIRST_ANGLE := PI / 4.0
const START := 1.8

var _boss: SovereignGlasshouseBoss = null
var _rest: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _shared_rest: float = 0.0
var _vine: int = -1
var _windup: float = 0.0
var _lane: MeshInstance3D = null


func setup(boss: SovereignGlasshouseBoss) -> void:
	_boss = boss


## Flat direction of a vine's lane.
func get_direction(vine: int) -> Vector3:
	return Vector3.BACK.rotated(Vector3.UP, FIRST_ANGLE + TAU * float(vine) / float(SIDES))


func is_winding_up() -> bool:
	return _vine >= 0


func can_strike() -> bool:
	return _boss.current_phase >= 3 and not _boss.health.is_dead \
		and not _boss.state_machine.get_current_state_name() in [&"Dome_Shatter", &"Stagger", &"Crush_Slam", &"Death_Liberation"]


func _physics_process(delta: float) -> void:
	if _boss == null:
		return
	_shared_rest = maxf(_shared_rest - delta, 0.0)
	for i in SIDES:
		_rest[i] = maxf(_rest[i] - delta, 0.0)
	if not can_strike():
		_cancel()
		return
	if _vine >= 0:
		_windup -= delta
		if _windup <= 0.0:
			_lash()
		return
	if _shared_rest > 0.0:
		return
	for player in _boss.get_living_players():
		var offset := player.global_position - _boss.global_position
		offset.y = 0.0
		if offset.length() > _boss.boss_data.vine_trigger_range:
			continue
		var vine := _nearest(offset)
		if _rest[vine] <= 0.0:
			_warn(vine)
			return


func _nearest(offset: Vector3) -> int:
	var best := 0
	for i in range(1, SIDES):
		if offset.dot(get_direction(i)) > offset.dot(get_direction(best)):
			best = i
	return best


func _warn(vine: int) -> void:
	var data := _boss.boss_data
	_vine = vine
	_windup = data.vine_windup
	var out := get_direction(vine)
	var from := _boss.global_position + Vector3.UP * 0.09
	_lane = SharedFx.lane(_boss.get_parent(), PackedVector3Array([from + out * START, from + out * data.vine_reach]), data.vine_half_width * 2.0, data.vine_windup, LightPainter.COLOR_HOT)
	SharedFx.burst(_boss.get_parent(), _boss.global_position + out * START + Vector3.UP * 1.6, SharedFx.GLOW, SovereignGlasshouseBoss.COLOR_MINT, 8, 1.6, data.vine_windup, 0.5, -0.5)


func _lash() -> void:
	var data := _boss.boss_data
	var out := get_direction(_vine)
	_rest[_vine] = data.vine_rest
	_shared_rest = data.vine_gap
	_vine = -1
	_clear_lane()
	var host := _boss.get_parent()
	var yaw := atan2(-out.z, out.x)
	for i in 6:
		var along := lerpf(START, data.vine_reach - 0.2, i / 5.0)
		TankFx.root_spike(host, _boss.global_position + out * along, yaw, 38.0, 0.75 + 0.1 * i, 0.018 * i, 0.4)
	SharedFx.dust_ring(host, _boss.global_position + out * data.vine_reach * 0.8 + Vector3.UP * 0.1, 0.8, Color(0.80, 0.80, 0.74, 0.85), 8, 3.0, 0.8, 0.5)
	if _boss.audio_controller != null:
		_boss.audio_controller.play_cue("res://assets/audio/enemies_f3/maw_weaver/mawweaver_tendril_snap.wav", 0.0)
	for player in _boss.get_living_players():
		var offset := player.global_position - _boss.global_position
		offset.y = 0.0
		var along := offset.dot(out)
		if along > 0.0 and along <= data.vine_reach + 0.3 and absf(offset.cross(out).y) <= data.vine_half_width + 0.2:
			_boss.hit_player(player, data.vine_damage, HitData.HitStrength.MID, 8.0, _boss.global_position)


func _cancel() -> void:
	_vine = -1
	_clear_lane()


func _clear_lane() -> void:
	if is_instance_valid(_lane):
		_lane.queue_free()
	_lane = null
