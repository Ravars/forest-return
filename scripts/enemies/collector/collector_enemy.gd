class_name CollectorEnemy
extends EnemyBase
## The Collector: the machine the Steward sends after the player. A sub-boss met up to four times.
## Every meeting costs it a piece, and the piece takes a move with it: without the arm there is no hook, without the hat
## no bombs. It learns something new each time. At half health it rages; when hurt it drinks from the sprout it carries,
## and breaking the cage open then is the best opening of the fight. Until the last meeting losing only drives it off.
## CollectorHunt keeps what it remembers; RoomRunManager brings it; CollectorBrain picks its attacks.

signal driven_off(enemy: CollectorEnemy)
## A line for the boss bar. Empty: back to the usual one.
signal note_changed(text: String)

const COLOR_DANGER := Color("#FF2A5F")
const COLOR_SPARK := Color("#FFD08A")
const COLOR_SAP := Color("#7CFF9A")
const SAW_SWING := "res://assets/audio/enemies_f2/pruner/pruner_dash_xslash.wav"
const SLAM := "res://assets/audio/enemies_f4/saguaro_bruiser/bruiser_slam_impact.wav"
## While it is stuck or staggered, every hit counts this much.
const OPEN_BONUS := 1.5
const POISE := 120.0
## Every stagger makes the next one harder to get.
const POISE_GROWTH := 0.3
const POISE_HOLD := 2.5
const POISE_FADE := 8.0
const STAGGER_TIME := 2.6
const RAGE_AT := 0.5
## These cannot be cut short by a stagger.
const UNSHAKEN: Array[StringName] = [&"Intro", &"Rage", &"Stagger", &"Lunge_Stuck", &"Leap", &"Flee", &"Death"]

@onready var rig: CollectorRig = $CollectorRig
@onready var brain: CollectorBrain = $CollectorBrain
@onready var lunge_hitbox: Hitbox3D = $LungeHitbox3D

var stage: int = 0
var enraged: bool = false
var guard: BossGuard = null
var lunge_direction: Vector3 = Vector3.FORWARD
var lunges_left: int = 0
var _poise_taken: float = 0.0
var _poise_hold: float = 0.0
var _staggers: int = 0


func _on_enemy_ready() -> void:
	stage = mini(CollectorHunt.stage(), CollectorHunt.LAST)
	health.initialize(CollectorHunt.max_health())
	health.current_health = health.max_health * CollectorHunt.health_left()
	lunge_hitbox.owner_entity = self
	rig.setup(self)
	brain.setup(self)
	guard = BossGuard.attach(self, 4.0, Vector3(2.0, 2.6, 2.0))


func _exit_tree() -> void:
	# The player fell or left: it keeps the dents.
	if health != null and not health.is_dead:
		CollectorHunt.remember(health.get_health_ratio())


func _process(delta: float) -> void:
	super._process(delta)
	_poise_hold = maxf(_poise_hold - delta, 0.0)
	if _poise_hold <= 0.0:
		_poise_taken = maxf(_poise_taken - POISE_FADE * delta, 0.0)


## Attacks get quicker with every meeting, and again when it rages.
func haste() -> float:
	return (0.88 + 0.05 * stage) * (1.12 if enraged else 1.0)


func begin_attack(attack: StringName) -> void:
	brain.last_attack = attack
	movement.halt_immediately()


func end_attack(pause_scale: float = 1.0) -> void:
	start_attack_cooldown(brain.pause() * pause_scale)
	state_machine.transition_to(&"Stalk")


## Direction to the target, or where it looks when there is none.
func aim() -> Vector3:
	return sensor.get_direction_to_target() if sensor.has_valid_target() else movement.get_forward()


func set_open(is_open: bool) -> void:
	if is_open:
		health.set_damage_modifier(self, &"stuck", OPEN_BONUS)
	else:
		health.clear_damage_modifier(self)


## Both strikes return how many players they hit.
func strike_circle(at: Vector3, radius: float, damage: float, strength: HitData.HitStrength, push: float) -> int:
	return _strike(at, damage, strength, push, func(away: Vector2) -> bool: return away.length() <= radius)


func strike_lane(from: Vector3, direction: Vector3, length: float, width: float, damage: float, push: float) -> int:
	var along := Vector2(direction.x, direction.z).normalized()
	return _strike(from, damage, HitData.HitStrength.HEAVY, push, func(away: Vector2) -> bool:
		return away.dot(along) > -0.4 and away.dot(along) < length and absf(away.cross(along)) < width * 0.5 + 0.3)


func _strike(at: Vector3, damage: float, strength: HitData.HitStrength, push: float, is_inside: Callable) -> int:
	var hits := 0
	for player in CoopPlayerSpawner.get_all_players(self):
		var away := player.global_position - at
		if player.health.is_dead or absf(away.y) > 2.0 or not is_inside.call(Vector2(away.x, away.z)):
			continue
		away = player.global_position - global_position
		away.y = 0.0
		hits += int(player.hurtbox.receive_hit(HitData.create(damage, strength, push, away.normalized(), self)))
	return hits


func shake(amount: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera is IsometricFollowCamera:
		(camera as IsometricFollowCamera).add_trauma(amount)


func callout(text: String, color: Color = COLOR_SPARK) -> void:
	FloatingDamageNumber3D.spawn_text(get_parent(), global_position + Vector3.UP * 4.5, text, color, 1.15)


func cue(path: String, volume_db: float = 0.5) -> void:
	if audio_controller != null:
		audio_controller.play_cue(path, volume_db)


## Where the hook's chain starts.
func get_chain_anchor() -> Vector3:
	return rig.bone_position(&"Hook")


func stagger(seconds: float, text: String) -> void:
	_poise_taken = 0.0
	guard.on_staggered(seconds)
	state_machine.transition_to(&"Stagger", {"time": seconds, "text": text})


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	super._handle_non_lethal_hit(hit_data)
	if health.is_dead or state_machine.get_current_state_name() in UNSHAKEN or guard.blocks_poise():
		return
	_poise_hold = POISE_HOLD
	_poise_taken += hit_data.poise_damage
	if _poise_taken >= POISE * (1.0 + POISE_GROWTH * _staggers):
		_staggers += 1
		stagger(STAGGER_TIME, "STAGGERED")


func _on_health_died(killing_hit: HitData) -> void:
	lunge_hitbox.deactivate()
	note_changed.emit("")
	CollectorHunt.beat()
	if stage >= CollectorHunt.LAST:
		super._on_health_died(killing_hit)
		return
	disable_combat_collisions()
	state_machine.transition_to(&"Flee")
	driven_off.emit(self)
