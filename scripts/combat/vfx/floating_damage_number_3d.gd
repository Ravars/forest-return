class_name FloatingDamageNumber3D
extends Label3D
## World-space flying damage popup spawned whenever an enemy takes damage or deflects a hit.
## Uses bold dark-ink outline and color coding for Normal, Heavy, Exposed Bonus, and Deflect.

@export var lifetime: float = 0.72
@export var rise_speed: float = 2.1
@export var gravity: float = 3.2

var _velocity: Vector3 = Vector3.ZERO
var _elapsed: float = 0.0
var _base_scale: float = 1.0


static func spawn_damage(
	parent: Node,
	world_pos: Vector3,
	amount: float,
	is_heavy: bool = false,
	is_bonus_vuln: bool = false
) -> FloatingDamageNumber3D:
	if parent == null:
		return null
	var popup := FloatingDamageNumber3D.new()
	parent.add_child(popup)

	var display_val := maxi(int(round(amount)), 1)
	var label_text := "%d!" % display_val if is_bonus_vuln else "%d" % display_val
	var color := Color.html("#F0EAD6")
	var scale_mult := 1.0
	if is_bonus_vuln:
		color = Color.html("#FFE14D")
		scale_mult = 1.32
	elif is_heavy:
		color = Color.html("#FF9E2C")
		scale_mult = 1.18

	popup._configure(world_pos, label_text, color, scale_mult)
	return popup


static func spawn_text(
	parent: Node,
	world_pos: Vector3,
	label_text: String,
	color: Color = Color.html("#E6F0FF"),
	scale_mult: float = 0.95
) -> FloatingDamageNumber3D:
	if parent == null:
		return null
	var popup := FloatingDamageNumber3D.new()
	parent.add_child(popup)
	popup._configure(world_pos, label_text, color, scale_mult)
	return popup


func _configure(world_pos: Vector3, label_text: String, color: Color, scale_mult: float) -> void:
	text = label_text
	font_size = 54
	outline_size = 14
	pixel_size = 0.0085
	modulate = color
	outline_modulate = Color.html("#141210")
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	render_priority = 20

	var jitter_x := randf_range(-0.35, 0.35)
	var jitter_z := randf_range(-0.25, 0.25)
	global_position = world_pos + Vector3(jitter_x, 0.0, jitter_z)
	_velocity = Vector3(randf_range(-0.9, 0.9), rise_speed, randf_range(-0.6, 0.6))
	_base_scale = scale_mult
	scale = Vector3.ONE * (_base_scale * 0.65)
	_elapsed = 0.0


func _process(delta: float) -> void:
	_elapsed += delta
	var t := clampf(_elapsed / maxf(lifetime, 0.1), 0.0, 1.0)

	global_position += _velocity * delta
	_velocity.y -= gravity * delta

	# Quick punch-in scale pop during first 18% of lifetime, then settle.
	var pop_scale := _base_scale * (lerpf(0.65, 1.22, t / 0.18) if t < 0.18 else lerpf(1.22, 0.92, (t - 0.18) / 0.82))
	scale = Vector3.ONE * pop_scale

	# Fade out smoothly in the last 35% of lifetime.
	var alpha := 1.0 if t < 0.65 else clampf(1.0 - (t - 0.65) / 0.35, 0.0, 1.0)
	modulate.a = alpha
	outline_modulate.a = alpha

	if _elapsed >= lifetime:
		queue_free()
