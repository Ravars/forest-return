class_name TadpoleMineDrone
extends CharacterBody3D
## Chasing explosive tadpole-pod drone flung by 11 — The Brood-Hopper.
## Skitters toward the player and explodes in a bright orange #FF6B2B pop on proximity or expiry.
## Can be destroyed early by player attacks (1-hit low-HP Hurtbox3D).

signal exploded(pos: Vector3, hit_player: bool)

const COLOR_POD_OLIVE := Color(0.290196, 0.262745, 0.196078, 1.0) # #4A4332
const COLOR_EYE_YELLOW := Color(1.0, 0.882353, 0.301961, 1.0) # #FFE14D
const COLOR_POP_ORANGE := Color(1.0, 0.419608, 0.168627, 0.92) # #FF6B2B

var move_speed: float = 4.6
var explode_radius: float = 1.65
var trigger_distance: float = 1.35
var explode_damage: float = 12.0
var lifetime: float = 6.0
var source_entity: Node = null

var _elapsed: float = 0.0
var _launch_timer: float = 0.28
var _launch_vel: Vector3 = Vector3.ZERO
var _detonated: bool = false
var _hurtbox: Hurtbox3D = null


static func spawn_drone(
	parent: Node,
	origin: Vector3,
	launch_velocity: Vector3,
	p_damage: float,
	p_speed: float,
	p_source: Node
) -> TadpoleMineDrone:
	var drone := TadpoleMineDrone.new()
	drone.name = "TadpoleMineDrone"
	drone._launch_vel = launch_velocity
	drone.explode_damage = p_damage
	drone.move_speed = p_speed
	drone.source_entity = p_source
	drone.position = origin
	parent.add_child(drone)
	drone.global_position = origin
	return drone


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.28
	col.shape = sphere
	col.position = Vector3(0.0, 0.28, 0.0)
	add_child(col)

	_hurtbox = Hurtbox3D.new()
	_hurtbox.name = "Hurtbox3D"
	_hurtbox.owner_entity = self
	_hurtbox.collision_layer = 64
	_hurtbox.collision_mask = 0
	var hcol := CollisionShape3D.new()
	var hsphere := SphereShape3D.new()
	hsphere.radius = 0.45
	hcol.shape = hsphere
	hcol.position = Vector3(0.0, 0.3, 0.0)
	_hurtbox.add_child(hcol)
	add_child(_hurtbox)
	_hurtbox.hit_received.connect(_on_struck_by_player)

	_build_visual()


func _build_visual() -> void:
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = COLOR_POD_OLIVE
	body_mat.roughness = 0.35
	var body := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.24
	sph.height = 0.38
	sph.radial_segments = 10
	sph.rings = 5
	sph.material = body_mat
	body.mesh = sph
	body.position = Vector3(0.0, 0.26, 0.0)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_mat.albedo_color = COLOR_EYE_YELLOW
	for x_off in [-0.1, 0.1]:
		var eye := MeshInstance3D.new()
		var esph := SphereMesh.new()
		esph.radius = 0.06
		esph.height = 0.12
		esph.material = eye_mat
		eye.mesh = esph
		eye.position = Vector3(x_off, 0.34, -0.18)
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(eye)


func _physics_process(delta: float) -> void:
	if _detonated:
		return

	_elapsed += delta
	if _launch_timer > 0.0:
		_launch_timer -= delta
		velocity = _launch_vel
		_launch_vel.y -= 22.0 * delta
		move_and_slide()
		return

	var target := _find_player()
	if target != null:
		var diff := target.global_position - global_position
		diff.y = 0.0
		var dist := diff.length()
		if dist <= trigger_distance:
			_detonate(true)
			return
		var dir := diff / maxf(dist, 0.001)
		velocity.x = dir.x * move_speed
		velocity.z = dir.z * move_speed
		rotation.y = atan2(-dir.x, -dir.z)
	else:
		velocity.x = 0.0
		velocity.z = 0.0

	if not is_on_floor():
		velocity.y -= 24.0 * delta
	else:
		velocity.y = 0.0
	move_and_slide()

	if _elapsed >= lifetime:
		_detonate(false)


func _find_player() -> Node3D:
	if get_tree() == null:
		return null
	return get_tree().get_first_node_in_group(&"player") as Node3D


func _on_struck_by_player(_hit_data: HitData) -> void:
	# Popped harmlessly by player cleave!
	_detonate(false)


func _detonate(damage_player: bool) -> void:
	if _detonated:
		return
	_detonated = true
	var hit_any := false
	if damage_player and get_tree() != null:
		for node in get_tree().get_nodes_in_group(&"player"):
			if not (node is Node3D):
				continue
			var p := node as Node3D
			var diff := p.global_position - global_position
			if Vector2(diff.x, diff.z).length() <= explode_radius:
				var hb := p.get_node_or_null("Hurtbox3D") as Hurtbox3D
				if hb != null and not hb.invulnerable:
					var dir := Vector3(diff.x, 0.0, diff.z)
					dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.BACK
					var hd := HitData.create(explode_damage, HitData.HitStrength.LIGHT, 5.0, dir, source_entity)
					if hb.receive_hit(hd):
						hit_any = true

	_spawn_pop_vfx()
	exploded.emit(global_position, hit_any)
	queue_free()


func _spawn_pop_vfx() -> void:
	var host := get_parent()
	if host == null:
		return
	var pop := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.45
	sph.height = 0.9
	sph.radial_segments = 10
	sph.rings = 5
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = COLOR_POP_ORANGE
	sph.material = mat
	pop.mesh = sph
	pop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(pop)
	pop.global_position = global_position + Vector3(0.0, 0.35, 0.0)

	var tw := host.create_tween().set_parallel(true)
	tw.tween_property(pop, "scale", Vector3(2.8, 2.8, 2.8), 0.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(pop):
			pop.queue_free()
	)
