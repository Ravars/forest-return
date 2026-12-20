class_name BarkGolemEnemy
extends EnemyBase
## 08 — The Bark-Golem (Floor 2 — Heavy / Tank — Robot-Plant Hybrid).
## Blocks frontal light/mid attacks with its wooden slab-shield, shatters open under Strong
## Heavy hits into a 1.50s exposed punish window, and unleashes an overhead Slam firing a fan
## of 7 wood-splinter projectiles.

signal shield_blocked(hit_data: HitData)
signal shield_broken
signal splinters_fired(count: int)

const COLOR_DANGER_CRIMSON := Color(1.0, 0.164706, 0.372549, 1.0) # #FF2A5F
const COLOR_BARK_AMBER := Color(1.0, 0.54902, 0.101961, 1.0) # #FF8C1A
const COLOR_GUARD_BREAK_YELLOW := Color(1.0, 0.882353, 0.301961, 1.0) # #FFE14D
const COLOR_FOLIAGE_GREEN := Color(0.427451, 0.65098, 0.196078, 1.0) # #6DA632

@export var combat_data: BarkGolemCombatData
@export var free_on_death: bool = false

@onready var ai: BarkGolemAIController = $BarkGolemAIController
@onready var slam_hitbox: Hitbox3D = $SlamHitbox3D
@onready var shield_bash_hitbox: Hitbox3D = $ShieldBashHitbox3D
@onready var slam_wedge_decal: MeshInstance3D = $SlamWedgeDecal

var _bash_cooldown_remaining: float = 0.0
var _locked_slam_direction: Vector3 = Vector3.FORWARD


func _on_enemy_ready() -> void:
	if combat_data == null:
		combat_data = BarkGolemCombatData.new()

	slam_hitbox.owner_entity = self
	slam_hitbox.deactivate()
	shield_bash_hitbox.owner_entity = self
	shield_bash_hitbox.deactivate()
	set_slam_wedge_visible(false)

	if not hurtbox.hit_deflected.is_connected(_on_hurtbox_hit_deflected):
		hurtbox.hit_deflected.connect(_on_hurtbox_hit_deflected)

	ai.setup(self)


func _process(delta: float) -> void:
	super._process(delta)
	if _bash_cooldown_remaining > 0.0:
		_bash_cooldown_remaining = maxf(_bash_cooldown_remaining - delta, 0.0)


func set_frontal_block_active(enabled: bool) -> void:
	if hurtbox != null:
		hurtbox.deflects_light_frontal = enabled


func is_frontal_block_active() -> bool:
	return hurtbox != null and hurtbox.deflects_light_frontal


func is_bash_ready() -> bool:
	return _bash_cooldown_remaining <= 0.0 and _state_delay_remaining <= 0.0


func start_bash_cooldown() -> void:
	_bash_cooldown_remaining = combat_data.bash_cooldown if combat_data != null else 2.2
	start_state_delay()


func clear_all_cooldowns() -> void:
	_attack_cooldown_remaining = 0.0
	_bash_cooldown_remaining = 0.0
	_state_delay_remaining = 0.0


func set_locked_slam_direction(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() > 0.0001:
		_locked_slam_direction = flat.normalized()
	else:
		_locked_slam_direction = movement.get_forward()


func get_locked_slam_direction() -> Vector3:
	return _locked_slam_direction


func set_slam_wedge_visible(visible_state: bool) -> void:
	if slam_wedge_decal != null:
		slam_wedge_decal.visible = visible_state


func fire_wood_splinter_fan() -> Array[WoodSplinterProjectile]:
	var spawned: Array[WoodSplinterProjectile] = []
	var parent_node := get_parent()
	if parent_node == null or combat_data == null:
		return spawned

	var count := maxi(combat_data.splinter_count, 1)
	var half_spread := deg_to_rad(combat_data.splinter_fan_angle_deg * 0.5)
	var forward := get_locked_slam_direction()
	var origin := global_position + Vector3(0.0, 0.85, 0.0) + forward * 1.15

	for i in range(count):
		var t := 0.5 if count == 1 else float(i) / float(count - 1)
		var angle := lerpf(-half_spread, half_spread, t)
		var dir := forward.rotated(Vector3.UP, angle).normalized()
		var hd := HitData.create(combat_data.splinter_damage, HitData.HitStrength.LIGHT, 4.5, dir, self)
		var proj := WoodSplinterProjectile.spawn_splinter(
			parent_node,
			origin,
			dir,
			combat_data.splinter_speed,
			combat_data.splinter_lifetime,
			hd,
			self
		)
		spawned.append(proj)

	splinters_fired.emit(spawned.size())
	_add_camera_trauma(0.28)
	return spawned


func spawn_shield_break_vfx() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var root := Node3D.new()
	root.name = "BarkGolemGuardBreakVFX"
	parent_node.add_child(root)
	root.global_position = global_position + Vector3(0.0, 1.35, 0.0)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(COLOR_GUARD_BREAK_YELLOW.r, COLOR_GUARD_BREAK_YELLOW.g, COLOR_GUARD_BREAK_YELLOW.b, 0.9)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.55
	torus.outer_radius = 0.85
	torus.rings = 20
	torus.ring_segments = 8
	torus.material = mat
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)

	var tw := parent_node.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(3.2, 1.4, 3.2), 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.28)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(root):
			root.queue_free()
	)
	_add_camera_trauma(0.22)


func _add_camera_trauma(amount: float) -> void:
	if get_tree() == null:
		return
	var cam := get_tree().get_first_node_in_group(&"main_camera")
	if cam != null and cam.has_method(&"add_trauma"):
		cam.call(&"add_trauma", amount)


func _on_hurtbox_hit_deflected(hit_data: HitData) -> void:
	if health.is_dead:
		return
	shield_blocked.emit(hit_data)
	var st_name := state_machine.get_current_state_name()
	if st_name == &"Idle" or st_name == &"Move_Stomp":
		state_machine.transition_to(&"Block_Hit", {"hit_data": hit_data})


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)
