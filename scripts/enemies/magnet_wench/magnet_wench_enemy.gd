class_name MagnetWenchEnemy
extends EnemyBase
## N3 — The Magnet-Wench (Floor 1 — Stationary Puller).
## Bolted scrap-crane winch that projects an orange chain-line telegraph, launches a
## magnetic grapple claw to reel the player inward, and jams in the floor on a miss (1.3s punish).

signal hook_launched(hook: MagneticChainHook)
signal player_hooked(target_body: Node3D)
signal hook_jammed

const COLOR_SPARK_ORANGE := Color(1.0, 0.619608, 0.172549, 0.78) # #FF9E2C

static var _shared_telegraph_mat: StandardMaterial3D = null

@export var hook_data: MagnetWenchHookData
@export var free_on_death: bool = false

@onready var ai: MagnetWenchAIController = $MagnetWenchAIController

var locked_aim_direction: Vector3 = Vector3.FORWARD
var active_hook: MagneticChainHook = null
var is_jammed: bool = false

var _telegraph_line: MeshInstance3D = null


func _on_enemy_ready() -> void:
	if hook_data == null:
		hook_data = MagnetWenchHookData.new()
	ai.setup(self)


func _exit_tree() -> void:
	clear_telegraph_line()
	clear_active_hook()


func clear_all_cooldowns() -> void:
	_attack_cooldown_remaining = 0.0
	_state_delay_remaining = 0.0


func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	if health.is_dead:
		return
	# Exposed winch gear while claw is jammed in the floor takes bonus punish damage.
	if is_jammed and hook_data != null and hook_data.stuck_damage_multiplier > 1.0:
		var boosted := HitData.create(
			hit_data.damage * hook_data.stuck_damage_multiplier,
			hit_data.hit_strength,
			hit_data.knockback_force,
			hit_data.knockback_direction,
			hit_data.source,
			hit_data.poise_damage,
			hit_data.can_break_armor
		)
		super._on_hurtbox_hit_received(boosted)
		return
	super._on_hurtbox_hit_received(hit_data)


func show_telegraph_line(aim_dir: Vector3) -> void:
	var host := get_parent()
	if host == null:
		return
	var flat_dir := Vector3(aim_dir.x, 0.0, aim_dir.z).normalized()
	if flat_dir.length_squared() < 0.001:
		flat_dir = movement.get_forward()
	locked_aim_direction = flat_dir

	if _shared_telegraph_mat == null:
		_shared_telegraph_mat = StandardMaterial3D.new()
		_shared_telegraph_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shared_telegraph_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shared_telegraph_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shared_telegraph_mat.albedo_color = COLOR_SPARK_ORANGE

	if not is_instance_valid(_telegraph_line):
		_telegraph_line = MeshInstance3D.new()
		_telegraph_line.name = "MagnetWenchTelegraphLine"
		var box := BoxMesh.new()
		box.size = Vector3(0.14, 0.03, hook_data.max_hook_range)
		_telegraph_line.mesh = box
		_telegraph_line.material_override = _shared_telegraph_mat
		_telegraph_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(_telegraph_line)

	var angle := atan2(flat_dir.x, flat_dir.z)
	var mid := Vector3(global_position.x, 0.09, global_position.z) + flat_dir * (hook_data.max_hook_range * 0.5)
	_telegraph_line.global_position = mid
	_telegraph_line.rotation = Vector3(0.0, angle, 0.0)


func clear_telegraph_line() -> void:
	if is_instance_valid(_telegraph_line):
		_telegraph_line.queue_free()
	_telegraph_line = null


func spawn_chain_hook() -> MagneticChainHook:
	clear_active_hook()
	var host := get_parent()
	if host == null:
		return null
	var origin := global_position + Vector3(0.0, hook_data.launch_height, 0.0) + locked_aim_direction * 0.7
	active_hook = MagneticChainHook.launch_hook(
		host,
		origin,
		locked_aim_direction,
		hook_data.hook_speed,
		hook_data.max_hook_range,
		hook_data.hook_damage,
		self
	)
	hook_launched.emit(active_hook)
	return active_hook


func clear_active_hook() -> void:
	if is_instance_valid(active_hook):
		active_hook.queue_free()
	active_hook = null
