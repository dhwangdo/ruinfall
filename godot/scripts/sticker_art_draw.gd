extends RefCounted

const CardStickers = preload("res://scripts/stickers.gd")

static var _linear_sticker_textures: Dictionary = {}

const CARD_ART_ADJUSTMENT := {
	"bookmark": Vector2(1.24, -10.0),
	"moonstone": Vector2(1.14, 0.0),
	"clockwork": Vector2(1.1, 0.0),
	"kite": Vector2(1.1, 3.0),
	"anchor": Vector2(1.0, 12.0),
	"glowDinosaur": Vector2(0.94, -5.0),
	"bluebird": Vector2(0.94, -10.0),
	"hook": Vector2(0.98, -2.0),
	"parachute": Vector2(1.05, 10.0),
	"comet": Vector2(0.9, 10.0),
}

const MAP_ART_TRANSLATION := {
	"bookmark": Vector2(-3.6, -1.4),
	"moonstone": Vector2(-7.2, -0.9),
	"clockwork": Vector2(-3.9, -0.7),
	"kite": Vector2(3.1, -1.8),
	"anchor": Vector2(-2.8, -1.6),
	"glowDinosaur": Vector2(-0.8, 1.7),
	"bluebird": Vector2(2.5, 1.2),
	"hook": Vector2(7.4, 1.6),
	"parachute": Vector2(0.7, 3.2),
	"comet": Vector2(-3.2, 1.7),
}


# Exact non-transparent bounds (+3px safe pad) in sticker-atlas.png (1983x793),
# avoiding the uniform 5x2 grid clipping comet/anchor/parachute left edges & glowDinosaur right edge.
const TIGHT_ATLAS_RECTS := {
	"bookmark": Rect2(126, 48, 232, 311),
	"moonstone": Rect2(468, 36, 302, 332),
	"clockwork": Rect2(847, 42, 315, 318),
	"kite": Rect2(1235, 23, 264, 364),
	"anchor": Rect2(1569, 25, 348, 362),
	"glowDinosaur": Rect2(45, 428, 365, 320),
	"bluebird": Rect2(457, 427, 340, 325),
	"hook": Rect2(831, 419, 278, 342),
	"parachute": Rect2(1179, 416, 336, 344),
	"comet": Rect2(1569, 448, 355, 298),
}


static func draw_map_sticker(canvas: CanvasItem, sticker_id: String, slot_rect: Rect2) -> void:
	var info: Dictionary = CardStickers.STICKERS.get(sticker_id, {})
	if info.is_empty() or slot_rect.size.x <= 0.0 or slot_rect.size.y <= 0.0:
		return
	var atlas := linear_sticker_texture(sticker_id)
	if atlas == null or atlas.diffuse_texture == null:
		return
	var source_rect: Rect2 = TIGHT_ATLAS_RECTS.get(sticker_id, atlas_cell_rect(sticker_id))
	if source_rect.size.x <= 0.0 or source_rect.size.y <= 0.0:
		return
	# Aspect-preserving optical centering inside slot_rect with zero clipping.
	var max_side := minf(slot_rect.size.x, slot_rect.size.y)
	var scale_fit := minf(max_side / source_rect.size.x, max_side / source_rect.size.y)
	var draw_size := source_rect.size * scale_fit
	var draw_origin := slot_rect.get_center() - draw_size * 0.5
	canvas.draw_texture_rect_region(atlas, Rect2(draw_origin, draw_size), source_rect, Color.WHITE, false, true)


static func atlas_cell_rect(sticker_id: String) -> Rect2:
	var info: Dictionary = CardStickers.STICKERS.get(sticker_id, {})
	if info.is_empty():
		return Rect2()
	if info.has("texture"):
		return Rect2(Vector2.ZERO, info["texture"].get_size())
	var texture := load(CardStickers.STICKER_ATLAS_PATH) as Texture2D
	if texture == null:
		return Rect2()
	var cell: Vector2i = info["cell"]
	var tex_w := float(texture.get_width())
	var cell_size := Vector2(tex_w / 5.0, float(texture.get_height()) / 2.0)
	var origin := Vector2(cell) * cell_size
	if TIGHT_ATLAS_RECTS.has(sticker_id):
		var tight: Rect2 = TIGHT_ATLAS_RECTS[sticker_id]
		if tight.position.x < origin.x:
			origin.x = maxf(0.0, tight.position.x - 4.0)
		elif tight.end.x > origin.x + cell_size.x:
			origin.x = minf(tex_w - cell_size.x, tight.end.x - cell_size.x + 4.0)
	return Rect2(origin, cell_size)


static func linear_sticker_texture(sticker_id: String) -> CanvasTexture:
	if _linear_sticker_textures.has(sticker_id):
		return _linear_sticker_textures[sticker_id] as CanvasTexture
	var info: Dictionary = CardStickers.STICKERS.get(sticker_id, {})
	var atlas: Texture2D = info.get("texture")
	if atlas == null:
		atlas = load(CardStickers.STICKER_ATLAS_PATH) as Texture2D
	var region_rect := atlas_cell_rect(sticker_id)
	if atlas == null or region_rect.size.x <= 0.0 or region_rect.size.y <= 0.0:
		return null
	var texture := CanvasTexture.new()
	texture.diffuse_texture = atlas
	texture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	texture.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	_linear_sticker_textures[sticker_id] = texture
	return texture
