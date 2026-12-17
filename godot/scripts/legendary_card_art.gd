extends RefCounted

const PAPER := Color("#10162e")
const FRAME := Color("#e8b649")
const TITLE := Color("#ffda83")
const TEXT := Color("#fff2d5")
const SKIES := {
	"leo": preload("res://assets/cards/legendary/leo.png"),
	"horologium": preload("res://assets/cards/legendary/horologium.png"),
	"phoenix": preload("res://assets/cards/legendary/phoenix.png"),
	"taurus": preload("res://assets/cards/legendary/taurus.png"),
	"virgo": preload("res://assets/cards/legendary/virgo.png"),
	"eridanus": preload("res://assets/cards/legendary/eridanus.png"),
	"crux": preload("res://assets/cards/legendary/crux.png"),
	"vela": preload("res://assets/cards/legendary/vela.png"),
}


static func texture_for(card: Dictionary) -> Texture2D:
	if card.get("rarity", "") != "legendary":
		return null
	return SKIES.get(card.get("effect", ""), SKIES["eridanus"])


# Keep the normal layout and let Godot duplicate the texture with drag previews.
static func background(sky: Texture2D, compact := false) -> TextureRect:
	var layer := TextureRect.new()
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if compact else CanvasItem.TEXTURE_FILTER_LINEAR
	layer.texture = sky
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return layer
