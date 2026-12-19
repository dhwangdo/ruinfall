extends Control

const Face = preload("res://scripts/compact_card_face.gd")

# Decorative backs only: the foreground card keeps its existing input rectangle.
@export var layers := 0
@export var frame: StyleBoxFlat
@export var print_art: Texture2D
@export var band_color := Color.TRANSPARENT


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	if frame == null:
		return
	var inset := frame.border_width_left
	# Separate stacked cost tiles from matching frames without changing the front card.
	var cap_color := band_color
	if band_color == frame.border_color:
		cap_color = band_color.lerp(frame.bg_color, 0.38)
	for layer in range(layers, 0, -1):
		var left := -7.0 * layer
		draw_style_box(frame, Rect2(Vector2(left, 0), size))
		if print_art:
			Face.FullFace.RoundedTexture.draw_on(self, print_art, Rect2(Vector2(left, 0), size), Face.RADIUS)
			continue
		# Extend under the next rounded corner so the paper doesn't peek through.
		Face.draw_cap(self, Rect2(left + inset, inset, 7, 24 - inset),
			cap_color, frame.corner_radius_top_left - inset, 0)
