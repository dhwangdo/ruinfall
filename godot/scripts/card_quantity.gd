extends Control

const FONT = preload("res://scripts/card_typefaces.gd").CARD_BOLD

@export var count := 0
var text: String:
	get: return "×%d" % count


func set_stack_count(value: int, corner: Vector2) -> void:
	count = value
	visible = count > 1
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	accessibility_name = text
	var width := FONT.get_string_size(str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, _pixels()).x
	size = Vector2(ceilf(width) + 21, 19)
	position = corner - size
	queue_redraw()


func _pixels() -> int:
	return 14 if count < 100 else 12


func _draw() -> void:
	var badge := StyleBoxFlat.new()
	badge.bg_color = Color("#302d2a")
	badge.set_corner_radius_all(2)
	draw_style_box(badge, Rect2(Vector2.ZERO, size))
	draw_count(self, size * 0.5, count, _pixels(), Color("#fff2d6"))


static func draw_count(canvas: CanvasItem, center: Vector2, amount: int, pixels: int, color: Color) -> void:
	var digits := str(amount)
	var width := FONT.get_string_size(digits, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
	# Draw the multiplication sign at digit height even when the font uses a small glyph.
	var half := roundf(pixels * 0.28)
	var gap := 3.0
	var mark := center - Vector2((width + gap) * 0.5, 0)
	for slope in [-1, 1]:
		var diagonal := Vector2(half, half * slope)
		canvas.draw_line(mark - diagonal, mark + diagonal, color, pixels * 0.115, true)
	var baseline := center.y + (FONT.get_ascent(pixels) - FONT.get_descent(pixels)) * 0.5
	canvas.draw_string(FONT, Vector2(roundf(mark.x + half + gap), roundf(baseline)),
		digits, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)
