class_name OasisEngineBoss
extends EnemyBase
## Floor 4 Boss: B4 — The Oasis Engine (a pumpjack planted on a thousand-year-old welwitschia).
##
## Its two leaves are its arms; it hoards the water the desert should have.
## Phase 1: leaf sweeps and slams, and a drill that comes up under the player and then sticks. Noon goes on.
## Phase 2 (65%): a sandstorm hides the sun and the boss. It hunts under the sand; only its water glows
## through. Enough hits on the glow flush it out and clear the storm for a while.
## Phase 3 (30%): its tanks crack and it rains. No more Noon, but mud slows everyone and swallows its leaves.

signal phase_changed(phase: int)
signal flushed_out
signal poise_broken
@warning_ignore("unused_signal")
signal plant_liberated(boss: OasisEngineBoss)

const COLOR_WATER := Color("#A8ECF0")
const COLOR_GOLD := Color("#FFD24A")
const SOUNDS := "res://assets/audio/bosses/oasis/oasis_%s.wav"
const UNSTAGGERABLE_STATES: Array[StringName] = [
	&"Intro_Awaken", &"Storm_Call", &"Storm_Hunt", &"Flushed_Out", &"Rain_Break", &"Leaf_Stuck", &"Stagger", &"Death_Liberation",
]


func is_boss() -> bool:
	return true

@export var boss_data: OasisEngineData

@onready var ai: OasisEngineAIController = $OasisEngineAIController
@onready var vfx: OasisEngineVfx = $OasisEngineVfx
@onready var _shapes: Dictionary[StringName, CollisionShape3D] = {
	&"Body": $Hurtbox3D/Body, &"Glow": $Hurtbox3D/Glow, &"Leaf": $Hurtbox3D/Leaf,
}

var current_phase: int = 1
var poise_accumulated: float = 0.0
## Under the sand: only its glow can be hit.
var is_buried: bool = false
var glow_left: float = 0.0
var is_raining: bool = false
var noon: NoonCycle = null
## The middle of the arena, where it is planted.
var home: Vector3 = Vector3.INF

var _anchor: Vector3 = Vector3.INF
var _damage_override: float = 1.0
var _skeleton: Skeleton3D = null


func _on_enemy_ready() -> void:
	show_overhead_health_bar = false
	if boss_data == null:
		boss_data = OasisEngineData.new()
	health.threshold_ratios = [boss_data.phase2_hp_ratio, boss_data.phase3_hp_ratio]
	health.initialize(stats.max_health)
	health.threshold_crossed.connect(_on_health_threshold_crossed)
	noon = get_tree().get_first_node_in_group(NoonCycle.GROUP) as NoonCycle
	_skeleton = model_root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	ai.setup(self)
	vfx.setup(self)


func _process(delta: float) -> void:
	super._process(delta)
	ai.tick(delta)


func _physics_process(delta: float) -> void:
	if home == Vector3.INF:
		home = global_position
		_anchor = home
	# Rooted: only its own states move it.
	global_position = Vector3(_anchor.x, global_position.y, _anchor.z)
	if is_raining:
		for player in get_living_players():
			if player.has_method(&"apply_slow"):
				player.call(&"apply_slow", boss_data.mud_speed, self)
	super._physics_process(delta)


func move_to(at: Vector3) -> void:
	_anchor = at
	global_position = Vector3(at.x, global_position.y, at.z)


func is_home() -> bool:
	return Vector2(_anchor.x - home.x, _anchor.z - home.z).length() < 0.3


# --- Above and below the sand -------------------------------------------------

func set_buried(buried: bool) -> void:
	is_buried = buried
	model_root.visible = not buried
	collision_layer = 0 if buried else 4
	use_hurt_shape(&"Glow" if buried else &"Body")
	set_damage_override(boss_data.buried_damage_multiplier if buried else 1.0)
	if buried:
		glow_left = boss_data.glow_health


## With the leaf, the body stays open to hits too.
func use_hurt_shape(shape: StringName) -> void:
	for key: StringName in _shapes:
		_shapes[key].set_deferred(&"disabled", not (key == shape or (key == &"Body" and shape == &"Leaf")))


## Lays the leaf's hit area along the model's leaf, wherever its animation has it. `side`: +1 left, -1 right.
func follow_leaf(side: float) -> void:
	var root := get_leaf_position(side, 1)
	var tip := get_leaf_position(side, 6)
	if root.distance_to(tip) > 1.0:
		_shapes[&"Leaf"].global_transform = Transform3D(Basis.looking_at(tip - root, Vector3.UP), (root + tip) * 0.5)


func get_leaf_position(side: float, joint: int) -> Vector3:
	var bone := _skeleton.find_bone("Leaf%s%d" % ["L" if side > 0.0 else "R", joint])
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(bone).origin


func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	super._on_hurtbox_hit_received(hit_data)
	if not is_buried or health.is_dead or glow_left <= 0.0:
		return
	glow_left -= hit_data.damage
	vfx.splash(0.6)
	if glow_left <= 0.0 and state_machine.get_current_state_name() == &"Storm_Hunt":
		flushed_out.emit()
		show_callout("FLUSHED OUT", COLOR_WATER)
		state_machine.transition_to(&"Flushed_Out", {}, true)


# --- Hits ---------------------------------------------------------------------

func hit_player(player: Node3D, damage: float, strength: HitData.HitStrength, knockback: float, from: Vector3) -> bool:
	var target := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
	if target == null:
		return false
	var away := player.global_position - from
	away.y = 0.0
	var hit := HitData.create(damage, strength, knockback, away.normalized(), self)
	hit.hit_position = player.global_position + Vector3.UP
	return target.receive_hit(hit)


## Hits every player within `radius` of a point on the floor.
func hit_disc(at: Vector3, radius: float, damage: float, strength: HitData.HitStrength, knockback: float) -> void:
	for player in get_living_players():
		if Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() <= radius:
			hit_player(player, damage, strength, knockback, at)


func set_damage_override(multiplier: float) -> void:
	_damage_override = multiplier
	health.damage_multiplier = _damage_override


# --- Players --------------------------------------------------------------------

func get_living_players() -> Array[Node3D]:
	var players: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group(&"player"):
		if node is Node3D and not (node is PlayerTank and (node as PlayerTank).health.is_dead):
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


# --- Flow -----------------------------------------------------------------------

func finish_attack() -> void:
	start_state_delay(OasisEngineData.for_phase(boss_data.attack_gap, current_phase))
	state_machine.transition_to(&"Idle")


func show_callout(text: String, color: Color) -> void:
	if get_parent() != null:
		FloatingDamageNumber3D.spawn_text(get_parent(), global_position + Vector3(0.0, 5.4, 0.0), text, color, 1.3)


## For a moment inside a state; does nothing while the file is not there yet.
func play_sound(sound: String, volume_db: float = 2.0) -> void:
	if audio_controller != null:
		audio_controller.play_cue(SOUNDS % sound, volume_db)


func start_rain() -> void:
	is_raining = true
	vfx.weather.start_rain()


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
	if noon != null:
		noon.held = true
	phase_changed.emit(phase)
	state_machine.transition_to(&"Rain_Break" if phase == 3 else &"Storm_Call", {}, true)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	ai.add_poise(hit_data.poise_damage)


func _on_health_died(killing_hit: HitData) -> void:
	if is_buried:
		set_buried(false)
	is_raining = false
	for node in get_tree().get_nodes_in_group(&"player"):
		if node.has_method(&"remove_slow"):
			node.call(&"remove_slow", self)
	disable_combat_collisions()
	# The wreck stays standing in the middle.
	collision_layer = 4
	state_machine.transition_to(&"Death_Liberation", {"hit_data": killing_hit}, true)
	died.emit(self)


func break_poise() -> void:
	poise_broken.emit()
	show_callout("OFF BALANCE", COLOR_GOLD)
	state_machine.transition_to(&"Stagger", {}, true)
