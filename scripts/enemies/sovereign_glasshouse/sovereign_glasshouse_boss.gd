class_name SovereignGlasshouseBoss
extends EnemyBase
## Floor 3 Boss: B3 — The Sovereign Glasshouse (cathedral throne around the Heart-Tree Seed).
##
## Rooted in the middle of the rotunda; the fight is about reading its light.
## Phase 1: sweeping beam, slam, and three wing-case shields that circle it. The shields stop blows, but
## they also cast the only shade from its sunburst. Breaking one topples the boss.
## Phase 2 (60%): the dome cracks, sap rains and flytrap tendrils come up through the hatches. Each tendril
## is a root of the boss, so tearing one out (or letting its own beam cut it) hurts it. While any stands,
## the ward they feed takes every other blow.
## Phase 3 (25%): the dome shatters, beams turn around the room and its vines lash out at anyone close.

signal phase_changed(phase: int)
signal shield_damaged(index: int, ratio: float)
signal shield_broken(index: int)
signal root_torn(at: Vector3)
signal slammed
signal poise_broken
@warning_ignore("unused_signal")
signal plant_liberated(boss: SovereignGlasshouseBoss)

const TENDRIL_SCENE := "res://scenes/enemies/sovereign_glasshouse/sovereign_tendril.tscn"
const TENDRIL_PACKED := preload("res://scenes/enemies/sovereign_glasshouse/sovereign_tendril.tscn")


func is_boss() -> bool:
	return true
const SHIELD_COUNT := 3
const LIGHT_HEIGHT := 0.95
## Light leaves the throne from here, outside its own body.
const LIGHT_START := 1.9
const LIGHT_REACH := 18.0
const COLOR_MINT := Color("#4DFFBE")
const COLOR_GOLD := Color("#FFD24A")
const COLOR_AMBER := Color("#FF9E2C")
const UNSTAGGERABLE_STATES: Array[StringName] = [
	&"Intro_Awaken", &"Dome_Crack", &"Dome_Shatter", &"Stagger", &"Death_Liberation",
]

@export var boss_data: SovereignGlasshouseData

@onready var ai: SovereignGlasshouseAIController = $SovereignGlasshouseAIController
@onready var vfx: SovereignVfxController = $SovereignVfxController

var current_phase: int = 1
var poise_accumulated: float = 0.0
var shields_raised: bool = false
var tendrils: Array[SovereignTendril] = []
## Hatches the tendrils can use (world space); the arena fills this in.
var hatches: PackedVector3Array = PackedVector3Array()

var guard: BossGuard = null
var ward: SovereignWard = null
var vines: SovereignVines = null

var _shield_health: Array[float] = []
var _damage_override: float = 0.0
var _skeleton: Skeleton3D = null
var _home: Vector3 = Vector3.INF


func _on_enemy_ready() -> void:
	# Uses the HUD boss bar instead of an overhead one.
	show_overhead_health_bar = false
	if boss_data == null:
		boss_data = SovereignGlasshouseData.new()
	health.threshold_ratios = [boss_data.phase2_hp_ratio, boss_data.phase3_hp_ratio]
	health.initialize(stats.max_health)
	health.threshold_crossed.connect(_on_health_threshold_crossed)
	for i in SHIELD_COUNT:
		_shield_health.append(boss_data.shield_health)
	var skeletons := model_root.find_children("*", "Skeleton3D", true, false)
	_skeleton = skeletons[0] as Skeleton3D if not skeletons.is_empty() else null
	guard = BossGuard.attach(self, boss_data.slam_radius + 0.4, Vector3(3.3, 3.6, 3.3))
	ward = SovereignWard.new()
	ward.name = "SovereignWard"
	add_child(ward)
	ward.setup(self)
	vines = SovereignVines.new()
	vines.name = "SovereignVines"
	add_child(vines)
	vines.setup(self)
	ai.setup(self)
	vfx.setup(self)


func _process(delta: float) -> void:
	super._process(delta)
	ai.tick(delta)


func _physics_process(delta: float) -> void:
	# It never leaves its socket.
	if _home == Vector3.INF:
		_home = global_position
		if hatches.is_empty():
			# No arena around it (test room): use a ring of spots.
			for i in 6:
				hatches.append(_home + Vector3(8.0, 0.0, 0.0).rotated(Vector3.UP, TAU * float(i) / 6.0))
	global_position = Vector3(_home.x, global_position.y, _home.z)
	super._physics_process(delta)


func get_bone_position(bone_name: String) -> Vector3:
	var bone := _skeleton.find_bone(bone_name) if _skeleton != null else -1
	if bone < 0:
		return global_position
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(bone).origin


# --- Shields ----------------------------------------------------------------

func is_shield_intact(index: int) -> bool:
	return _shield_health[index] > 0.0


func get_intact_shield_count() -> int:
	var count := 0
	for i in SHIELD_COUNT:
		count += int(is_shield_intact(i))
	return count


## Flat direction from the throne to a shield, read from the animated bone so shade and model always agree.
func get_shield_direction(index: int) -> Vector3:
	var out := get_bone_position("Shield%d" % index) - global_position
	out.y = 0.0
	return out.normalized()


## Shield standing between the throne and `at`, or -1.
func get_shield_towards(at: Vector3) -> int:
	var offset := at - global_position
	offset.y = 0.0
	for i in SHIELD_COUNT:
		if is_shield_intact(i) and offset.normalized().dot(get_shield_direction(i)) >= cos(deg_to_rad(boss_data.shade_half_angle_degrees)):
			return i
	return -1


## Out of the sunburst: behind a raised shield or behind solid cover.
func is_in_shade(at: Vector3) -> bool:
	if get_shield_towards(at) >= 0:
		return true
	var offset := at - global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance <= LIGHT_START + 0.5:
		return false
	var from := get_light_origin(offset / distance)
	return GlassLight.get_free_length(self, from, offset / distance, distance - LIGHT_START) < distance - LIGHT_START - 0.4


func damage_shield(index: int, hit_data: HitData) -> void:
	_shield_health[index] = maxf(_shield_health[index] - hit_data.damage * (1.6 if hit_data.is_heavy() else 1.0), 0.0)
	if is_shield_intact(index):
		shield_damaged.emit(index, _shield_health[index] / boss_data.shield_health)
		return
	_refresh_damage_multiplier()
	show_callout("SHIELD BROKEN", COLOR_GOLD)
	shield_broken.emit(index)
	guard.on_staggered(boss_data.shield_break_stagger)
	state_machine.transition_to(&"Stagger", {"duration": boss_data.shield_break_stagger}, true)


## Fed by its roots: nothing but tearing them out hurts it.
func is_warded() -> bool:
	return not health.is_dead and get_living_tendril_count() > 0


func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	if is_warded():
		hurtbox.hit_deflected.emit(hit_data)
		ward.absorb(hit_data)
		return
	if shields_raised and not health.is_dead and is_instance_valid(hit_data.source) and hit_data.source is Node3D:
		var index := get_shield_towards((hit_data.source as Node3D).global_position)
		if index >= 0:
			hurtbox.hit_deflected.emit(hit_data)
			damage_shield(index, hit_data)
			return
	super._on_hurtbox_hit_received(hit_data)


## Lets a state replace the damage multiplier; 0 returns to the broken-shield bonus.
func set_damage_override(multiplier: float) -> void:
	_damage_override = multiplier
	_refresh_damage_multiplier()


func _refresh_damage_multiplier() -> void:
	var bonus := 1.0 + float(SHIELD_COUNT - get_intact_shield_count()) * boss_data.shield_break_damage_bonus
	health.damage_multiplier = bonus * maxf(_damage_override, 1.0)


# --- Light ------------------------------------------------------------------

func get_light_origin(direction: Vector3) -> Vector3:
	return Vector3(global_position.x, global_position.y + LIGHT_HEIGHT, global_position.z) + direction * LIGHT_START


## Beams leaving the throne in every direction given, stopped by walls and cover.
func trace_light(directions: Array[Vector3]) -> Array[GlassLight.Stretch]:
	var stretches: Array[GlassLight.Stretch] = []
	for direction in directions:
		stretches.append_array(GlassLight.trace(self, get_light_origin(direction), direction, LIGHT_REACH))
	return stretches


func burn(stretches: Array[GlassLight.Stretch], half_width: float, burned: Dictionary, damage: float, again_after: float) -> void:
	GlassLight.burn(self, stretches, half_width, burned, damage, boss_data.beam_tendril_damage, 0.0, again_after)


## Evenly spaced directions around the throne, the first one along `forward`.
func get_spokes(forward: Vector3, count: int) -> Array[Vector3]:
	var directions: Array[Vector3] = []
	for i in count:
		directions.append(forward.rotated(Vector3.UP, TAU * float(i) / float(count)))
	return directions


func hit_player(player: Node3D, damage: float, strength: HitData.HitStrength, knockback: float, from: Vector3) -> bool:
	var target := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
	if target == null:
		return false
	var away := player.global_position - from
	away.y = 0.0
	var hit := HitData.create(damage, strength, knockback, away.normalized(), self)
	hit.hit_position = player.global_position + Vector3.UP
	return target.receive_hit(hit)


# --- Players ----------------------------------------------------------------

func get_living_players() -> Array[Node3D]:
	var players: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group(&"player"):
		if node is Node3D and not (node is PlayerBase and (node as PlayerBase).health.is_dead):
			players.append(node as Node3D)
	return players


## Floor position of a living player, `lead` seconds ahead. Cycles through co-op players.
func predict_player_position(index: int, lead: float) -> Vector3:
	var players := get_living_players()
	if players.is_empty():
		return global_position + Vector3(0.0, 0.0, 6.0)
	var target := players[index % players.size()]
	var at := target.global_position
	if target is CharacterBody3D:
		at += (target as CharacterBody3D).velocity.limit_length(6.0) * lead
	return Vector3(at.x, global_position.y, at.z)


func turn_towards(direction: Vector3, delta: float, sharpness: float) -> void:
	if direction.length_squared() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-sharpness * delta))


# --- Tendrils ---------------------------------------------------------------

func get_living_tendril_count() -> int:
	tendrils = tendrils.filter(func(t: Variant) -> bool: return is_instance_valid(t) and not (t as SovereignTendril).is_leaving())
	return tendrils.size()


## Sends tendrils up through the free hatches nearest to the players. Returns how many.
func call_tendrils() -> int:
	var room: int = SovereignGlasshouseData.for_phase(boss_data.max_tendrils, current_phase) - get_living_tendril_count()
	var wanted: int = mini(SovereignGlasshouseData.for_phase(boss_data.tendrils_per_call, current_phase), room)
	var free: Array[Vector3] = []
	for hatch in hatches:
		if not tendrils.any(func(t: SovereignTendril) -> bool: return t.global_position.distance_to(hatch) < 1.0):
			free.append(hatch)
	var near := predict_player_position(0, 0.0)
	free.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(near) < b.distance_squared_to(near))
	var called := 0
	for i in mini(wanted, free.size()):
		var tendril := TENDRIL_PACKED.instantiate() as SovereignTendril
		tendril.boss = self
		tendril.boss_data = boss_data
		tendril.position = (get_parent() as Node3D).to_local(free[i])
		get_parent().add_child(tendril)
		tendril.died.connect(_on_tendril_died)
		tendrils.append(tendril)
		called += 1
	return called


func _on_tendril_died(tendril: EnemyBase) -> void:
	if health.is_dead:
		return
	root_torn.emit(tendril.global_position)
	if hurtbox.invulnerable:
		return
	show_callout("ROOT TORN", COLOR_MINT)
	var by := get_tree().get_first_node_in_group(&"player")
	health.apply_damage(HitData.create(boss_data.root_tear_damage, HitData.HitStrength.MID, 0.0, Vector3.ZERO, by))
	if get_living_tendril_count() == 0:
		# Time to use the opening before new roots come up.
		ai.hold_attack(&"Vine_Call", boss_data.ward_break_window)
	if not health.is_dead:
		ai.add_poise(boss_data.root_tear_poise)


func dismiss_tendrils() -> void:
	for tendril in tendrils:
		if is_instance_valid(tendril):
			tendril.withdraw()


# --- Flow -------------------------------------------------------------------

func finish_attack() -> void:
	state_machine.transition_to(ai.get_state_after_attack())


func show_callout(text: String, color: Color) -> void:
	if get_parent() != null:
		FloatingDamageNumber3D.spawn_text(get_parent(), global_position + Vector3(0.0, 4.6, 0.0), text, color, 1.3)


func _on_health_threshold_crossed(ratio: float) -> void:
	# A killing blow can cross thresholds too; it must not restart the fight.
	if health.is_dead or health.current_health <= 0.0:
		return
	var phase := 3 if is_equal_approx(ratio, boss_data.phase3_hp_ratio) else 2
	if phase <= current_phase:
		return
	current_phase = phase
	poise_accumulated = 0.0
	ai.start_phase()
	phase_changed.emit(phase)
	state_machine.transition_to(&"Dome_Shatter" if phase == 3 else &"Dome_Crack", {}, true)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	ai.add_poise(hit_data.poise_damage)


func _on_health_died(killing_hit: HitData) -> void:
	disable_combat_collisions()
	# Its shell stays standing in the socket.
	collision_layer = 4
	dismiss_tendrils()
	state_machine.transition_to(&"Death_Liberation", {"hit_data": killing_hit}, true)
	died.emit(self)


func break_poise() -> void:
	poise_broken.emit()
	guard.on_staggered(boss_data.stagger_duration)
	show_callout("OFF BALANCE", COLOR_GOLD)
	state_machine.transition_to(&"Stagger", {"duration": boss_data.stagger_duration}, true)


func release_slam() -> void:
	for player in get_living_players():
		var offset := player.global_position - global_position
		offset.y = 0.0
		if offset.length() <= boss_data.slam_radius:
			hit_player(player, boss_data.slam_damage, HitData.HitStrength.HEAVY, 11.0, global_position)
	slammed.emit()
	release_shock_ring()


func release_shock_ring() -> void:
	ShockRingHazard.spawn_at(get_parent(), global_position, boss_data.shock_ring_damage, self)
