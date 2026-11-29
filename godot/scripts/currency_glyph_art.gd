extends RefCounted
class_name PortCurrencyGlyphArt

## C1 (방공전 / 고대 엽전) currency hieroglyph matching PortPadlockGlyphArt & PortGateGlyphArt.

static var _popup_font: Font = null


static func _draw_round_segment(canvas: CanvasItem, p1: Vector2, p2: Vector2, width: float, color: Color) -> void:
	canvas.draw_line(p1, p2, color, width, true)
	var r := width * 0.5
	canvas.draw_circle(p1, r, color)
	canvas.draw_circle(p2, r, color)


static func _draw_c1_pass(canvas: CanvasItem, rect: Rect2, color: Color, extra_width: float) -> void:
	var side := minf(rect.size.x, rect.size.y)
	if side <= 2.0:
		return
	var u := side / 132.0
	var center := rect.get_center()
	var outer_stroke := maxf(1.8, 12.0 * u) + extra_width
	var inner_stroke := maxf(1.4, 9.5 * u) + extra_width

	# Outer coin ring (fills bounding box cleanly for inline legibility)
	var rad := 54.0 * u
	var ring_pts := PackedVector2Array()
	var segs := 36
	for i in range(segs + 1):
		var a := TAU * float(i) / float(segs)
		ring_pts.append(center + Vector2(cos(a), sin(a)) * rad)
	canvas.draw_polyline(ring_pts, color, outer_stroke, true)

	# Inner square hole (방공전)
	var half := 20.5 * u
	var tl := center + Vector2(-half, -half)
	var tr := center + Vector2(half, -half)
	var br := center + Vector2(half, half)
	var bl := center + Vector2(-half, half)
	_draw_round_segment(canvas, tl, tr, inner_stroke, color)
	_draw_round_segment(canvas, tr, br, inner_stroke, color)
	_draw_round_segment(canvas, br, bl, inner_stroke, color)
	_draw_round_segment(canvas, bl, tl, inner_stroke, color)


static func draw(canvas: CanvasItem, rect: Rect2, color: Color) -> void:
	_draw_c1_pass(canvas, rect, color, 0.0)


static func draw_outlined(canvas: CanvasItem, rect: Rect2, fill_color: Color, outline_color: Color, outline_px: float = 2.2) -> void:
	if outline_px > 0.0 and outline_color.a > 0.01:
		_draw_c1_pass(canvas, rect, outline_color, outline_px * 2.0)
	_draw_c1_pass(canvas, rect, fill_color, 0.0)


static func make_control(icon_size: float, color: Color = Color("#f2cf69")) -> Control:
	var wrap := CenterContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var glyph := Control.new()
	glyph.custom_minimum_size = Vector2(icon_size, icon_size)
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.draw.connect(func() -> void:
		draw(glyph, Rect2(Vector2.ZERO, glyph.size), color)
	)
	wrap.add_child(glyph)
	return wrap


static func _get_popup_font() -> Font:
	if _popup_font == null:
		var fv := FontVariation.new()
		fv.base_font = preload("res://assets/fonts/PretendardVariable.woff2")
		fv.variation_opentype = {
			TextServerManager.get_primary_interface().name_to_tag("wght"): 800.0
		}
		_popup_font = fv
	return _popup_font


## Draws a crisp, uniformly black-outlined gold pickup popup (+54 [C1]) using game typography (no drop shadow).
static func draw_pickup_popup(canvas: CanvasItem, center_x: float, bottom_y: float, amount: int, alpha: float) -> void:
	var font := _get_popup_font()
	var font_size := 20
	var text := "+%d" % amount
	var text_sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var icon_size := 21.0
	var gap := 4.0
	var total_w := text_sz.x + gap + icon_size
	var start_x := center_x - total_w * 0.5
	var ascent := font.get_ascent(font_size)
	var descent := font.get_descent(font_size)
	var text_h := ascent + descent
	var baseline_y := bottom_y - descent
	var text_pos := Vector2(start_x, baseline_y)

	var outline_col := Color(0.0, 0.0, 0.0, alpha)
	var fill_col := Color("#ffd95c", alpha)

	# Uniform concentric 16-direction black border directly around every glyph (no drop shadow).
	var r_outer := 2.4
	var r_inner := 1.2
	for i in range(16):
		var a := TAU * float(i) / 16.0
		canvas.draw_string(font, text_pos + Vector2(cos(a), sin(a)) * r_outer, text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline_col)
	for i in range(8):
		var a := TAU * float(i) / 8.0
		canvas.draw_string(font, text_pos + Vector2(cos(a), sin(a)) * r_inner, text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline_col)
	canvas.draw_string(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, fill_col)

	# Matching vector C1 coin with the exact same uniform concentric black outline.
	var icon_center_y := baseline_y - text_h * 0.36
	var icon_rect := Rect2(
		Vector2(start_x + text_sz.x + gap, icon_center_y - icon_size * 0.5),
		Vector2(icon_size, icon_size)
	)
	draw_outlined(canvas, icon_rect, fill_col, outline_col, 2.2)
