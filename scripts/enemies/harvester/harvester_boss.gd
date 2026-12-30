class_name HarvesterBoss
extends EnemyBase
## Floor 1 Boss: B1 — The Harvester (Furnace-Mech Guardian).
##
## Three phases (100%, 50%, 25% HP). Three armoured parts break where they are struck: the missile
## pod (fewer missiles), the crane pauldron (no more backhand) and the boiler jacket on its back
## (longer venting). Every broken part also raises the damage the boss takes.
## Openings: venting after each attack string, baiting a charge into a wall, a heavy hit into the
## open furnace, and breaking poise.

signal phase2_started
signal frenzy_started
signal part_broken(part: StringName, broken_count: int)
signal part_damaged(part: StringName, ratio: float)
signal missile_launched(missile: HomingScrapMissile)
signal slag_launched(hazard: MoltenSlagHazard, index: int)
signal shock_ring_released
@warning_ignore("unused_signal")
signal furnace_choked
@warning_ignore("unused_signal")
signal poise_broken
@warning_ignore("unused_signal")
signal plant_liberated(boss: HarvesterBoss)

const COLOR_FURNACE := Color("#FF5E00")
const COLOR_AMBER := Color("#FF9E2C")
const COLOR_COOLANT := Color("#5CE1E6")

const PART_POD := &"Missile_Pod"
const PART_CRANE := &"Crane"
const PART_BOILER := &"Boiler"
const PARTS: Array[StringName] = [PART_POD, PART_CRANE, PART_BOILER]
## Armour mesh hidden when the part breaks.
const PART_MESHES: Dictionary[StringName, String] = {
	PART_POD: "Pod_Armor", PART_CRANE: "Crane_Armor", PART_BOILER: "Boiler_Armor",
}
## Where each part sits in boss space; the part nearest to the strike takes the damage.
const PART_ANCHORS: Dictionary[StringName, Vector3] = {
	PART_POD: Vector3(1.2, 2.4, -0.45), PART_CRANE: Vector3(-1.2, 2.0, -0.45), PART_BOILER: Vector3(0.0, 1.5, 1.2),
}


func is_boss() -> bool:
	return true
const PART_LABELS: Dictionary[StringName, String] = {
	PART_POD: "POD BROKEN", PART_CRANE: "CRANE BROKEN", PART_BOILER: "BOILER BROKEN",
}

## Where the crusher fist lands, in boss space.
const CRUSHER_IMPACT := Vector3(1.0, 0.0, -2.0)
const FURNACE_MOUTH := Vector3(0.0, 1.05, -1.25)
## Charges crash when a wall is this close ahead of the ram.
const RAM_REACH := 2.0
const RAM_HALF_WIDTH := 0.9
const ARENA_HALF_EXTENTS := Vector2(11.0, 9.0)

const UNSTAGGERABLE_STATES: Array[StringName] = [
	&"Intro_Awaken", &"P2_Transition_OpenFurnace", &"Stagger_Overheat", &"Death_PlantLiberation",
]
## Losing a part or entering the frenzy does not interrupt these.
const UNINTERRUPTIBLE_STATES: Array[StringName] = [
	&"Intro_Awaken", &"P2_Transition_OpenFurnace", &"Stagger_Overheat", &"Death_PlantLiberation",
	&"Wall_Crash", &"PartBreak_Recoil", &"Vent_Winded",
]

@export var boss_data: HarvesterBossData
@export var skip_intro: bool = false

@onready var ai: HarvesterAIController = $HarvesterAIController
@onready var crane_sweep_hitbox: Hitbox3D = $CraneSweepHitbox3D
@onready var crusher_slam_hitbox: Hitbox3D = $CrusherSlamHitbox3D
@onready var furnace_ring_hitbox: Hitbox3D = $FurnaceRingHitbox3D
@onready var ram_hitbox: Hitbox3D = $RamHitbox3D
@onready var vfx: HarvesterVfxController = $HarvesterVfxController

var current_phase: int = 1
var poise_accumulated: float = 0.0
var parts_broken: int = 0
var last_broken_part: StringName = &""
## Windup of the attack being performed; effects read it to stay in sync.
var attack_windup: float = 0.0
## Direction and length of the current Tread Charge.
var charge_direction: Vector3 = Vector3.FORWARD
var charge_length: float = 0.0
## World yaw the current flame sweep is centred on.
var flame_center_yaw: float = 0.0
## True while the furnace is spitting its flame jet.
var flame_burning: bool = false

var guard: BossGuard = null

var _part_health: Dictionary[StringName, float] = {}
var _damage_override: float = 0.0
var _last_damage_taken: float = 0.0
var _skeleton: Skeleton3D = null


func _on_enemy_ready() -> void:
	# Boss uses the top-center HudScreen GlassGauge instead of an overhead bar.
	show_overhead_health_bar = false
	if boss_data == null:
		boss_data = HarvesterBossData.new()

	health.threshold_ratios = [boss_data.phase2_hp_ratio, boss_data.frenzy_hp_ratio]
	health.initialize(stats.max_health)
	health.threshold_crossed.connect(_on_health_threshold_crossed)
	health.damaged.connect(_on_health_damaged)
	for part in PARTS:
		_part_health[part] = boss_data.part_health

	var skeletons := model_root.find_children("*", "Skeleton3D", true, false) if model_root != null else []
	if not skeletons.is_empty():
		_skeleton = skeletons[0] as Skeleton3D

	_build_attack_shapes()
	for hitbox: Hitbox3D in _attack_hitboxes():
		hitbox.owner_entity = self
	deactivate_all_attack_hitboxes()

	guard = BossGuard.attach(self, boss_data.furnace_slam_radius + 0.3, Vector3(2.7, 2.7, 2.7))
	ai.setup(self)
	vfx.setup(self)

	if skip_intro and state_machine.has_state(&"Idle"):
		_skip_intro_to_idle.call_deferred()


func _skip_intro_to_idle() -> void:
	if not health.is_dead and state_machine.get_current_state_name() == &"Intro_Awaken":
		state_machine.transition_to(&"Idle")


func _process(delta: float) -> void:
	super._process(delta)
	ai.tick_cooldowns(delta)


## Hit volumes are built from the data resource, so they always match the floor warnings.
func _build_attack_shapes() -> void:
	var wedge := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for y: float in [-1.0, 1.0]:
		points.append(Vector3(0.0, y, 0.4))
		for i in range(13):
			var a := deg_to_rad(boss_data.crane_sweep_arc_degrees * (float(i) / 12.0 - 0.5))
			points.append(Vector3(sin(a) * boss_data.crane_sweep_radius, y, -cos(a) * boss_data.crane_sweep_radius))
	wedge.points = points
	_set_shape(crane_sweep_hitbox, wedge)
	_set_shape(crusher_slam_hitbox, _cylinder(boss_data.crusher_slam_radius))
	crusher_slam_hitbox.position = CRUSHER_IMPACT + Vector3(0.0, 1.0, 0.0)
	_set_shape(furnace_ring_hitbox, _cylinder(boss_data.furnace_slam_radius))


func _cylinder(radius: float) -> CylinderShape3D:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 1.9
	return shape


func _set_shape(hitbox: Hitbox3D, shape: Shape3D) -> void:
	(hitbox.get_node(^"CollisionShape3D") as CollisionShape3D).shape = shape


func get_bone_position(bone_name: String) -> Vector3:
	var bone := _skeleton.find_bone(bone_name) if _skeleton != null else -1
	if bone < 0:
		return global_position
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(bone).origin


# --- Breakable parts --------------------------------------------------------

func is_part_intact(part: StringName) -> bool:
	return _part_health.get(part, 0.0) > 0.0


func get_intact_part_count() -> int:
	return PARTS.size() - parts_broken


## Intact parts ordered by distance to where the attacker struck.
func _get_parts_near_hit(hit_data: HitData) -> Array[StringName]:
	var strike := global_position
	if hit_data != null and is_instance_valid(hit_data.source) and hit_data.source is Node3D:
		strike += ((hit_data.source as Node3D).global_position - global_position).limit_length(1.6)
	var local := to_local(strike)
	var parts: Array[StringName] = PARTS.filter(is_part_intact)
	parts.sort_custom(func(a: StringName, b: StringName) -> bool:
		return _flat_distance(PART_ANCHORS[a], local) < _flat_distance(PART_ANCHORS[b], local)
	)
	return parts


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Wears down the part nearest to the strike; heavy hits also crack its neighbour.
## Returns true if a part broke.
func damage_parts(amount: float, hit_data: HitData) -> bool:
	var parts := _get_parts_near_hit(hit_data)
	var broke := false
	var reach := 2 if hit_data != null and hit_data.is_heavy() else 1
	for i in range(mini(reach, parts.size())):
		var part := parts[i]
		_part_health[part] = maxf(_part_health[part] - amount * (1.0 if i == 0 else 0.4), 0.0)
		if _part_health[part] <= 0.0:
			_break_part(part)
			broke = true
		else:
			part_damaged.emit(part, _part_health[part] / boss_data.part_health)
	return broke


func _break_part(part: StringName) -> void:
	last_broken_part = part
	parts_broken += 1
	_refresh_damage_multiplier()
	var armour := model_root.find_child(PART_MESHES[part], true, false) as Node3D
	if armour != null:
		armour.visible = false
	show_callout(PART_LABELS[part], COLOR_AMBER)
	part_broken.emit(part, parts_broken)


func get_base_damage_multiplier() -> float:
	return 1.0 + float(parts_broken) * boss_data.part_break_damage_bonus


## Lets a state raise the damage multiplier on top of the broken parts; 1 ends the bonus.
func set_damage_bonus(multiplier: float) -> void:
	_damage_override = multiplier
	_refresh_damage_multiplier()


func _refresh_damage_multiplier() -> void:
	health.damage_multiplier = get_base_damage_multiplier() * maxf(_damage_override, 1.0)


# --- Attack helpers ---------------------------------------------------------

func _attack_hitboxes() -> Array[Hitbox3D]:
	return [crane_sweep_hitbox, crusher_slam_hitbox, furnace_ring_hitbox, ram_hitbox]


func deactivate_all_attack_hitboxes() -> void:
	for hitbox: Hitbox3D in _attack_hitboxes():
		if hitbox != null:
			hitbox.deactivate()


## Plays `clip` so that its strike frame (`clip_strike_time`) lands after `windup` seconds.
func play_windup(clip: StringName, clip_strike_time: float, windup: float, blend: float = 0.08) -> void:
	attack_windup = windup
	anim_controller.play(clip, blend, clip_strike_time / maxf(windup, 0.05), true)


## Returns the running clip to normal speed for the strike itself.
func play_strike(clip: StringName) -> void:
	anim_controller.play(clip, 0.0, 1.0)


func finish_attack() -> void:
	state_machine.transition_to(ai.get_state_after_attack())


## Free distance ahead of the ram along `direction`, up to `max_distance`.
func get_clear_distance(direction: Vector3, max_distance: float) -> float:
	var forward := direction.normalized()
	var side := forward.cross(Vector3.UP) * RAM_HALF_WIDTH
	var best := max_distance
	for offset: Vector3 in [Vector3.ZERO, side, -side]:
		var from := global_position + offset + Vector3(0.0, 0.9, 0.0)
		var query := PhysicsRayQueryParameters3D.create(from, from + forward * max_distance, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			best = minf(best, from.distance_to(hit["position"]))
	return best


func is_wall_ahead(direction: Vector3) -> bool:
	return get_clear_distance(direction, RAM_REACH) < RAM_REACH


## True when nothing solid stands between the furnace mouth and `point`. Pillars give cover.
func has_line_of_fire(point: Vector3) -> bool:
	var from := global_position + Vector3(0.0, 0.9, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, Vector3(point.x, from.y, point.z), 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func clamp_to_arena(point: Vector3) -> Vector3:
	var center := _get_arena_center()
	return Vector3(
		clampf(point.x, center.x - ARENA_HALF_EXTENTS.x, center.x + ARENA_HALF_EXTENTS.x),
		0.0,
		clampf(point.z, center.z - ARENA_HALF_EXTENTS.y, center.z + ARENA_HALF_EXTENTS.y)
	)


func _get_arena_center() -> Vector3:
	return (get_parent() as Node3D).global_position if get_parent() is Node3D else Vector3.ZERO


func get_living_players() -> Array[Node3D]:
	var players: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group(&"player"):
		if node is Node3D and not (node is PlayerBase and (node as PlayerBase).health.is_dead):
			players.append(node as Node3D)
	return players


## Floor position of a living player, `lead` seconds ahead. Cycles through co-op players.
func predict_player_position(index: int = 0, lead: float = 0.0) -> Vector3:
	var players := get_living_players()
	if players.is_empty():
		return clamp_to_arena(global_position)
	var target := players[index % players.size()]
	var at := target.global_position
	if target is CharacterBody3D:
		at += (target as CharacterBody3D).velocity.limit_length(6.0) * lead
	return clamp_to_arena(at)


func push_players_away(force: float, radius: float) -> void:
	for target in get_living_players():
		var diff := target.global_position - global_position
		diff.y = 0.0
		if diff.length() > radius or not target is PlayerBase:
			continue
		var push_dir := diff.normalized() if diff.length_squared() > 0.0001 else movement.get_forward()
		(target as PlayerBase).movement.apply_impulse(push_dir * force, 0.0, 14.0)


## Drags every player towards the furnace. Super armour resists, walls and pillars block.
func apply_vacuum_pull(delta: float) -> void:
	var strength: float = HarvesterBossData.for_phase(boss_data.vacuum_pull_strength, current_phase)
	for target in get_living_players():
		var to_boss := global_position - target.global_position
		to_boss.y = 0.0
		if to_boss.length_squared() < 0.04 or not target is CharacterBody3D:
			continue
		if target is PlayerBase:
			var st := (target as PlayerBase).state_machine.current_state
			if st != null and st.has_super_armor():
				continue
		(target as CharacterBody3D).move_and_collide(to_boss.normalized() * strength * delta)


func get_missile_count() -> int:
	if not is_part_intact(PART_POD):
		return boss_data.broken_pod_missile_count
	return HarvesterBossData.for_phase(boss_data.missile_count, current_phase)


func spawn_homing_missile(salvo_index: int) -> HomingScrapMissile:
	if boss_data == null or boss_data.missile_scene == null or get_parent() == null:
		return null
	var missile := boss_data.missile_scene.instantiate() as HomingScrapMissile
	if missile == null:
		return null
	get_parent().add_child(missile)

	var origin := get_bone_position("Missile_Pod") + movement.get_forward() * 0.75
	var spread_angle := (float(salvo_index % 4) - 1.5) * 0.30
	var base_dir := sensor.get_direction_to_target()
	if base_dir.length_squared() < 0.0001:
		base_dir = movement.get_forward()
	var launch_dir := base_dir.rotated(Vector3.UP, spread_angle).normalized()
	var hit_data := HitData.create(boss_data.missile_damage, HitData.HitStrength.MID, 7.0, launch_dir, self)
	var players := get_living_players()
	var target: Node3D = players[salvo_index % players.size()] if not players.is_empty() else sensor.target

	missile.launch(
		origin, launch_dir, target,
		boss_data.missile_speed, boss_data.missile_turn_rate, boss_data.missile_lifetime,
		hit_data, self
	)
	missile_launched.emit(missile)
	return missile


## Landing points of one mortar volley: some aimed at the players, the rest around the arena.
func plan_slag_volley() -> PackedVector3Array:
	var count: int = HarvesterBossData.for_phase(boss_data.slag_count, current_phase)
	var spots := PackedVector3Array()
	var tries := 0
	while spots.size() < count and tries < 60:
		tries += 1
		var i := spots.size()
		var spot := predict_player_position(i, 0.45 * float(i)) if i < 2 and tries < 8 else predict_player_position(
			i, 0.0) + Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(-6.0, 6.0))
		spot = clamp_to_arena(spot)
		var clear := true
		for other in spots:
			clear = clear and other.distance_to(spot) > boss_data.slag_radius * 1.7
		if clear:
			spots.append(spot)
	return spots


func launch_slag(spot: Vector3, index: int) -> MoltenSlagHazard:
	var from := get_bone_position("Chimney_L" if index % 2 == 0 else "Chimney_R") + Vector3(0.0, 1.0, 0.0)
	var hazard := MoltenSlagHazard.launch(
		get_parent(), from, spot, boss_data.slag_flight_time, boss_data.slag_radius,
		boss_data.slag_impact_damage, boss_data.slag_pool_lifetime, boss_data.slag_pool_tick_damage, self
	)
	slag_launched.emit(hazard, index)
	return hazard


func release_shock_ring(at: Vector3) -> void:
	ShockRingHazard.spawn_at(get_parent(), at, boss_data.shock_ring_damage, self)
	shock_ring_released.emit()


func show_callout(text: String, color: Color) -> void:
	if get_parent() != null:
		FloatingDamageNumber3D.spawn_text(get_parent(), global_position + Vector3(0.0, 4.1, 0.0), text, color, 1.25)


# --- Phases & damage --------------------------------------------------------

func _on_health_damaged(amount: float, _hit_data: HitData) -> void:
	_last_damage_taken = amount


func _on_health_threshold_crossed(ratio: float) -> void:
	# A killing blow can cross thresholds too; it must not restart the fight.
	if health.is_dead or health.current_health <= 0.0:
		return
	if is_equal_approx(ratio, boss_data.phase2_hp_ratio) and current_phase < 2:
		current_phase = 2
		ai.reset_string()
		phase2_started.emit()
		state_machine.transition_to(&"P2_Transition_OpenFurnace", {}, true)
	elif is_equal_approx(ratio, boss_data.frenzy_hp_ratio) and current_phase < 3:
		if current_phase < 2:
			phase2_started.emit()
		current_phase = 3
		ai.reset_string()
		frenzy_started.emit()
		show_callout("MELTDOWN!", COLOR_FURNACE)
		if not state_machine.get_current_state_name() in UNINTERRUPTIBLE_STATES:
			state_machine.transition_to(&"PartBreak_Recoil", {}, true)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	var part_broke := damage_parts(_last_damage_taken, hit_data)
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	if ai.handle_poise_damage(hit_data):
		return
	if part_broke and not state_machine.get_current_state_name() in UNINTERRUPTIBLE_STATES:
		state_machine.transition_to(&"PartBreak_Recoil", {}, true)


func _on_health_died(killing_hit: HitData) -> void:
	disable_combat_collisions()
	deactivate_all_attack_hitboxes()
	if state_machine.has_state(&"Death_PlantLiberation"):
		state_machine.transition_to(&"Death_PlantLiberation", {"hit_data": killing_hit}, true)
	died.emit(self)
