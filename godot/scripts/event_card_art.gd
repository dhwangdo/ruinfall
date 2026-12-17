extends Control

const BAND := Color("#172f50")
const FRAME := Color("#315474")
const PAPER := Color("#dde6eb")
const INK := Color("#254a6e", 0.235)
const HEADER_HEIGHT := preload("res://scripts/card_visual_scale.gd").HEADER_HEIGHT

# Visual classification only. Existing saves and deck rules keep their original rarity.
const ILLUSTRATIONS := {
	"gate_key": preload("res://assets/cards/event/gate_key.svg"),
	"god_heart": preload("res://assets/cards/event/god_heart.svg"),
	"true_discard": preload("res://assets/cards/event/true_discard.svg"),
	"egg": preload("res://assets/cards/event/egg.svg"),
	"hunting_journal": preload("res://assets/cards/event/hunting_journal.svg"),
	"play_script": preload("res://assets/cards/event/play_script.svg"),
	"genius_invention": preload("res://assets/cards/event/genius_invention.svg"),
	"smuggle": preload("res://assets/cards/event/smuggle.svg"),
	"kaleidoscope": preload("res://assets/cards/event/kaleidoscope.svg"),
}

@export var illustration: Texture2D


static func applies_to(card: Dictionary) -> bool:
	return ILLUSTRATIONS.has(card.get("effect", ""))


func _init(card: Dictionary = {}) -> void:
	illustration = ILLUSTRATIONS.get(card.get("effect", ""))
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _draw() -> void:
	if illustration and size.y > HEADER_HEIGHT:
		var area := Rect2(0, HEADER_HEIGHT, size.x, size.y - HEADER_HEIGHT)
		draw_texture_rect(illustration, area, false, INK)
