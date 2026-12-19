extends Control

const MapRules = preload("res://scripts/map_rules.gd")
const MapView = preload("res://scripts/map_view.gd")
const TYPEFACE := preload("res://assets/fonts/MaruBuri-Bold.ttf")
const REGION_NAMES := ["", "낙하지점", "형벌소", "마른 바다", "결정림", "군락", "신들의 무덤", "하늘"]
const GATEWAY := -2
const TIME_ROOM := -3
const GOLD := Color("#ecd6a7")

var location: int
var after_landing := false
var heading := ""
var place := ""
var _lettering := FontVariation.new()
var _shade := GradientTexture2D.new()
var _stars: Array[Dictionary] = []
var _elapsed := 0.0


static func location_at(state: Dictionary) -> int:
	var tile: Vector2i = state.position
	if state.get("in_time_room", false):
		return TIME_ROOM
	if MapRules.is_gateway_tile(state.map, tile):
		return GATEWAY
	return MapRules.region_index_at(tile)


func _init(state: Dictionary) -> void:
	location = location_at(state)
	if location == TIME_ROOM:
		place = "???"
	elif location == GATEWAY:
		place = "관문"
	elif location > 0 and location < REGION_NAMES.size():
		heading = "%d지역" % location
		place = REGION_NAMES[location]


func _ready() -> void:
	name = "LocationTitle"
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 10
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_lettering.base_font = TYPEFACE
	_lettering.spacing_glyph = 5
	_shade.gradient = Gradient.new()
	_shade.gradient.colors = [Color("#060913df"), Color("#06091300")]
	_shade.fill = GradientTexture2D.FILL_RADIAL
	_shade.fill_from = Vector2(0.5, 0.5)
	_shade.fill_to = Vector2(1.0, 0.5)
	if location == 7:
		for y in range(-2, 2):
			for x in range(-6, 6):
				var rect := Rect2(x * 72, y * 72, 72, 72)
				var distance := (rect.get_center() / Vector2(440, 158)).length()
				if distance < 1.0:
					_stars.append({"pos": Vector2i(x + 6, y + 2), "rect": rect, "region": location,
						"dim": 1.0 - smoothstep(0.55, 1.0, distance), "north_ledge": false})
	set_process(not _stars.is_empty())
	modulate.a = 0.0
	var fade := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if after_landing and location == 1:
		fade.tween_interval(0.8)
	fade.tween_property(self, "modulate:a", 1.0, 1.2)
	fade.tween_interval(2.0)
	fade.tween_property(self, "modulate:a", 0.0, 1.0)
	fade.tween_callback(queue_free)


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()


func _draw() -> void:
	var center := (size * Vector2(0.5, 0.30)).round()
	if not _stars.is_empty():
		draw_set_transform(center)
		MapView.draw_stars(self, _stars, _elapsed)
		draw_set_transform(Vector2.ZERO)
	var extent := Vector2(340, 123) if not heading.is_empty() else Vector2(230, 89)
	draw_texture_rect(_shade, Rect2(center - extent, extent * 2), false)
	if not heading.is_empty():
		var row := center - Vector2(0, 35)
		_draw_text(TYPEFACE, heading, row, 22, GOLD)
		for side in [-1, 1]:
			var tip := row + Vector2(side * 46, 0)
			draw_line(tip, tip + Vector2(side * 68, 0), Color(GOLD, 0.7), 1.0, true)
			draw_colored_polygon([tip + Vector2.UP * 3, tip + Vector2.RIGHT * 4,
				tip + Vector2.DOWN * 3, tip + Vector2.LEFT * 4], GOLD)
		center.y += 16
	_draw_text(_lettering, place, center, 52, Color("#fff7e4"))


func _draw_text(font: Font, caption: String, center: Vector2, pixels: int, ink: Color) -> void:
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
	var baseline := (font.get_ascent(pixels) - font.get_descent(pixels)) * 0.5
	var origin := (center + Vector2(-width * 0.5, baseline)).round()
	draw_string_outline(font, origin, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, 5, Color("#080911cc"))
	draw_string(font, origin, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, ink)
