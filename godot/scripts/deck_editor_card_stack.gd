extends Control

const Face = preload("res://scripts/compact_card_face.gd")

# Decorative backs only: the foreground card keeps its existing input rectangle.
@export var layers := 0
@export var frame: StyleBoxFlat
@export var band_color := Color.TRANSPARENT


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	if frame == null:
		return
	var inset := frame.border_width_left
	for layer in range(layers, 0, -1):
		var left := -7.0 * layer
		draw_style_box(frame, Rect2(Vector2(left, 0), size))
		# Extend under the next rounded corner so the paper doesn't peek through.
		Face.draw_cap(self, Rect2(left + inset, inset, 7, 24 - inset), band_color, frame.corner_radius_top_left - inset, 0)
