@tool
class_name InkPlate
extends StyleBox
## The frame of every panel, card and button: cut like a leaf, two corners nicked and two round,
## with an ink edge, a soft top-to-bottom shade and a thin rim. Use it like any StyleBox.

@export var fill_top := Color("#2C2D23"):
	set(v): fill_top = v; emit_changed()
@export var fill_bottom := Color("#191A13"):
	set(v): fill_bottom = v; emit_changed()
## Off for focus rings, which are drawn over the button.
@export var filled := true:
	set(v): filled = v; emit_changed()
@export var edge := Color("#0E0F0A"):
	set(v): edge = v; emit_changed()
@export_range(0.0, 8.0, 0.5) var edge_width := 3.0:
	set(v): edge_width = v; emit_changed()
@export var rim := Color("#55543C"):
	set(v): rim = v; emit_changed()
@export_range(0.0, 6.0, 0.5) var rim_width := 1.5:
	set(v): rim_width = v; emit_changed()
## Radius of the top right and bottom left corners.
@export_range(0.0, 80.0, 1.0) var leaf := 24.0:
	set(v): leaf = v; emit_changed()
## Size of the nick in the other two corners.
@export_range(0.0, 40.0, 1.0) var nick := 7.0:
	set(v): nick = v; emit_changed()
## A halo in the rim colour, for what is selected.
@export_range(0.0, 1.0, 0.05) var glow := 0.0:
	set(v): glow = v; emit_changed()
@export_range(0.0, 1.0, 0.05) var shadow := 0.35:
	set(v): shadow = v; emit_changed()
## Faint leaf veins across the plate, for large panels.
@export_range(0.0, 0.3, 0.01) var veins := 0.0:
	set(v): veins = v; emit_changed()

const ARC_STEPS := 7


func _draw(item: RID, rect: Rect2) -> void:
	if rect.size.x < 2.0 or rect.size.y < 2.0:
		return
	if filled and shadow > 0.0:
		_fill(item, _outline(Rect2(rect.position + Vector2(0.0, 5.0), rect.size), 0.0), Color(0, 0, 0, shadow))
	if glow > 0.0:
		for i in 3:
			_stroke(item, _outline(rect, -1.0 - 2.5 * i), Color(rim, glow * (0.5 - 0.15 * i)), 3.0)
	if filled:
		if edge_width > 0.0:
			var whole := _outline(rect, 0.0)
			_fill(item, whole, edge)
			_stroke(item, whole, edge, 1.0)
		var inner := _outline(rect, edge_width)
		var colors := PackedColorArray()
		for point in inner:
			colors.append(fill_top.lerp(fill_bottom, clampf((point.y - rect.position.y) / rect.size.y, 0.0, 1.0)))
		RenderingServer.canvas_item_add_polygon(item, inner, colors)
		if veins > 0.0:
			_draw_veins(item, rect)
	if rim_width > 0.0 and rim.a > 0.0:
		_stroke(item, _outline(rect, edge_width + (1.5 if filled else 0.0)), rim, rim_width)


func _get_minimum_size() -> Vector2:
	return Vector2.ZERO


func _draw_veins(item: RID, rect: Rect2) -> void:
	var color := Color(1.0, 0.98, 0.85, veins)
	var from := rect.position + Vector2(edge_width + 4.0, rect.size.y - leaf * 0.5 - 4.0)
	var to := rect.position + Vector2(rect.size.x - leaf * 0.5 - 4.0, edge_width + 4.0)
	RenderingServer.canvas_item_add_line(item, from, to, color, 2.0, true)
	for i in range(1, 6):
		var on := from.lerp(to, i / 6.5)
		RenderingServer.canvas_item_add_line(item, on, Vector2(lerpf(on.x, rect.position.x, 0.55) , lerpf(on.y, rect.position.y, 0.85) + edge_width), color, 1.5, true)
		RenderingServer.canvas_item_add_line(item, on, Vector2(lerpf(on.x, rect.end.x, 0.85) - edge_width, lerpf(on.y, rect.end.y, 0.55)), color, 1.5, true)


func _outline(rect: Rect2, inset: float) -> PackedVector2Array:
	var r := rect.grow(-inset)
	var most := minf(r.size.x, r.size.y) * 0.5
	var round_by := clampf(leaf - inset, 0.0, most)
	var cut := clampf(nick - inset * 0.4, 0.0, most)
	var points := PackedVector2Array([r.position + Vector2(0.0, cut), r.position + Vector2(cut, 0.0)])
	_arc(points, Vector2(r.end.x - round_by, r.position.y + round_by), round_by, -PI * 0.5)
	points.append(Vector2(r.end.x, r.end.y - cut))
	points.append(Vector2(r.end.x - cut, r.end.y))
	_arc(points, Vector2(r.position.x + round_by, r.end.y - round_by), round_by, PI * 0.5)
	return points


func _arc(points: PackedVector2Array, center: Vector2, radius: float, from: float) -> void:
	for i in ARC_STEPS + 1:
		points.append(center + Vector2.from_angle(from + PI * 0.5 * i / ARC_STEPS) * radius)


func _fill(item: RID, points: PackedVector2Array, color: Color) -> void:
	RenderingServer.canvas_item_add_polygon(item, points, PackedColorArray([color]))


func _stroke(item: RID, points: PackedVector2Array, color: Color, width: float) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	RenderingServer.canvas_item_add_polyline(item, closed, PackedColorArray([color]), width, true)
