class_name AegisCanisterAIController
extends Node
## Chooses which ally to shield and where the wall has to stand.

## Fragile or high-value ranged allies, most worth protecting first.
const WARD_PRIORITY := {
	&"n10_thorn_rifleman": 6.0,
	&"03_mulch_spitter": 5.0,
	&"07_sap_siphon": 5.0,
	&"10_pitcher_mortar": 4.5,
	&"09_vial_hauler": 4.5,
	&"n1_sprinkler_spire": 3.0,
	&"12_glasswing_skimmer": 2.0,
}
const WARD_REFRESH := 0.5

var aegis: AegisCanisterEnemy
var ward: EnemyBase = null
var _refresh: float = 0.0


func setup(p_aegis: AegisCanisterEnemy) -> void:
	aegis = p_aegis


func is_engaged() -> bool:
	return aegis != null and aegis.sensor.is_aggroed and aegis.sensor.has_valid_target()


func update_ward(delta: float) -> void:
	_refresh -= delta
	if _refresh > 0.0 and is_instance_valid(ward) and not ward.health.is_dead:
		return
	_refresh = WARD_REFRESH
	ward = find_ward()


func find_ward() -> EnemyBase:
	var best: EnemyBase = null
	var best_score := -INF
	for node in aegis.get_tree().get_nodes_in_group(&"enemies"):
		var ally := node as EnemyBase
		if ally == null or ally == aegis or ally is AegisCanisterEnemy or ally.health == null or ally.health.is_dead:
			continue
		var distance := aegis.global_position.distance_to(ally.global_position)
		if distance > aegis.guard_data.ward_search_radius:
			continue
		var priority: float = WARD_PRIORITY.get(ally.stats.enemy_id, 0.0)
		if priority <= 0.0:
			continue
		# Stay loyal to the current ward unless another one is clearly better.
		var score := priority - distance * 0.25 + (1.5 if ally == ward else 0.0)
		if score > best_score:
			best_score = score
			best = ally
	return best


## Where the cart wants to stand: on the ward-player line, or pressing in on its own.
func get_guard_position() -> Vector3:
	if not is_engaged():
		return aegis.global_position
	var player := aegis.sensor.target.global_position
	var data := aegis.guard_data
	if is_instance_valid(ward) and not ward.health.is_dead:
		var line := player - ward.global_position
		line.y = 0.0
		var gap := line.length()
		if gap > data.ward_distance + data.min_player_distance:
			return ward.global_position + line / gap * data.ward_distance
	var away := aegis.global_position - player
	away.y = 0.0
	return player + (away.normalized() if away.length() > 0.05 else Vector3.BACK) * data.min_player_distance


func should_pulse() -> bool:
	if not is_engaged() or aegis.pulse_cooldown_remaining > 0.0 or not aegis.is_attack_ready() or not aegis.barrier.is_up:
		return false
	var local := aegis.to_local(aegis.sensor.target.global_position)
	var data := aegis.guard_data
	return absf(local.x) <= data.shield_width * 0.5 and local.z < 0.0 and local.z >= -(data.shield_offset + data.pulse_reach * 0.8)
