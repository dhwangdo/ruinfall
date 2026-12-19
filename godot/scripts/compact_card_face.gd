extends Control

const CardUse = preload("res://scripts/card_use.gd")
const FullFace = preload("res://scripts/full_card_face.gd")
const LegendaryArt = preload("res://scripts/legendary_card_art.gd")
const RoleMark = FullFace.RoleMark
const RARE_PRINT = preload("res://assets/cards/frames/rare_small.png")
const BOOKMARK = preload("res://assets/cards/frames/bookmark.png")
const FONT = preload("res://scripts/card_typefaces.gd").CARD_BOLD
const SIZE := Vector2(82, 82)
const RADIUS := 5
const NAME_WIDTH := 70
static var _name_sizes: Dictionary = {}
static var _caps: Dictionary = {}

# The same face is used by the editor, drag copies and the map's direct draw path.
@export var card: Dictionary
@export var title: String
@export var band_color: Color


func _draw() -> void:
	draw_front(self, card, title, band_color)


static func frame_art(data: Dictionary) -> Texture2D:
	if FullFace.is_bookmarked(data):
		return RARE_PRINT
	var arc := RoleMark.arc_for(data)
	return RoleMark.SMALL_FRAMES[arc] if arc != RoleMark.Arc.NONE else LegendaryArt.texture_for(data)


static func draw_front(canvas: CanvasItem, data: Dictionary, caption: String, band: Color, simple := false) -> void:
	var rare := FullFace.is_bookmarked(data)
	var art := frame_art(data)
	var sky: bool = data.get("rarity") == "legendary"
	var inset := FullFace.frame_width(data)
	var inner := Rect2(Vector2.ZERO, SIZE).grow(-inset)
	var radius := RADIUS - inset
	if not sky and not simple:
		var paper := inner.grow(-1) if inset == 0 else inner
		FullFace.RoundedTexture.draw_on(canvas, FullFace.paper_grain(), paper, radius - (1 if inset == 0 else 0))
	if art:
		FullFace.RoundedTexture.draw_on(canvas, art, inner, radius)
	else:
		draw_cap(canvas, Rect2(inset, inset, inner.size.x, 21), band, radius, radius)
	if simple:
		return
	var cost := cost_text(data)
	if not cost.is_empty():
		var arc := RoleMark.arc_for(data)
		var ink := FullFace.RARE_COST_INK if rare else RoleMark.COST_INK
		var center := Vector2(13, 12)
		if arc != RoleMark.Arc.NONE:
			ink = RoleMark.cost_ink(arc)
			center = Vector2(11, 11)
		var pixels := 15 if rare else 16
		if (rare or arc != RoleMark.Arc.NONE) and cost.length() > 1:
			pixels = 12
		_text(canvas, cost, pixels, LegendaryArt.COST if sky else ink, center)
	var color := FullFace.RARE_INK if rare else FullFace.INK
	_text(canvas, caption, name_size(caption), LegendaryArt.TITLE if sky else color, Vector2(41, 41))


static func cost_text(data: Dictionary) -> String:
	if data.get("cost") != null and CardUse.is_playable(data):
		return str(data.cost)
	return ""


static func draw_cap(canvas: CanvasItem, rect: Rect2, color: Color, left: int, right: int) -> void:
	var key := Vector3i(color.to_rgba32(), left, right)
	if not _caps.has(key):
		var cap := StyleBoxFlat.new()
		cap.bg_color = color
		cap.corner_radius_top_left = left
		cap.corner_radius_top_right = right
		_caps[key] = cap
	canvas.draw_style_box(_caps[key], rect)


static func draw_empty_bookmark(canvas: CanvasItem) -> void:
	canvas.draw_texture_rect(BOOKMARK, Rect2(2, 0, 22, 27), false, Color(1, 1, 1, 0.68))


static func _text(canvas: CanvasItem, value: String, pixels: int, ink: Color, center: Vector2) -> void:
	var width := _width(value, pixels)
	var baseline := center.y + (FONT.get_ascent(pixels) - FONT.get_descent(pixels)) * 0.5
	canvas.draw_string(FONT, Vector2(roundf(center.x - width * 0.5), roundf(baseline)), value,
		HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, ink)


static func _width(value: String, pixels: int) -> float:
	return FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x


# Share the fitted title between inventory, drag copies and map drops.
static func name_size(caption: String) -> int:
	if not _name_sizes.has(caption):
		var pixels := 14
		while pixels > 1 and _width(caption, pixels) > NAME_WIDTH:
			pixels -= 1
		_name_sizes[caption] = pixels
	return _name_sizes[caption]
