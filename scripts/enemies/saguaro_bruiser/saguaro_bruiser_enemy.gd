class_name SaguaroBruiserEnemy
extends EnemyBase
## 21 — The Saguaro-Bruiser (Floor 4 — Heavy).
## Two arms, three blows: left hook, right slam, both together. Hits from a side wear that arm down, hits
## from the front the arm that is swinging. A broken arm takes its blows with it; with none it can only follow.

signal arm_broken(arm: StringName)

const LEFT := &"L"
const RIGHT := &"R"
## Which arms a blow needs.
const NEEDS := {&"Hook": [LEFT], &"Slam": [RIGHT], &"Clap": [LEFT, RIGHT]}
## This far off the middle, a hit counts as coming from that side.
const SIDE := 0.35

@export var bruiser_data: SaguaroBruiserData
@export var free_on_death: bool = false

var vfx: SaguaroBruiserVfx = null
var arm_health: Dictionary = {}
var _arms: Dictionary = {}
var _stumps: Dictionary = {}
var _last_attack: StringName = &""


func _on_enemy_ready() -> void:
	if bruiser_data == null:
		bruiser_data = SaguaroBruiserData.new()
	for arm: StringName in [LEFT, RIGHT]:
		arm_health[arm] = bruiser_data.arm_health
		_arms[arm] = model_root.find_child("Bruiser_Arm" + arm, true, false)
		_stumps[arm] = model_root.find_child("Bruiser_Stump" + arm, true, false)
		(_stumps[arm] as Node3D).visible = false
	vfx = SaguaroBruiserVfx.new()
	add_child(vfx)
	vfx.setup(self)


func has_arm(arm: StringName) -> bool:
	return arm_health[arm] > 0.0


func can_use(attack: StringName) -> bool:
	return NEEDS[attack].all(has_arm)


## The next blow, never the same twice while there is a choice. Empty: nothing to do yet, or no arms left.
func choose_attack() -> StringName:
	if not sensor.is_aggroed or not sensor.has_valid_target() or not is_attack_ready() \
			or sensor.get_distance_to_target() > bruiser_data.trigger_range:
		return &""
	var options: Array[StringName] = []
	for attack: StringName in NEEDS:
		if can_use(attack):
			options.append(attack)
	if options.size() > 1:
		options.erase(_last_attack)
	if options.is_empty():
		return &""
	_last_attack = options.pick_random()
	return _last_attack


func windup_time(attack: StringName) -> float:
	return {&"Hook": bruiser_data.hook_windup, &"Slam": bruiser_data.slam_windup, &"Clap": bruiser_data.clap_windup}[attack]


func strike(attack: StringName) -> bool:
	var forward := movement.get_forward()
	var landed := false
	if attack == &"Hook":
		var reach := bruiser_data.hook_reach
		var half := deg_to_rad(bruiser_data.hook_half_angle)
		landed = GroundStrike.hit_players(self, global_position, bruiser_data.hook_damage, HitData.HitStrength.MID, 9.0,
			func(o: Vector3) -> bool: return o.length() <= reach and (o.length() < 0.4 or forward.angle_to(o) <= half))
	else:
		var clap := attack == &"Clap"
		var radius := bruiser_data.clap_radius if clap else bruiser_data.slam_radius
		landed = GroundStrike.hit_players(self, strike_centre(attack), bruiser_data.clap_damage if clap else bruiser_data.slam_damage,
			HitData.HitStrength.HEAVY if clap else HitData.HitStrength.MID, 9.0, func(o: Vector3) -> bool: return o.length() <= radius)
	emit_vfx_event(&"strike", {"attack": attack, "landed": landed})
	return landed


func strike_centre(attack: StringName) -> Vector3:
	return global_position + movement.get_forward() * (bruiser_data.clap_ahead if attack == &"Clap" else bruiser_data.slam_ahead)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	var arm := _arm_hit_by(hit_data)
	if arm == &"" or not has_arm(arm):
		return
	arm_health[arm] -= hit_data.damage
	if arm_health[arm] > 0.0:
		emit_vfx_event(&"arm_hurt", {"arm": arm})
		return
	_break_arm(arm, hit_data)


func _arm_hit_by(hit_data: HitData) -> StringName:
	var direction := -hit_data.knockback_direction
	if hit_data.source is Node3D:
		direction = (hit_data.source as Node3D).global_position - global_position
	direction.y = 0.0
	if direction.length() < 0.05:
		return &""
	var side := direction.normalized().dot(global_basis.x.normalized())
	var state := String(state_machine.get_current_state_name())
	if absf(side) < SIDE or direction.normalized().dot(movement.get_forward()) > 0.75:
		if state.begins_with("Hook") and has_arm(LEFT):
			return LEFT
		if state.begins_with("Slam") and has_arm(RIGHT):
			return RIGHT
	# Struck square on, or on a side that is bare already: the arm that is left.
	var arm := LEFT if side < 0.0 else RIGHT
	return arm if has_arm(arm) else (RIGHT if arm == LEFT else LEFT)


func _break_arm(arm: StringName, hit_data: HitData) -> void:
	arm_health[arm] = 0.0
	(_arms[arm] as Node3D).visible = false
	(_stumps[arm] as Node3D).visible = true
	if not has_arm(LEFT) and not has_arm(RIGHT):
		health.damage_multiplier = resting_multiplier()
	emit_vfx_event(&"arm_off", {"arm": arm, "mesh": (_arms[arm] as MeshInstance3D).mesh, "direction": hit_data.knockback_direction})
	arm_broken.emit(arm)
	state_machine.transition_to(&"Arm_Break", {}, true)


## Damage it takes outside its openings.
func resting_multiplier() -> float:
	return 1.0 if has_arm(LEFT) or has_arm(RIGHT) else bruiser_data.armless_damage_multiplier
