class_name PrunerEnemy
extends EnemyBase
## 06 — The Pruner (Floor 2 — Assassin / Dasher).
## Thin scene coordinator wiring PrunerDashSlashData, QuickSnip attack data,
## XSlashHitbox3D, QuickSnipHitbox3D, diagonal DashLaneDecal, and PrunerAIController.

const COLOR_DANGER_CRIMSON := Color(1.0, 0.164706, 0.372549, 1.0)
const COLOR_FLASH_WHITE := Color(1.0, 1.0, 1.0, 1.0)
const COLOR_SPARK_AMBER := Color(1.0, 0.619608, 0.172549, 1.0)

@export var dash_slash_data: PrunerDashSlashData
@export var quick_snip_data: EnemyAttackData
@export var free_on_death: bool = false

@onready var ai: PrunerAIController = $PrunerAIController
@onready var xslash_hitbox: Hitbox3D = $XSlashHitbox3D
@onready var quick_snip_hitbox: Hitbox3D = $QuickSnipHitbox3D
@onready var dash_lane_decal: MeshInstance3D = $DashLaneDecal

var _backstep_cooldown_remaining: float = 0.0
var _quick_snip_cooldown_remaining: float = 0.0
var _locked_dash_direction: Vector3 = Vector3.FORWARD


func _on_enemy_ready() -> void:
	if dash_slash_data == null:
		dash_slash_data = PrunerDashSlashData.new()
	if quick_snip_data == null:
		quick_snip_data = EnemyAttackData.new()

	xslash_hitbox.owner_entity = self
	xslash_hitbox.deactivate()
	quick_snip_hitbox.owner_entity = self
	quick_snip_hitbox.deactivate()

	ai.setup(self)
	set_dash_lane_visible(false)


func _process(delta: float) -> void:
	super._process(delta)
	if _backstep_cooldown_remaining > 0.0:
		_backstep_cooldown_remaining = maxf(_backstep_cooldown_remaining - delta, 0.0)
	if _quick_snip_cooldown_remaining > 0.0:
		_quick_snip_cooldown_remaining = maxf(_quick_snip_cooldown_remaining - delta, 0.0)


func is_backstep_ready() -> bool:
	return _backstep_cooldown_remaining <= 0.0


func start_backstep_cooldown() -> void:
	_backstep_cooldown_remaining = dash_slash_data.backstep_cooldown if dash_slash_data != null else 2.4


func is_state_delay_active() -> bool:
	return _state_delay_remaining > 0.0


func clear_state_delay() -> void:
	_state_delay_remaining = 0.0


func is_quick_snip_ready() -> bool:
	return _quick_snip_cooldown_remaining <= 0.0 and not is_state_delay_active()


func start_quick_snip_cooldown() -> void:
	_quick_snip_cooldown_remaining = quick_snip_data.cooldown if quick_snip_data != null else 1.4


func set_locked_dash_direction(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() > 0.0001:
		_locked_dash_direction = flat.normalized()
	else:
		_locked_dash_direction = -global_transform.basis.z.normalized()


func get_locked_dash_direction() -> Vector3:
	return _locked_dash_direction


func set_dash_lane_visible(visible_state: bool) -> void:
	if dash_lane_decal != null:
		dash_lane_decal.visible = visible_state


func spawn_double_snap_glint(snap_index: int) -> void:
	var root := Node3D.new()
	root.name = "PrunerSnapGlint_%d" % snap_index
	add_child(root)
	var x_offset := -0.42 if snap_index == 1 else 0.42
	root.position = Vector3(x_offset, 1.15, -0.75)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = COLOR_FLASH_WHITE
	mat.no_depth_test = true

	for angle in [45.0, -45.0]:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.55, 0.05, 0.05)
		box.material = mat
		bar.mesh = box
		bar.rotation_degrees = Vector3(0.0, 0.0, angle)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bar)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(root, "scale", Vector3(1.65, 1.65, 1.65), 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.14)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(root):
			root.queue_free()
	)


func spawn_xcross_slash_vfx() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return

	var root := Node3D.new()
	root.name = "PrunerXCrossVFX"
	parent_node.add_child(root)
	root.global_transform = global_transform
	root.global_position += Vector3(0.0, 1.0, 0.0) + (-global_transform.basis.z.normalized() * 0.9)

	var crimson_mat := StandardMaterial3D.new()
	crimson_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	crimson_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crimson_mat.albedo_color = Color(COLOR_DANGER_CRIMSON.r, COLOR_DANGER_CRIMSON.g, COLOR_DANGER_CRIMSON.b, 0.9)

	var white_mat := StandardMaterial3D.new()
	white_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white_mat.albedo_color = COLOR_FLASH_WHITE

	for angle in [32.0, -32.0]:
		var slash_outer := MeshInstance3D.new()
		var box_outer := BoxMesh.new()
		box_outer.size = Vector3(2.8, 0.12, 0.45)
		box_outer.material = crimson_mat
		slash_outer.mesh = box_outer
		slash_outer.rotation_degrees = Vector3(0.0, 0.0, angle)
		slash_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(slash_outer)

		var slash_core := MeshInstance3D.new()
		var box_core := BoxMesh.new()
		box_core.size = Vector3(2.4, 0.05, 0.20)
		box_core.material = white_mat
		slash_core.mesh = box_core
		slash_core.rotation_degrees = Vector3(0.0, 0.0, angle)
		slash_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(slash_core)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(root, "scale", Vector3(1.25, 1.15, 1.35), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(crimson_mat, "albedo_color:a", 0.0, 0.24)
	tw.tween_property(white_mat, "albedo_color:a", 0.0, 0.18)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(root):
			root.queue_free()
	)


func spawn_blade_lock_sparks() -> void:
	var root := Node3D.new()
	root.name = "PrunerBladeLockSparks"
	add_child(root)
	root.position = Vector3(0.0, 1.1, -0.55)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = COLOR_SPARK_AMBER

	var tw := create_tween().set_parallel(true)
	for i in range(4):
		var spark := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.07, 0.07, 0.07)
		box.material = mat
		spark.mesh = box
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(spark)
		var angle := (TAU / 4.0) * float(i) + 0.4
		var target := Vector3(cos(angle) * 0.65, 0.35 + (i % 2) * 0.2, sin(angle) * 0.65)
		tw.tween_property(spark, "position", target, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	tw.tween_property(mat, "albedo_color:a", 0.0, 0.25)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(root):
			root.queue_free()
	)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if state_machine.current_state != null and state_machine.current_state.on_hit_received(hit_data):
		return
	ai.route_hit_reaction(hit_data)
