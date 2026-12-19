extends PanelContainer

const RoundedTexture = preload("res://scripts/rounded_texture.gd")
const BLUE = preload("res://assets/cards/frames/back_blue.png")
const PLUM = preload("res://assets/cards/frames/back_plum.png")
const RADIUS := 7

# Drag previews duplicate the selected artwork.
@export var art: Texture2D


func _init(card: Dictionary = {}) -> void:
	art = PLUM if card.get("rarity") in ["rare", "legendary"] else BLUE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#341e30") if art == PLUM else Color("#1b2331")
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(RADIUS)
	frame.border_color = Color("#d7ad78") if art == PLUM else Color("#c5bba5")
	add_theme_stylebox_override("panel", frame)


func _draw() -> void:
	RoundedTexture.draw_on(self, art, Rect2(Vector2.ZERO, size).grow(-1), RADIUS - 1)
