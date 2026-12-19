extends Control

const Quantity = preload("res://scripts/card_quantity.gd")
const CompactFace = preload("res://scripts/compact_card_face.gd")
const InsetShader = preload("res://shaders/deck_slot_inset.gdshader")
const SLOT_SIZE := Vector2(82.0, 82.0)
const DIVIDER_SIZE := Vector2(7.0, 82.0)

var slot_kind: String = "normal"
var count := 1


func configure(kind: String, amount := 1) -> void:
	count = amount
	slot_kind = kind
	custom_minimum_size = DIVIDER_SIZE if slot_kind == "divider" else SLOT_SIZE
	if slot_kind == "divider":
		material = null
	else:
		var inset := ShaderMaterial.new()
		inset.shader = InsetShader
		inset.set_shader_parameter("slot_size", SLOT_SIZE)
		inset.set_shader_parameter("inventory", kind == "inventory")
		material = inset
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
	var fill := Color("#1d1620") if rare else (Color("#1a1a1a") if inventory else Color("#191612"))
	draw_rect(Rect2(Vector2.ZERO, size), fill)
	if rare:
		CompactFace.draw_empty_bookmark(self)
	elif slot_kind == "normal":
		Quantity.draw_count(self, size * 0.5, count, 18, Color("#bdb4a5"))
