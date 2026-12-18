extends PanelContainer


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", _frame(Color("#18302e"), Color("#907749"), 5))


static func _frame(fill: Color, line: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.border_color = line
	return style


func _draw() -> void:
	draw_style_box(_frame(Color.TRANSPARENT, Color("#5b6452"), 3), Rect2(Vector2.ZERO, size).grow(-4))
	var brass := Color("#bf9c63")
	for y in [15.0, roundf(size.y * 0.5), size.y - 15.0]:
		var center := Vector2(size.x * 0.5, y)
		for side in [-1, 1]:
			draw_line(center + Vector2(side * 9, 0), center + Vector2(side * 49, 0),
				Color(brass, 0.44), 1.0, true)
		var points := PackedVector2Array([center + Vector2.UP * 3, center + Vector2.RIGHT * 3,
			center + Vector2.DOWN * 3, center + Vector2.LEFT * 3, center + Vector2.UP * 3])
		draw_polyline(points, brass, 1.4, true)
