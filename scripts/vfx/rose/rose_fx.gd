class_name RoseFx
extends RefCounted
## One-shot flower effects for the Briar Rose, built on the shared CentipedeFx sprites.
## Blush, ivory and pollen gold only: saturated crimson-pink is reserved for enemy warnings.

const BLUSH := Color("#FFC4D6")
const PETAL := Color("#FF9FBE")
const ROSE := Color("#E0708F")
const IVORY := Color("#FFF4E6")
const POLLEN := Color("#FFD36B")
const LEAF := Color("#7DBB4B")
const THORN := Color("#DDEBC4")
const DUST := Color(0.66, 0.60, 0.52, 0.65)

const _SH := "res://assets/vfx/rose/shaders/"
const FLOWER_SHADER := preload(_SH + "fx_rose_flower.gdshader")
const THRUST_SHADER := preload(_SH + "fx_rose_thrust.gdshader")
const CUT_SHADER := preload(_SH + "fx_rose_cut.gdshader")
const MANDALA_SHADER := preload(_SH + "fx_rose_mandala.gdshader")


## A drawn rose. Billboards face the camera, the others lie flat on the floor.
static func flower(host: Node, size: float, billboard: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if billboard:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * size
		mi.mesh = quad
	else:
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * size
		mi.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = FLOWER_SHADER
	mat.set_shader_parameter(&"billboard", 1.0 if billboard else 0.0)
	mat.set_shader_parameter(&"turn", randf() * TAU)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	return mi


## Rose that snaps open, holds for a breath and dissolves.
static func blossom(host: Node, at: Vector3, size: float, life: float, billboard: bool = true) -> void:
	var mi := flower(host, size, billboard)
	mi.global_position = at
	mi.scale = Vector3.ONE * 0.45
	var mat := mi.material_override as ShaderMaterial
	# Big floor roses stay see-through so they never hide an enemy warning.
	var solid := 1.0 if billboard or size < 3.0 else 0.6
	mat.set_shader_parameter(&"alpha", solid)
	var spin := randf() * TAU
	var tw := mi.create_tween()
	CentipedeFx.tween_param(tw, mat, &"open", 0.15, 1.0, life * 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mi, ^"scale", Vector3.ONE, life * 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	CentipedeFx.tween_param(tw.parallel(), mat, &"turn", spin, spin + 1.1, life * 0.38).set_ease(Tween.EASE_OUT)
	tw.tween_interval(life * 0.18)
	CentipedeFx.tween_param(tw, mat, &"alpha", solid, 0.0, life * 0.44)
	tw.parallel().tween_property(mi, ^"scale", Vector3.ONE * 1.18, life * 0.44)
	tw.tween_callback(mi.queue_free)


## Loose petals in three tones, tumbling slowly to the ground.
static func petals(host: Node, at: Vector3, amount: int, speed: float, dir: Vector3 = Vector3.UP, spread: float = 75.0, life: float = 0.9, size: float = 0.21) -> void:
	for tone: Array in [[PETAL, 0.5], [IVORY, 0.3], [ROSE, 0.2]]:
		var n := roundi(amount * float(tone[1]))
		if n <= 0:
			continue
		var p := CentipedeFx.burst(host, at, CentipedeFx.PETAL, tone[0], n, speed, life, size, 2.6, dir, spread)
		p.damping_min = speed * 0.7
		p.damping_max = speed * 1.3


## Petals flung outwards in a flat ring.
static func petal_ring(host: Node, at: Vector3, radius: float, amount: int, speed: float, life: float = 0.8) -> void:
	for tone: Color in [PETAL, IVORY]:
		var p := CentipedeFx.dust_ring(host, at, radius, tone, maxi(amount / 2, 1), speed, 0.24, life)
		(p.mesh as QuadMesh).material = CentipedeFx.particle_material(CentipedeFx.PETAL)


## Thorn-shaped streak along the blade. `side_deg` angles it, `reach` is its length in metres.
static func thrust(player: Node3D, height: float, reach: float, width: float, color: Color, duration: float, side_deg: float = 0.0, start: float = 0.35) -> void:
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, reach)
	mi.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = THRUST_SHADER
	mat.set_shader_parameter(&"color", color)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.add_child(mi)
	mi.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(side_deg)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0.05, height, -start - reach * 0.5))
	CentipedeFx.animate(mi, &"t", 0.0, 1.0, duration, true)


## Crescent of a cut, with petals shed along its path. Angles as in TankFx.swing().
static func swing(player: Node3D, host: Node, height: float, from_deg: float, sweep_deg: float, roll_deg: float, color: Color, duration: float, outer: float = 2.3) -> void:
	var local := Transform3D(Basis(Vector3.FORWARD, deg_to_rad(roll_deg)), Vector3(0.0, height, 0.0))
	var arc := CentipedeFx.slash(player, player.global_transform * local, outer * 0.35, outer, from_deg, sweep_deg, color, duration)
	var mat := arc.material_override as ShaderMaterial
	mat.shader = CUT_SHADER
	mat.set_shader_parameter(&"lobes", absf(sweep_deg) / 42.0)
	var steps := maxi(int(absf(sweep_deg) / 45.0), 2)
	for i in range(steps):
		var a := deg_to_rad(from_deg + sweep_deg * (float(i) + 0.5) / float(steps))
		var dir := player.global_transform.basis * Vector3(sin(a), 0.0, -cos(a))
		petals(host, player.global_position + Vector3.UP * height + dir * outer * 0.85, 3, 2.6, dir, 50.0, 0.7, 0.18)


static func mandala(host: Node, at: Vector3, radius: float, grow: float, hold: float) -> void:
	var mi := CentipedeFx.ground_quad(host, Vector3(at.x, at.y + 0.04, at.z), radius, MANDALA_SHADER)
	mi.rotation.y = randf() * TAU
	var mat := mi.material_override as ShaderMaterial
	mat.set_shader_parameter(&"fade", 0.0)
	var tw := mi.create_tween()
	CentipedeFx.tween_param(tw, mat, &"reach", 0.05, 1.0, grow).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mi, ^"rotation:y", mi.rotation.y - 1.6, grow + hold + 0.4)
	tw.tween_interval(hold)
	CentipedeFx.tween_param(tw, mat, &"fade", 0.0, 1.0, 0.4)
	tw.tween_callback(mi.queue_free)


## Small contact flash: ivory star, pollen sparks and a few petals.
static func prick(host: Node, at: Vector3, away: Vector3, power: float) -> void:
	var star := CentipedeFx.burst(host, at, CentipedeFx.STAR, IVORY, 1, 0.0, 0.12, 0.8 + power * 0.9, 0.0)
	star.lifetime_randomness = 0.0
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, POLLEN, 4 + int(power * 6.0), 6.0 + power * 4.0, 0.24, 0.26, 6.0, away + Vector3.UP * 0.3, 40.0)
	petals(host, at, 4 + int(power * 7.0), 4.0 + power * 2.0, away + Vector3.UP * 0.4, 55.0, 0.75)


## The payoff: a rose bursts open on the enemy. `full` = all five buds.
static func bloom(host: Node, at: Vector3, floor_y: float, count: int, full: bool) -> void:
	blossom(host, at + Vector3.UP * 0.25, 1.0 + 0.16 * count + (0.5 if full else 0.0), 0.5 if full else 0.38)
	petals(host, at, 8 + count * 4, 5.0 + count * 0.5, Vector3.UP, 110.0, 1.1, 0.24)
	CentipedeFx.burst(host, at, CentipedeFx.SPARK, POLLEN, 6 + count * 2, 9.0, 0.32, 0.34, 6.0, Vector3.UP, 180.0)
	if not full:
		return
	var ground := Vector3(at.x, floor_y + 0.06, at.z)
	CentipedeFx.shockwave(host, ground, 2.6, BLUSH, 0.34, 0.14)
	petal_ring(host, ground + Vector3.UP * 0.2, 0.7, 18, 4.5)
	mandala(host, Vector3(at.x, floor_y, at.z), 1.9, 0.2, 0.35)
	CentipedeFx.burst(host, at, CentipedeFx.GLOW, POLLEN, 12, 1.6, 1.0, 0.24, -1.2, Vector3.UP, 180.0)
