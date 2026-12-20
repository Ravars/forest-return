class_name GlasswingSkimmerEnemy
extends EnemyBase
## 12 — The Glasswing Skimmer (Floor 2 — Fast Aerial Strafer).
## Hovering cobalt-winged dragonfly drone that locks a cyan laser sight, fires a 3-bolt
## needle volley, then whips sideways with StrafeDash_Burst.

signal needle_fired(bolt: CyanNeedleProjectile)

const COLOR_CYAN_LASER := Color(0.0, 0.898039, 1.0, 1.0) # #00E5FF
const COLOR_COBALT_TRAIL := Color(0.070588, 0.345098, 0.788235, 0.65)

@export var combat_data: GlasswingCombatData
@export var free_on_death: bool = false

@onready var ai: GlasswingSkimmerAIController = $GlasswingSkimmerAIController
@onready var dive_hitbox: Hitbox3D = $DiveStingHitbox3D
@onready var laser_sight: MeshInstance3D = $LaserSightMesh
@onready var ground_shadow: MeshInstance3D = $GroundShadow

var _dive_cooldown_remaining: float = 0.0
var _locked_aim_dir: Vector3 = Vector3.FORWARD
var _strafe_sign: float = 1.0


func _on_enemy_ready() -> void:
	if combat_data == null:
		combat_data = GlasswingCombatData.new()
	movement.set_use_gravity(false)
	dive_hitbox.owner_entity = self
	dive_hitbox.deactivate()
	set_laser_sight_visible(false)
	_strafe_sign = 1.0 if (get_instance_id() % 2 == 0) else -1.0
	ai.setup(self)


func _process(delta: float) -> void:
	super._process(delta)
	if _dive_cooldown_remaining > 0.0:
		_dive_cooldown_remaining = maxf(_dive_cooldown_remaining - delta, 0.0)


func is_dive_ready() -> bool:
	return _dive_cooldown_remaining <= 0.0 and _state_delay_remaining <= 0.0


func start_dive_cooldown() -> void:
	_dive_cooldown_remaining = combat_data.dive_cooldown if combat_data != null else 2.0
	start_state_delay(0.4)


func clear_all_cooldowns() -> void:
	_attack_cooldown_remaining = 0.0
	_dive_cooldown_remaining = 0.0
	_state_delay_remaining = 0.0


func set_locked_aim_direction(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	_locked_aim_dir = flat.normalized() if flat.length_squared() > 0.0001 else movement.get_forward()


func get_locked_aim_direction() -> Vector3:
	return _locked_aim_dir


func get_next_strafe_direction() -> Vector3:
	_strafe_sign = -_strafe_sign
	var fwd := movement.get_forward()
	return Vector3(-fwd.z, 0.0, fwd.x).normalized() * _strafe_sign


func set_laser_sight_visible(visible_state: bool) -> void:
	if laser_sight != null:
		laser_sight.visible = visible_state


func fire_needle_bolt() -> CyanNeedleProjectile:
	var host := get_parent()
	if host == null:
		return null
	var origin := global_position + Vector3(0.0, 0.95, 0.0) + _locked_aim_dir * 0.85
	var hd := HitData.create(combat_data.needle_damage, HitData.HitStrength.LIGHT, 3.5, _locked_aim_dir, self)
	var bolt := CyanNeedleProjectile.spawn_needle(host, origin, _locked_aim_dir, combat_data.needle_speed, 1.6, hd, self)
	needle_fired.emit(bolt)
	return bolt


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)
