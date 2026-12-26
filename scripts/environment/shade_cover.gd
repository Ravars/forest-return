class_name ShadeCover
extends StaticBody3D
## Tall cover that throws a strip of shade while the lamps of Floor 4 flare (see NoonCycle).
## The strip that is drawn is exactly the strip that protects. Breakable ones take player hits and
## are ploughed down by charging enemies, and their shade goes with them.

signal broken

const GROUP := &"shade_cover"
const SHADE_COLOR := Color(0.10, 0.20, 0.46, 0.72)
## Shade per metre of height. NoonCycle hangs its sun at the angle that gives this.
const SHADE_PER_METRE := 1.1
## Bodies on the edge count as inside, in favour of whoever stands there.
const EDGE := 0.25
const RAM_REACH := 1.15
const SFX_CRACK := preload("res://assets/audio/shared/shared_maul_impact_light.wav")
const SFX_BREAK := preload("res://assets/audio/shared/shared_maul_impact_mid.wav")

@export var radius: float = 0.9
@export var height: float = 3.2
@export var breakable: bool = true
@export var toughness: float = 90.0
@export var chunk_color: Color = Color("#5E9A5A")

@onready var _model: Node3D = $Model

var is_broken: bool = false
var _strip: MeshInstance3D = null
var _strip_mat: StandardMaterial3D = null


func _ready() -> void:
	add_to_group(GROUP)
	for part in _model.find_children("Stump", "", true, false) + _model.find_children("Chunk_*", "", true, false):
		(part as Node3D).visible = false
	add_to_group(&"cover")
	if breakable:
		add_to_group(&"breakable")
	var hurtbox := get_node_or_null(^"Hurtbox3D") as Hurtbox3D
	if hurtbox != null:
		hurtbox.owner_entity = self
		hurtbox.hit_received.connect(_on_hit)


## Charging enemies leave their collision layer, so measure instead of asking the physics.
func _physics_process(_delta: float) -> void:
	if not breakable or is_broken:
		return
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.state_machine == null:
			continue
		if enemy.state_machine.get_current_state_name() in [&"Charge_Run", &"Roll_AttackLoop"] \
				and _flat(enemy.global_position - global_position).length() <= radius + RAM_REACH:
			shatter()
			return


func shade_length() -> float:
	return height * SHADE_PER_METRE


## Is `point` in this cover's shade when the shade falls `toward` (a flat unit vector)?
func shades(point: Vector3, toward: Vector3) -> bool:
	if is_broken:
		return false
	var offset := _flat(point - global_position)
	var along := offset.dot(Vector2(toward.x, toward.z))
	var side := absf(offset.cross(Vector2(toward.x, toward.z)))
	return along >= 0.0 and along <= shade_length() + EDGE and side <= radius + EDGE


func show_shade(toward: Vector3, time: float) -> void:
	hide_shade(0.0)
	if is_broken:
		return
	var plane := PlaneMesh.new()
	var length := _visible_length(toward)
	plane.size = Vector2(radius * 2.0, length)
	_strip_mat = StandardMaterial3D.new()
	_strip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_strip_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_strip_mat.albedo_color = Color(SHADE_COLOR, 0.0)
	_strip_mat.render_priority = -1
	_strip = MeshInstance3D.new()
	_strip.name = "ShadeStrip"
	_strip.mesh = plane
	_strip.material_override = _strip_mat
	_strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_strip)
	_strip.global_basis = Basis(Vector3.UP, atan2(toward.x, toward.z))
	_strip.global_position = global_position + toward * length * 0.5 + Vector3.UP * 0.05
	_strip.create_tween().tween_property(_strip_mat, ^"albedo_color:a", SHADE_COLOR.a, time)
	_cast_shadows(false)


## The strip stops at the room's walls, or it would hang in the air outside.
func _visible_length(toward: Vector3) -> float:
	var from := global_position + Vector3.UP * 0.6
	var query := PhysicsRayQueryParameters3D.create(from, from + toward * shade_length(), 1, [get_rid()])
	var skip: Array[RID] = [get_rid()]
	for _i in 6:
		query.exclude = skip
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			break
		if (hit["collider"] as Node).name == &"WallBody":
			return from.distance_to(hit["position"])
		skip.append(hit["rid"])
	return shade_length()


func hide_shade(time: float) -> void:
	if not is_instance_valid(_strip):
		return
	_cast_shadows(true)
	if time <= 0.0:
		_strip.queue_free()
	else:
		var tw := _strip.create_tween()
		tw.tween_property(_strip_mat, ^"albedo_color:a", 0.0, time)
		tw.tween_callback(_strip.queue_free)
	_strip = null


## The engine's own shadow is a little longer than the strip, and would promise shade that does not protect.
func _cast_shadows(on: bool) -> void:
	for mesh in _model.find_children("*", "GeometryInstance3D", true, false):
		(mesh as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func shatter() -> void:
	if is_broken or not breakable:
		return
	is_broken = true
	hide_shade(0.0)
	_leave_stump()
	_model.visible = false
	set_deferred(&"collision_layer", 0)
	($Hurtbox3D as Hurtbox3D).set_active(false)
	var host := get_parent()
	for level: float in [0.4, 1.4, 2.4]:
		CentipedeFx.burst(host, global_position + Vector3.UP * level, CentipedeFx.SHARD, chunk_color, 9, 5.0, 0.7, 0.32, 13.0)
	CentipedeFx.dust_ring(host, global_position + Vector3.UP * 0.1, radius, Color(0.86, 0.76, 0.60, 0.8), 10, 2.6)
	_play(SFX_BREAK, 0.0, 0.85)
	broken.emit()
	CentipedeFx.free_after(self, 1.6)


func _leave_stump() -> void:
	var stump := _model.find_child("Stump", true, false) as Node3D
	if stump != null:
		stump.reparent(get_parent())
		stump.visible = true


func _on_hit(hit: HitData) -> void:
	if not breakable or is_broken:
		return
	toughness -= hit.damage
	if toughness <= 0.0:
		shatter()
		return
	_play(SFX_CRACK, -6.0, 0.9)
	CentipedeFx.burst(get_parent(), global_position + Vector3.UP * 1.1, CentipedeFx.SHARD, chunk_color, 6, 4.0, 0.5, 0.2, 13.0)
	var push := hit.knockback_direction
	var tw := create_tween()
	tw.tween_property(_model, ^"rotation", Vector3(push.z, 0.0, -push.x) * 0.10, 0.06)
	tw.tween_property(_model, ^"rotation", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _play(stream: AudioStream, volume_db: float, pitch: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.bus = &"Impacts"
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)
