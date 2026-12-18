extends Control

const Quantity = preload("res://scripts/card_quantity.gd")
const FullFace = preload("res://scripts/full_card_face.gd")
const SLOT_SIZE := Vector2(82.0, 82.0)
const DIVIDER_SIZE := Vector2(7.0, 82.0)

var slot_kind: String = "normal"
var count := 1


func configure(kind: String, amount := 1) -> void:
	count = amount
	slot_kind = kind
	custom_minimum_size = DIVIDER_SIZE if slot_kind == "divider" else SLOT_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	if slot_kind == "divider":
		draw_rect(Rect2(3, 14, 1, 54), Color("#a68750"))
		return
	var rare := slot_kind == "rare"
	var inventory := slot_kind == "inventory"
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(5)
	if not rare:
		style.bg_color = Color("#484848") if inventory else Color("#463e31")
		draw_style_box(style, Rect2(Vector2.DOWN, size))
	style.bg_color = Color("#241d25") if rare else (Color("#191919") if inventory else Color("#151411"))
	style.border_color = Color("#967747") if rare else Color("#090c0ab0")
	style.set_border_width_all(1)
	draw_style_box(style, Rect2(Vector2.ZERO, size))
	draw_rect(Rect2(4, 1, size.x - 8, 2), Color("#00000031"))
	if rare:
		draw_texture_rect(FullFace.bookmark_texture(true), Rect2(3, 0, 23.52, 28), false, Color(1, 1, 1, 0.68))
	elif slot_kind == "normal":
		Quantity.draw_count(self, size * 0.5, count, 18, Color("#bdb4a5"))
