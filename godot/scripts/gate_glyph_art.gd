extends RefCounted
class_name PortGateGlyphArt


static func _draw_round_segment(canvas: CanvasItem, p1: Vector2, p2: Vector2, width: float, color: Color) -> void:
	canvas.draw_line(p1, p2, color, width, true)
	var r := width * 0.5
	canvas.draw_circle(p1, r, color)
	canvas.draw_circle(p2, r, color)


static func _draw_round_polyline(canvas: CanvasItem, pts: PackedVector2Array, width: float, color: Color) -> void:
	for i in range(pts.size() - 1):
		_draw_round_segment(canvas, pts[i], pts[i + 1], width, color)


## G4 sacred temple gate hieroglyph matching PortPadlockGlyphArt's monoline aesthetic.
static func draw(canvas: CanvasItem, rect: Rect2, color: Color) -> void:
	var side := minf(rect.size.x, rect.size.y)
	if side <= 2.0:
		return
	var u := side / 132.0
	var cx := rect.get_center().x
	var cy := rect.get_center().y
	var stroke := maxf(1.8, 8.5 * u)
	var tie_stroke := maxf(1.6, 7.2 * u)

	var y1 := cy - 34.0 * u
	var y2 := cy - 10.0 * u
	var bot_y := cy + 44.0 * u
	var pw := 28.0 * u

	# Top wide lintel with subtle upturned eaves
	var top_beam := PackedVector2Array([
		Vector2(cx - 48.0 * u, y1 - 5.0 * u),
		Vector2(cx - 32.0 * u, y1),
		Vector2(cx + 32.0 * u, y1),
		Vector2(cx + 48.0 * u, y1 - 5.0 * u),
	])
	_draw_round_polyline(canvas, top_beam, stroke, color)

	# Secondary tie beam
	_draw_round_segment(canvas, Vector2(cx - 38.0 * u, y2), Vector2(cx + 38.0 * u, y2), tie_stroke, color)

	# Left & right pillars
	_draw_round_segment(canvas, Vector2(cx - pw, y1), Vector2(cx - pw, bot_y), stroke, color)
	_draw_round_segment(canvas, Vector2(cx + pw, y1), Vector2(cx + pw, bot_y), stroke, color)

	# Centered vertical seal stroke inside the gateway
	_draw_round_segment(canvas, Vector2(cx, cy + 5.0 * u), Vector2(cx, cy + 28.0 * u), tie_stroke, color)
