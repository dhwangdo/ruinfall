extends Control

const CardUse = preload("res://scripts/card_use.gd")
const FullFace = preload("res://scripts/full_card_face.gd")
const LegendaryArt = preload("res://scripts/legendary_card_art.gd")
const RoleMark = FullFace.RoleMark
const FONT = preload("res://scripts/card_typefaces.gd").CARD_BOLD
const SIZE := Vector2(82, 82)
const RADIUS := 5
const NAME_WIDTH := 73
static var _name_sizes: Dictionary = {}
static var _caps: Dictionary = {}
static var _trim: StyleBoxFlat

# The same face is used by the editor, drag copies and the map's direct draw path.
@export var card: Dictionary
@export var title: String
@export var band_color: Color


func _draw() -> void:
	draw_front(self, card, title, band_color)


static func draw_front(canvas: CanvasItem, data: Dictionary, caption: String, band: Color, simple := false) -> void:
	var rare := FullFace.is_bookmarked(data)
	var common := RoleMark.uses_tile(data)
	var sky := LegendaryArt.texture_for(data)
	var inset := FullFace.frame_width(data)
	var inner := Rect2(Vector2.ZERO, SIZE).grow(-inset)
	var radius := RADIUS - inset
	if sky:
		FullFace.RoundedTexture.draw_on(canvas, sky, inner, radius)
	elif not simple:
		FullFace.RoundedTexture.draw_on(canvas, FullFace.paper_grain(), inner, radius)
	if rare:
		_draw_bookmark(canvas, inner, radius)
	elif common:
		var role := CardUse.role(data) if RoleMark.shows_on(data) else -1
		if role >= 0:
			draw_cap(canvas, Rect2(inset, inset, inner.size.x, 21), Color("#ebe6d9"), radius, radius)
		var overlap := 1 if role < 0 else 0
		draw_cap(canvas, Rect2(inset - overlap, inset - overlap, 22 + overlap, 21 + overlap),
			RoleMark.COST_COLORS[role] if role >= 0 else band, radius + overlap, 0)
		canvas.draw_rect(Rect2(inset + 22, 22, inner.size.x - 22, 2), RoleMark.COLORS[role] if role >= 0 else band)
	elif not sky:
		draw_cap(canvas, Rect2(inset, inset, inner.size.x, 21), band, radius, radius)
	if simple:
		return
	var cost := cost_text(data)
	if not cost.is_empty():
		var ink := FullFace.RARE_COST_INK if rare else RoleMark.COST_INK
		var center := Vector2(14, 13) if common else Vector2(13, 12)
		_text(canvas, cost, 15 if rare else 16, LegendaryArt.COST if sky else ink,
			Vector2(15, 12) if rare else center)
	var color := FullFace.RARE_INK if rare else FullFace.INK
	_text(canvas, caption, name_size(caption), LegendaryArt.TITLE if sky else color, Vector2(41, 41))


static func cost_text(data: Dictionary) -> String:
	if data.has("cost") and CardUse.is_playable(data):
		return str(data.cost)
	return "–" if FullFace.is_bookmarked(data) or RoleMark.uses_tile(data) else ""


static func draw_cap(canvas: CanvasItem, rect: Rect2, color: Color, left: int, right: int) -> void:
	var key := Vector3i(color.to_rgba32(), left, right)
	if not _caps.has(key):
		var cap := StyleBoxFlat.new()
		cap.bg_color = color
		cap.corner_radius_top_left = left
		cap.corner_radius_top_right = right
		_caps[key] = cap
	canvas.draw_style_box(_caps[key], rect)


static func _draw_bookmark(canvas: CanvasItem, inner: Rect2, radius: int) -> void:
	if not _trim:
		_trim = StyleBoxFlat.new()
		_trim.draw_center = false
		_trim.border_color = FullFace.GILT
		_trim.set_border_width_all(1)
		_trim.set_corner_radius_all(radius)
	draw_cap(canvas, Rect2(inner.position, Vector2(inner.size.x, 21)), FullFace.RARE_BAND, radius, radius)
	canvas.draw_rect(Rect2(inner.position.x, 21, inner.size.x, 2), FullFace.GILT)
	canvas.draw_style_box(_trim, inner)
	canvas.draw_texture_rect(FullFace.bookmark_texture(true), Rect2(3, 1, 23.52, 28), false)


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
