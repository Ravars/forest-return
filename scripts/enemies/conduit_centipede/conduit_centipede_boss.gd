class_name ConduitCentipedeBoss
extends EnemyBase
## Floor 2 Boss: B2 — The Conduit-Centipede (Multi-Segment Hydroponics Spine).
##
## Three phases (100%, 50%, 25% HP). Five armour plates sit on the body and break where they are
## struck: the four nozzle plates each feed one acid cloud, the rear plate powers the second tail
## whip, and every broken plate raises the damage the boss takes.
## Openings: venting after each attack string, baiting a charge into a wall, a heavy hit on the
## rush or the coil shield, and breaking poise.

signal phase2_started
signal frenzy_started
signal segment_broken(broken_count: int)
signal plate_damaged(segment: String, ratio: float)
signal shock_ring_released
@warning_ignore("unused_signal")
signal poise_broken
@warning_ignore("unused_signal")
signal plant_liberated(boss: ConduitCentipedeBoss)

const COLOR_SAP_MINT := Color(0.301961, 1.0, 0.745098, 1.0) # #4DFFBE
const COLOR_ACID_LIME := Color(0.682353, 0.909804, 0.117647, 1.0) # #AEE81E
const COLOR_MANDIBLE_AMBER := Color(1.0, 0.619608, 0.172549, 1.0) # #FF9E2C

const REAR_PLATE := "Seg_06_Rear"
const NOZZLE_PLATES: Array[String] = ["Seg_01_Neck", "Seg_02_Front", "Seg_04_MidA", "Seg_05_MidB"]
const PLATES: Array[String] = ["Seg_01_Neck", "Seg_02_Front", "Seg_04_MidA", "Seg_05_MidB", REAR_PLATE]
## Bones carrying one hurtbox sphere each, so the whole visible body can be struck.
const HURTBOX_SEGMENTS: Array[String] = ["Seg_00_Head", "Seg_02_Front", "Seg_03_PlantCore", "Seg_04_MidA", "Seg_05_MidB", "Seg_07_Tail"]
const HURTBOX_RADIUS := 0.85
const ACID_RING_RADIUS := 3.4
## The head reaches this far ahead of the body capsule; charges crash when it meets a wall.
const HEAD_REACH := 2.7
const ARENA_HALF_EXTENT := 9.0

const UNSTAGGERABLE_STATES: Array[StringName] = [
	&"PipeDive_Submerge", &"Pipe_Hunt", &"Intro_Emerge", &"Stagger_Overheat", &"Death_Liberation",
]


func is_boss() -> bool:
	return true
## Losing a plate does not interrupt these.
const UNINTERRUPTIBLE_STATES: Array[StringName] = [
	&"PipeDive_Submerge", &"Pipe_Hunt", &"Intro_Emerge", &"Stagger_Overheat", &"Death_Liberation",
	&"PipeErupt_Ambush", &"Wall_Crash", &"SegmentBreak_Recoil",
]

@export var boss_data: ConduitCentipedeData
## Centre of the ring the Slither Rush runs around (world space).
@export var arena_center: Vector3 = Vector3(0.0, 0.0, 0.8)

@onready var ai: ConduitCentipedeAIController = $ConduitCentipedeAIController
@onready var mandible_hitbox: Hitbox3D = $MandibleHitbox3D
@onready var tail_sweep_hitbox: Hitbox3D = $TailSweepHitbox3D
@onready var erupt_hitbox: Hitbox3D = $PipeEruptHitbox3D
@onready var rush_hitbox: Hitbox3D = $RushHitbox3D
@onready var vfx: CentipedeVfxController = $CentipedeVfxController

var current_phase: int = 1
var segments_broken: int = 0
var poise_accumulated: float = 0.0
var guard: BossGuard = null
var ambush_target_pos: Vector3 = Vector3.ZERO
var last_broken_plate: String = ""
## Windup of the attack being performed; effects read it to stay in sync.
var attack_windup: float = 0.0
## Floor path of the current Slither Rush.
var rush_path: PackedVector3Array = PackedVector3Array()
## Where the current Acid Vent Barrage will land.
var acid_spots: PackedVector3Array = PackedVector3Array()

var _plate_health: Dictionary[String, float] = {}
var _damage_override: float = 0.0
var _last_damage_taken: float = 0.0
var _ambush_marker: Node3D = null
var _skeleton: Skeleton3D = null
var _hurtbox_shapes: Dictionary[int, CollisionShape3D] = {}


func _on_enemy_ready() -> void:
	# Uses top-center HudScreen Boss GlassGauge instead of overhead bar.
	show_overhead_health_bar = false
	if boss_data == null:
		boss_data = ConduitCentipedeData.new()

	health.threshold_ratios = [boss_data.phase2_hp_ratio, boss_data.frenzy_hp_ratio]
	health.initialize(stats.max_health)
	health.threshold_crossed.connect(_on_health_threshold_crossed)
	health.damaged.connect(_on_health_damaged)
	for plate in PLATES:
		_plate_health[plate] = boss_data.plate_health

	for hitbox: Hitbox3D in [mandible_hitbox, tail_sweep_hitbox, erupt_hitbox, rush_hitbox]:
		hitbox.owner_entity = self
	deactivate_all_attack_hitboxes()
	_build_body_hurtbox()

	guard = BossGuard.attach(self, 5.0, Vector3(3.0, 2.6, 3.0))
	ai.setup(self)
	vfx.setup(self)


func _exit_tree() -> void:
	clear_ambush_marker()


func _process(delta: float) -> void:
	super._process(delta)
	ai.tick_cooldowns(delta)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_update_body_hurtbox()


# --- Body & hurtbox ---------------------------------------------------------

func _build_body_hurtbox() -> void:
	var skeletons := model_root.find_children("*", "Skeleton3D", true, false) if model_root != null else []
	if skeletons.is_empty():
		return
	_skeleton = skeletons[0] as Skeleton3D
	var sphere := SphereShape3D.new()
	sphere.radius = HURTBOX_RADIUS
	for segment in HURTBOX_SEGMENTS:
		var bone := _skeleton.find_bone(segment)
		if bone < 0:
			continue
		var shape := CollisionShape3D.new()
		shape.name = segment
		shape.shape = sphere
		hurtbox.add_child(shape)
		_hurtbox_shapes[bone] = shape
	_update_body_hurtbox()


func _update_body_hurtbox() -> void:
	if _skeleton == null or health.is_dead:
		return
	for bone: int in _hurtbox_shapes:
		var at := _skeleton.global_transform * _skeleton.get_bone_global_pose(bone).origin
		# Reared-up segments stay within reach of ground attacks.
		at.y = global_position.y + clampf(at.y - global_position.y, 0.3, 0.9)
		_hurtbox_shapes[bone].global_position = at


func get_segment_position(segment: String) -> Vector3:
	var bone := _skeleton.find_bone(segment) if _skeleton != null else -1
	if bone < 0:
		return global_position
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(bone).origin


## Hides the body and makes it untouchable while it travels through the floor pipes.
func set_submerged(submerged: bool) -> void:
	if health.is_dead:
		submerged = false
	hurtbox.invulnerable = submerged or health.is_dead
	if model_root != null:
		model_root.visible = not submerged


# --- Armour plates ----------------------------------------------------------

func is_plate_intact(plate: String) -> bool:
	return _plate_health.get(plate, 0.0) > 0.0


func get_intact_plate_count() -> int:
	var count := 0
	for plate in PLATES:
		count += int(is_plate_intact(plate))
	return count


func get_intact_nozzle_count() -> int:
	var count := 0
	for plate in NOZZLE_PLATES:
		count += int(is_plate_intact(plate))
	return count


## Intact plates ordered by distance to where the attacker struck.
func _get_plates_near_hit(hit_data: HitData) -> Array[String]:
	var strike := global_position
	if hit_data != null and is_instance_valid(hit_data.source) and hit_data.source is Node3D:
		var from := (hit_data.source as Node3D).global_position
		strike = from + (global_position - from).limit_length(1.4)
	var plates: Array[String] = []
	for plate in PLATES:
		if is_plate_intact(plate):
			plates.append(plate)
	plates.sort_custom(func(a: String, b: String) -> bool:
		return _flat_distance_to_segment(a, strike) < _flat_distance_to_segment(b, strike)
	)
	return plates


func _flat_distance_to_segment(segment: String, point: Vector3) -> float:
	var at := get_segment_position(segment)
	return Vector2(at.x - point.x, at.z - point.z).length()


## Wears down the plate nearest to the strike; heavy hits also crack its neighbour.
## Returns true if a plate broke.
func damage_plates(amount: float, hit_data: HitData) -> bool:
	var plates := _get_plates_near_hit(hit_data)
	var broke := false
	var reach := 2 if hit_data != null and hit_data.is_heavy() else 1
	for i in range(mini(reach, plates.size())):
		var plate := plates[i]
		_plate_health[plate] = maxf(_plate_health[plate] - amount * (1.0 if i == 0 else 0.5), 0.0)
		if _plate_health[plate] <= 0.0:
			_break_plate(plate)
			broke = true
		else:
			plate_damaged.emit(plate, _plate_health[plate] / boss_data.plate_health)
	return broke


func break_nearest_plate(hit_data: HitData) -> void:
	var plates := _get_plates_near_hit(hit_data)
	if not plates.is_empty():
		_break_plate(plates[0])


func _break_plate(plate: String) -> void:
	_plate_health[plate] = 0.0
	last_broken_plate = plate
	segments_broken += 1
	_refresh_damage_multiplier()
	show_callout("PLATE BROKEN", COLOR_MANDIBLE_AMBER)
	segment_broken.emit(segments_broken)


func get_base_damage_multiplier() -> float:
	return 1.0 + float(segments_broken) * boss_data.plate_break_damage_bonus


## Lets a state replace the damage multiplier (shield, stagger); 0 returns to the plate bonus.
func set_damage_override(multiplier: float) -> void:
	_damage_override = multiplier
	_refresh_damage_multiplier()


func _refresh_damage_multiplier() -> void:
	health.damage_multiplier = _damage_override if _damage_override > 0.0 else get_base_damage_multiplier()


# --- Attack helpers ---------------------------------------------------------

func deactivate_all_attack_hitboxes() -> void:
	for hitbox: Hitbox3D in [mandible_hitbox, tail_sweep_hitbox, erupt_hitbox, rush_hitbox]:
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


## True when the head would run into a wall, vat or pillar along `direction`.
func is_wall_ahead(direction: Vector3) -> bool:
	var from := global_position + Vector3(0.0, 0.9, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + direction.normalized() * HEAD_REACH, 1)
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func clamp_to_arena(point: Vector3) -> Vector3:
	return Vector3(
		clampf(point.x, arena_center.x - ARENA_HALF_EXTENT, arena_center.x + ARENA_HALF_EXTENT),
		0.0,
		clampf(point.z, arena_center.z - ARENA_HALF_EXTENT, arena_center.z + ARENA_HALF_EXTENT)
	)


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


## One puddle per intact nozzle plate around the body, plus a few aimed at the players.
func plan_acid_vent() -> void:
	acid_spots = PackedVector3Array()
	for i in range(NOZZLE_PLATES.size()):
		if is_plate_intact(NOZZLE_PLATES[i]):
			var angle := TAU * float(i) / float(NOZZLE_PLATES.size()) + 0.35
			acid_spots.append(global_position + Vector3(cos(angle), 0.0, sin(angle)) * ACID_RING_RADIUS)
	for i in range(int(ConduitCentipedeData.for_phase(boss_data.acid_vent_aimed_clouds, current_phase))):
		acid_spots.append(predict_player_position(i, 0.35 * float(i)))


func spawn_acid_vent_clouds() -> int:
	for spot in acid_spots:
		spawn_acid_puddle(spot, boss_data.acid_vent_radius, 4.2, boss_data.acid_vent_tick_damage)
	return acid_spots.size()


func spawn_acid_puddle(at: Vector3, radius: float, lifetime: float, tick_damage: float) -> void:
	CorrosiveMistHazard.spawn_at(get_parent(), at, radius, lifetime, tick_damage, self, false, self)


## Fan of reflectable acid globs towards `direction`.
func fire_acid_globs(direction: Vector3, count: int, offset_degrees: float) -> void:
	var origin := get_segment_position("Seg_00_Head")
	origin = Vector3(origin.x, global_position.y + 0.85, origin.z) + direction * 0.7
	for i in range(count):
		var angle := deg_to_rad((float(i) - float(count - 1) * 0.5) * boss_data.acid_spit_spread_degrees + offset_degrees)
		ToxicDropletProjectile.spawn_droplet(
			get_parent(), origin, direction.rotated(Vector3.UP, angle),
			boss_data.acid_spit_speed, boss_data.acid_spit_damage, 2.4, self
		)


func spawn_ambush_marker(world_pos: Vector3, time_until_hit: float) -> void:
	clear_ambush_marker()
	ambush_target_pos = Vector3(world_pos.x, 0.0, world_pos.z)
	_ambush_marker = vfx.spawn_ambush_marker(get_parent(), ambush_target_pos, time_until_hit)


func clear_ambush_marker() -> void:
	if is_instance_valid(_ambush_marker):
		vfx.release_ambush_marker(_ambush_marker)
	_ambush_marker = null


func release_shock_ring() -> void:
	ShockRingHazard.spawn_at(get_parent(), global_position, boss_data.shock_ring_damage, self)
	shock_ring_released.emit()


func show_callout(text: String, color: Color) -> void:
	if get_parent() != null:
		FloatingDamageNumber3D.spawn_text(get_parent(), global_position + Vector3(0.0, 3.2, 0.0), text, color, 1.25)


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
		state_machine.transition_to(&"PipeDive_Submerge", {}, true)
	elif is_equal_approx(ratio, boss_data.frenzy_hp_ratio) and current_phase < 3:
		current_phase = 3
		ai.reset_string()
		frenzy_started.emit()
		show_callout("OVERPRESSURE!", COLOR_MANDIBLE_AMBER)
		if not state_machine.get_current_state_name() in UNINTERRUPTIBLE_STATES:
			state_machine.transition_to(&"SegmentBreak_Recoil", {"duration": 0.9}, true)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	var plate_broke := damage_plates(_last_damage_taken, hit_data)
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	if ai.handle_hit_and_poise(hit_data):
		return
	if plate_broke and not state_machine.get_current_state_name() in UNINTERRUPTIBLE_STATES:
		state_machine.transition_to(&"SegmentBreak_Recoil", {}, true)


func _on_health_died(killing_hit: HitData) -> void:
	disable_combat_collisions()
	deactivate_all_attack_hitboxes()
	clear_ambush_marker()
	if state_machine.has_state(&"Death_Liberation"):
		state_machine.transition_to(&"Death_Liberation", {"hit_data": killing_hit}, true)
	died.emit(self)
