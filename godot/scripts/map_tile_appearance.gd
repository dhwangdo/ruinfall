extends RefCounted
class_name PortMapTileAppearance

const StickerServices = preload("res://scripts/sticker_services.gd")
const CardStickers = preload("res://scripts/stickers.gd")
const StickerArtDraw = preload("res://scripts/sticker_art_draw.gd")
const DeckIconArt = preload("res://scripts/deck_icon_art.gd")
const PadlockGlyphArt = preload("res://scripts/padlock_glyph_art.gd")
const VICTORY_GOLD := Color("#edbc57")
const VICTORY_DIM := Color("#858598")
const ALTAR_TEXTURE = preload("res://assets/terrain/dcss/kikubaaqudgha.png")
const TRANSMUTER_TEXTURE = preload("res://assets/terrain/dcss/ru.png")
const PORTAL_TEXTURE = preload("res://assets/terrain/dcss/zig_portal.png")
const HEAL_TEXTURE = preload("res://assets/terrain/dcss/sparkling_fountain2.png")
const WAYFINDER_TEXTURE = preload("res://assets/terrain/dcss/hepliaklqana.png")
const DEMOLITION_SITE_TEXTURE = preload("res://assets/terrain/dcss/makhleb_flame1.png")
const TIME_ROOM_GATE_TEXTURE = preload("res://assets/terrain/dcss/cheibriados.png")
const CHOICE_ROOM_TEXTURE = preload("res://assets/terrain/dcss/elyvilon.png")
const LEAP_OF_FAITH_TEXTURE = preload("res://assets/terrain/dcss/xom.png")
const LEAP_OF_FAITH_FACES: Array[Texture2D] = [
	preload("res://assets/terrain/dcss/xom0.png"),
	preload("res://assets/terrain/dcss/xom1.png"),
	LEAP_OF_FAITH_TEXTURE,
	preload("res://assets/terrain/dcss/xom3.png"),
	preload("res://assets/terrain/dcss/xom4.png"),
	preload("res://assets/terrain/dcss/xom5.png"),
	preload("res://assets/terrain/dcss/xom6.png"),
	preload("res://assets/terrain/dcss/xom7.png"),
]
const LEAP_OF_FAITH_PEDESTAL := Rect2i(0, 24, 32, 8)
const GATE_TEXTURE = preload("res://assets/terrain/dcss/runed_door.png")
const HeartStatueArt = preload("res://scripts/heart_statue_art.gd")
const ROOM_TEXTURES := {
	"heartStatue": HeartStatueArt.STATUE,
	"appearanceMirror": preload("res://assets/terrain/appearance_mirror.png"),
	"stickerAltar": ALTAR_TEXTURE,
	"cardTransmuter": TRANSMUTER_TEXTURE,
	"portal": PORTAL_TEXTURE,
	"safePortal": PORTAL_TEXTURE,
	"timeReturnPortal": PORTAL_TEXTURE,
	"heal": HEAL_TEXTURE,
	"bossWell": preload("res://assets/terrain/dcss/blue_fountain.png"),
	"wayfinder": WAYFINDER_TEXTURE,
	"demolitionSite": DEMOLITION_SITE_TEXTURE,
	"leapOfFaith": LEAP_OF_FAITH_TEXTURE,
	"timeRoomGate": TIME_ROOM_GATE_TEXTURE,
	"choiceRoomEntrance": CHOICE_ROOM_TEXTURE,
}

const ROOM_BADGES := {
	"extractionShrine": "추출의 성소",
	"recoveryShrine": "회복의 성소",
	"vitalityShrine": "건강의 성소",
	"mindEyeShrine": "심안의 성소",
	"transformShrine": "변환의 성소",
	"treasureChest": "보물 상자",
	"stickerAltar": "제단",
	"tinkerer": "땜장이",
	"cardTransmuter": "변환기",
	"wayfinder": "길잡이",
	"demolitionSite": "파괴소",
	"leapOfFaith": "신뢰의 도약",
	"timeRoomGate": "시간의 방 관문",
	"choiceRoomEntrance": "25택 1의 방",
	"boss": "보스",
	"blessing": "축복",
	"portal": "포탈",
	"safePortal": "포탈",
	"timeReturnPortal": "포탈",
	"heal": "회복",
}

const REGION_FLOOR_COLORS := [
	Color("#b8b8b8"),
	Color("#b8b5a3"),
	Color("#827a73"),
	Color("#7c6848"),
	Color("#3d727c"),
	Color("#775347"),
	Color("#625275"),
	Color("#060709"),
]

const MINIMAP_BACKGROUND := Color("#050608")
const MINIMAP_FLOOR := Color("#637065")
const MINIMAP_WALL := Color("#aeb5b2")
const MINIMAP_CHASM := Color("#161d24")
const MINIMAP_VAULT := Color("#ffad42")
const MINIMAP_PORTAL := Color("#c43cff")
const MINIMAP_RECOVERY := Color("#4ff58b")
const MINIMAP_BLESSING := Color("#ffe65a")
const MINIMAP_ITEM := Color("#40b8e8")
const MINIMAP_ENEMY := Color("#e84545")
const MINIMAP_REMEMBERED_ENEMY := Color("#8a3535")
const MINIMAP_SPECIAL := Color("#2ec9db")
const MINIMAP_GATE := Color("#e5a83b")

const GOLD_PILE_SHAPES := [
	{"stacks": [{"x": 14.0, "base": 26.0, "coins": 2}], "loose": [{"x": 25.0, "y": 29.0, "angle": -18.0}, {"x": 32.0, "y": 25.0, "angle": 25.0}], "offset_y": -5.0},
	{"stacks": [{"x": 12.0, "base": 31.0, "coins": 3}, {"x": 26.0, "base": 28.0, "coins": 5}], "loose": [{"x": 33.0, "y": 34.0, "angle": -12.0}, {"x": 18.0, "y": 36.0, "angle": 12.0}], "offset_y": -1.0},
	{"stacks": [{"x": 8.0, "base": 32.0, "coins": 4}, {"x": 21.0, "base": 32.0, "coins": 7}, {"x": 34.0, "base": 34.0, "coins": 4}], "loose": [{"x": 20.0, "y": 38.0, "angle": -8.0}, {"x": 30.0, "y": 39.0, "angle": 8.0}]},
	{"stacks": [{"x": 9.0, "base": 34.0, "coins": 6}, {"x": 22.0, "base": 32.0, "coins": 8}, {"x": 35.0, "base": 35.0, "coins": 5}, {"x": 20.0, "base": 39.0, "coins": 3}], "loose": [{"x": 31.0, "y": 40.0, "angle": -10.0}]},
	{"stacks": [{"x": 7.0, "base": 34.0, "coins": 7}, {"x": 18.0, "base": 32.0, "coins": 8}, {"x": 31.0, "base": 33.0, "coins": 8}, {"x": 37.0, "base": 38.0, "coins": 5}, {"x": 21.0, "base": 40.0, "coins": 4}], "loose": [{"x": 9.0, "y": 40.0, "angle": -12.0}]},
]


static func full_map_fill(position: Vector2i, room_type: String, region_index: int) -> Color:
	match room_type:
		"rock":
			return Color("#050608")
		"chasm":
			return Color("#121820")
		"safeArea":
			return Color("#0d0e10")
		"safeEntry", "empty":
			return _region_tile_color(position, _region_floor_color(region_index))
		"boss":
			return _region_floor_color(region_index).darkened(0.06)
		_:
			# Special terrains sit on a clean monochrome stone pedestal instead of flat colored squares.
			return _region_floor_color(region_index).darkened(0.04)


static func full_map_edge(room_type: String) -> Color:
	match room_type:
		"rock":
			return Color("#0a0b0d")
		"safeArea":
			return Color("#2c2e34")
		"boss":
			return Color("#3a3c42")
		"empty", "safeEntry":
			return Color("#b5b3ac")
	return Color("#5b5d63")


static func _region_floor_color(region_index: int) -> Color:
	var index := region_index if region_index >= 0 and region_index < REGION_FLOOR_COLORS.size() else 0
	return REGION_FLOOR_COLORS[index]


static func draw_altar(canvas: CanvasItem, rect: Rect2) -> void:
	draw_room_art(canvas, rect, "stickerAltar")


static var _room_used_rect_cache: Dictionary = {}
static var _leap_altar_gray_faces: Dictionary = {}


static func room_art_texture(room_type: String, leap_of_faith_face: int = -1) -> Texture2D:
	if room_type != "leapOfFaith":
		return ROOM_TEXTURES.get(room_type, null)
	var face_index := 2 if leap_of_faith_face < 0 else leap_of_faith_face
	if not _leap_altar_gray_faces.has(face_index):
		var face := LEAP_OF_FAITH_FACES[face_index].get_image()
		var gray_base := LEAP_OF_FAITH_FACES[0].get_image()
		face.blit_rect(gray_base, LEAP_OF_FAITH_PEDESTAL, LEAP_OF_FAITH_PEDESTAL.position)
		_leap_altar_gray_faces[face_index] = ImageTexture.create_from_image(face)
	return _leap_altar_gray_faces[face_index]


static func room_art_used_rect(room_type: String) -> Rect2:
	if _room_used_rect_cache.has(room_type):
		return _room_used_rect_cache[room_type]
	var tex: Texture2D = ROOM_TEXTURES.get(room_type, null)
	if tex == null:
		return Rect2()
	var full := Rect2(Vector2.ZERO, tex.get_size())
	var img := tex.get_image()
	if img != null and not img.is_empty():
		var used := img.get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			full = Rect2(used.position, used.size)
	_room_used_rect_cache[room_type] = full
	return full


static func room_art_draw_rect(rect: Rect2, src: Rect2) -> Rect2:
	if src.size.x <= 0.0 or src.size.y <= 0.0:
		var fallback_side := minf(rect.size.x, rect.size.y) * 0.78
		return Rect2(rect.get_center() - Vector2.ONE * fallback_side * 0.5, Vector2.ONE * fallback_side)
	var max_side := minf(rect.size.x, rect.size.y) * 0.72
	var scale := max_side / maxf(src.size.x, src.size.y)
	var draw_size := src.size * scale
	# Center inside the usable tile interior (accounting for the 1px right/bottom mortar line).
	var grid_offset := rect.size / float(32.0) * 0.5
	var center := rect.get_center() - grid_offset
	return Rect2((center - draw_size * 0.5).round(), draw_size)


static func draw_room_art(canvas: CanvasItem, rect: Rect2, room_type: String, modulate: Color = Color.WHITE,
		leap_of_faith_face: int = -1, statue_hits: int = 0) -> void:
	if room_type == "heartStatue":
		canvas.draw_texture_rect(HeartStatueArt.texture(statue_hits), rect.grow(-rect.size.x * 0.06), false, modulate)
		return
	var tex := room_art_texture(room_type, leap_of_faith_face)
	if tex == null:
		return
	if room_type == "appearanceMirror":
		canvas.draw_texture_rect(tex, rect, false, modulate)
		return
	# The eight Xom sprites share the same nontransparent bounds.
	var src := room_art_used_rect(room_type)
	var dest := room_art_draw_rect(rect, src)
	if src.has_area():
		canvas.draw_texture_rect_region(tex, dest, src, modulate)
	else:
		canvas.draw_texture_rect(tex, dest, false, modulate)


static var _closed_portal_texture: ImageTexture
static var _lit_portal_texture: ImageTexture
static var _portal_glow: ImageTexture


static func lit_portal_texture() -> ImageTexture:
	if _lit_portal_texture != null:
		return _lit_portal_texture
	var art := PORTAL_TEXTURE.get_image()
	art.convert(Image.FORMAT_RGBA8)
	var padding := Vector2i(8, 8)
	var size := art.get_size() + padding * 2
	var glow := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	glow.fill(Color(1, 1, 1, 0))
	for y in art.get_height():
		for x in art.get_width():
			var pixel := art.get_pixel(x, y)
			if pixel.a == 0.0:
				continue
			# Light the violet opening and gold steps separately, preserving the dark outline.
			var light := pixel
			if pixel.b > pixel.g:
				light = Color("#c38aff").lerp(Color("#fff4ff"), pixel.b)
			elif pixel.r > 0.0:
				light = Color("#ab6122").lerp(Color("#fffde2"), minf(1.0, pixel.r * 1.12))
			art.set_pixel(x, y, Color(light, pixel.a))
			glow.set_pixelv(Vector2i(x, y) + padding, Color(1, 1, 1, pixel.a))
	# Soften the sprite silhouette once, keeping the actual tile pixel-sharp.
	glow.resize(8, 8, Image.INTERPOLATE_LANCZOS)
	glow.resize(size.x * 2, size.y * 2, Image.INTERPOLATE_BILINEAR)
	_portal_glow = ImageTexture.create_from_image(glow)
	_lit_portal_texture = ImageTexture.create_from_image(art)
	return _lit_portal_texture


static func draw_portal_charge(canvas: CanvasItem, rect: Rect2, progress: float) -> void:
	var texture := lit_portal_texture()
	var dest := room_art_draw_rect(rect, room_art_used_rect("portal"))
	var light := smoothstep(0.0, 1.0, progress)
	var halo := dest.grow(dest.size.x * 0.25)
	canvas.draw_texture_rect(_portal_glow, halo, false, Color("#c18aff", 0.62 * light))
	canvas.draw_texture_rect(texture, dest, false, Color(Color.WHITE, light))


static func region_exit_portal_texture(opened: bool) -> Texture2D:
	if opened:
		return PORTAL_TEXTURE
	if _closed_portal_texture == null:
		var source := PORTAL_TEXTURE.get_image()
		source.convert(Image.FORMAT_RGBA8)
		for y in range(source.get_height()):
			for x in range(source.get_width()):
				var pixel := source.get_pixel(x, y)
				if pixel.a > 0.0:
					var value := pixel.get_luminance() * 0.72
					source.set_pixel(x, y, Color(value, value, value, pixel.a))
		_closed_portal_texture = ImageTexture.create_from_image(source)
	return _closed_portal_texture


static func draw_region_exit_portal(canvas: CanvasItem, rect: Rect2, opened: bool, modulate: Color) -> void:
	var source := room_art_used_rect("portal")
	canvas.draw_texture_rect_region(region_exit_portal_texture(opened), room_art_draw_rect(rect, source), source, modulate)


static func draw_victory_glyph(canvas: CanvasItem, rect: Rect2, ink: Color) -> void:
	var center := rect.get_center()
	var unit := minf(rect.size.x, rect.size.y) / 32.0
	var stroke := 2.4 * unit
	var left_tip := center + Vector2(-8.5, -8.0) * unit
	var right_tip := center + Vector2(8.5, -8.0) * unit
	var arc_center := center + Vector2(0, -3.5) * unit
	var arc_radius := 7.5 * unit
	var arms := PackedVector2Array([left_tip])
	for index in range(17):
		var angle := PI - PI * index / 16.0
		arms.append(arc_center + Vector2.from_angle(angle) * arc_radius)
	arms.append(right_tip)
	canvas.draw_polyline(arms, ink, stroke, true)
	var stem_tip := center + Vector2(0, 9.0) * unit
	canvas.draw_line(arc_center + Vector2(0, arc_radius), stem_tip, ink, stroke, true)
	for tip in [left_tip, right_tip, stem_tip]:
		canvas.draw_circle(tip, stroke * 0.5, ink, true, -1.0, true)
	canvas.draw_circle(center + Vector2(0, -4.0) * unit, 1.45 * unit, ink, true, -1.0, true)


static func make_victory_mark(mark_size: float, lit: bool) -> Control:
	var mark := Control.new()
	mark.name = "LitVictoryMark" if lit else "UnlitVictoryMark"
	mark.custom_minimum_size = Vector2(0.7, 1.0) * mark_size
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.draw.connect(func() -> void:
		var glyph_size := Vector2.ONE * mark_size
		var glyph_rect := Rect2((mark.size - glyph_size) * 0.5, glyph_size)
		draw_victory_glyph(mark, glyph_rect, VICTORY_GOLD if lit else VICTORY_DIM)
	)
	return mark


static var _gold_atlas_tex: ImageTexture
const GOLD_ATLAS_TILE_PX := 128


static func has_gold_pile_atlas() -> bool:
	return _gold_atlas_tex != null


static func set_gold_pile_atlas(tex: ImageTexture) -> void:
	_gold_atlas_tex = tex


static func gold_pile_tier(amount: int) -> int:
	return 0 if amount <= 12 else 1 if amount <= 22 else 2 if amount <= 36 else 3 if amount <= 55 else 4


static func draw_gold_pile(canvas: CanvasItem, art_rect: Rect2, amount: int) -> void:
	if amount <= 0:
		return
	var tier := gold_pile_tier(amount)
	if _gold_atlas_tex != null:
		var side := minf(art_rect.size.x, art_rect.size.y)
		var dst := Rect2(art_rect.position + (art_rect.size - Vector2.ONE * side) * 0.5, Vector2.ONE * side)
		var src := Rect2(float(tier * GOLD_ATLAS_TILE_PX), 0.0, float(GOLD_ATLAS_TILE_PX), float(GOLD_ATLAS_TILE_PX))
		canvas.draw_texture_rect_region(_gold_atlas_tex, dst, src)
		return
	draw_gold_pile_vector(canvas, art_rect, tier)


static func draw_gold_pile_vector(canvas: CanvasItem, art_rect: Rect2, tier: int) -> void:
	var shape: Dictionary = GOLD_PILE_SHAPES[clampi(tier, 0, GOLD_PILE_SHAPES.size() - 1)]
	# The caller supplies the CSS-sized art box: primary=94% tile; secondary=54 design px.
	var scale := minf(art_rect.size.x, art_rect.size.y) / 44.0
	var origin := art_rect.position + (art_rect.size - Vector2.ONE * scale * 44.0) * 0.5
	var offset_y := float(shape.get("offset_y", 0.0))
	var stacks: Array = shape["stacks"]
	for index in range(stacks.size()):
		var stack: Dictionary = stacks[index]
		_draw_gold_stack(canvas, origin, scale, float(stack["x"]), float(stack["base"]), int(stack["coins"]), offset_y, index)
	var loose: Array = shape["loose"]
	for entry in loose:
		var coin: Dictionary = entry
		_draw_loose_gold_coin(canvas, origin, scale, float(coin["x"]), float(coin["y"]), float(coin["angle"]), offset_y)


static func _draw_gold_stack(canvas: CanvasItem, origin: Vector2, scale: float, x: float,
	base: float, coin_count: int, offset_y: float, index: int) -> void:
	var top := base - float(coin_count - 1) * 3.8
	var left := x - 6.0
	var right := x + 6.0
	var body := PackedVector2Array([
		Vector2(left, top), Vector2(right, top), Vector2(right, base),
		Vector2(right - 0.8, base + 2.5), Vector2(x, base + 3.5),
		Vector2(left + 0.8, base + 2.5), Vector2(left, base), Vector2(left, top),
	])
	var fill_points := PackedVector2Array(body)
	fill_points.remove_at(fill_points.size() - 1)
	canvas.draw_colored_polygon(_gold_points(origin, scale, offset_y, fill_points), Color("#edb416") if index % 2 == 0 else Color("#d99a09"))
	canvas.draw_polyline(_gold_points(origin, scale, offset_y, body), Color("#090807"), maxf(0.7, scale * 1.05), true)
	for layer in range(coin_count - 1):
		var y := top + float(layer + 1) * 3.8
		var curve := PackedVector2Array()
		for step in range(9):
			var t := float(step) / 8.0
			var one_minus_t := 1.0 - t
			var px := (left + 0.5) * one_minus_t * one_minus_t + 2.0 * x * one_minus_t * t + (right - 0.5) * t * t
			var py := y * one_minus_t * one_minus_t + 2.0 * (y + 3.1) * one_minus_t * t + y * t * t
			curve.append(Vector2(px, py))
		_draw_gold_polyline(canvas, origin, scale, offset_y, curve, Color("#98600a"), 0.85)
	_draw_gold_polyline(canvas, origin, scale, offset_y,
		PackedVector2Array([Vector2(left + 1.8, top + 3.3), Vector2(left + 1.8, base - 0.5)]), Color("#ffe364"), 0.8)
	_draw_gold_ellipse(canvas, origin, scale, offset_y, Vector2(x, top), 6.0, 2.6, Color("#ffda3e"), Color("#090807"), 1.05)
	_draw_gold_ellipse(canvas, origin, scale, offset_y, Vector2(x, top), 3.8, 1.35, Color.TRANSPARENT, Color("#ce9511"), 0.65)
	var shine := PackedVector2Array([Vector2(x - 3.4, top - 0.5), Vector2(x - 2.0, top - 1.45), Vector2(x + 0.5, top - 1.2), Vector2(x + 1.1, top - 0.8)])
	_draw_gold_polyline(canvas, origin, scale, offset_y, shine, Color("#fff5ab"), 1.1)


static func _draw_loose_gold_coin(canvas: CanvasItem, origin: Vector2, scale: float, x: float,
	y: float, angle_degrees: float, offset_y: float) -> void:
	var angle := deg_to_rad(angle_degrees)
	var shadow_center := Vector2(0.0, 1.2)
	_draw_gold_ellipse(canvas, origin, scale, offset_y, _rotate_gold_point(Vector2(x, y), shadow_center, angle),
		5.6, 2.8, Color("#cb8b08"), Color("#090807"), 1.05, angle)
	_draw_gold_ellipse(canvas, origin, scale, offset_y, Vector2(x, y), 5.6, 2.8, Color("#ffda3e"), Color("#090807"), 1.05, angle)
	_draw_gold_ellipse(canvas, origin, scale, offset_y, Vector2(x, y), 3.4, 1.4, Color.TRANSPARENT, Color("#cb9410"), 0.7, angle)
	var gloss := PackedVector2Array([Vector2(-3.5, -0.6), Vector2(-1.7, -1.45), Vector2(0.8, -1.2), Vector2(1.0, -0.9)])
	var rotated_gloss := PackedVector2Array()
	for point in gloss:
		rotated_gloss.append(_rotate_gold_point(Vector2(x, y), point, angle))
	_draw_gold_polyline(canvas, origin, scale, offset_y, rotated_gloss, Color("#fff5ab"), 1.1)


static func _rotate_gold_point(center: Vector2, point: Vector2, angle: float) -> Vector2:
	return center + Vector2(point.x * cos(angle) - point.y * sin(angle), point.x * sin(angle) + point.y * cos(angle))


static func _gold_points(origin: Vector2, scale: float, offset_y: float, points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points:
		result.append(origin + Vector2(point.x, point.y + offset_y) * scale)
	return result


static func _draw_gold_polyline(canvas: CanvasItem, origin: Vector2, scale: float, offset_y: float,
	points: PackedVector2Array, color: Color, width: float) -> void:
	canvas.draw_polyline(_gold_points(origin, scale, offset_y, points), color, maxf(0.65, width * scale), true)


static func _draw_gold_ellipse(canvas: CanvasItem, origin: Vector2, scale: float, offset_y: float,
	center: Vector2, radius_x: float, radius_y: float, fill: Color, stroke: Color,
	stroke_width: float, rotation := 0.0) -> void:
	var points := PackedVector2Array()
	for step in range(25):
		var angle := float(step % 24) * TAU / 24.0
		var local := Vector2(cos(angle) * radius_x, sin(angle) * radius_y)
		if rotation != 0.0:
			local = Vector2(local.x * cos(rotation) - local.y * sin(rotation), local.x * sin(rotation) + local.y * cos(rotation))
		points.append(center + local)
	var mapped := _gold_points(origin, scale, offset_y, points)
	if not fill.is_equal_approx(Color.TRANSPARENT):
		canvas.draw_colored_polygon(mapped, fill)
	if not stroke.is_equal_approx(Color.TRANSPARENT):
		canvas.draw_polyline(mapped, stroke, maxf(0.65, stroke_width * scale), true)


static func draw_room_badge(canvas: CanvasItem, rect: Rect2, tile_size: float, label: String, font: Font) -> void:
	var font_size := clampi(roundi(tile_size * 0.15), 8, 14)
	var baseline := rect.position.y + rect.size.y * 0.5 + font_size * 0.36
	canvas.draw_string(font, Vector2(rect.position.x + 3.0, baseline), label,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 6.0, font_size, Color("#141518"))


static func awareness_symbol(awareness: String) -> String:
	match awareness:
		"sleeping":
			return "Zzz"
		"awake":
			return "?"
		"alerted":
			return "!"
	return ""


static func draw_enemy_badge(canvas: CanvasItem, rect: Rect2, tile_size: float,
	state_symbol: String, enemy_name: String, remembered: bool, has_horizontal_neighbor: bool,
	state_font: Font, name_font: Font, has_sprite: bool = false) -> void:
	var scale := tile_size / 136.0 * (0.80 if has_sprite else 1.0)
	var max_design_width := 208.0
	if has_horizontal_neighbor:
		max_design_width = minf(max_design_width, 136.0 - 8.0)
	var max_width := max_design_width * scale
	var content_max_width := maxf(1.0, max_width - 16.0 * scale)
	var state_design_size := 27.0 if has_sprite else 18.0
	var state_font_size := maxi(1, roundi(state_design_size * scale))
	var name_font_size := maxi(1, roundi(20.0 * scale))
	var state_width := state_font.get_string_size(state_symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, state_font_size).x
	var name_lines := _wrap_enemy_name(name_font, enemy_name, name_font_size, content_max_width)
	var content_width := state_width
	for line in name_lines:
		content_width = maxf(content_width, name_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, name_font_size).x)
	var minimum_width := 44.0 if enemy_name.is_empty() else 124.0
	var badge_width := clampf(content_width + 16.0 * scale, minimum_width * scale, max_width)
	var inner_width := maxf(1.0, badge_width - 16.0 * scale)
	var state_line_height := state_design_size * 1.1 * scale
	var name_line_height := 20.0 * 1.2 * scale
	var badge_height := (4.0 + 14.0) * scale + state_line_height
	if not name_lines.is_empty():
		badge_height += 2.0 * scale + name_line_height * name_lines.size()
	var badge_rect := Rect2(rect.get_center() - Vector2(badge_width, badge_height) * 0.5,
		Vector2(badge_width, badge_height))
	if has_sprite:
		badge_rect.position = Vector2(rect.end.x - badge_width - tile_size * 0.02,
			rect.position.y + tile_size * 0.02)
	var border_color := Color("#302724")
	var fill_color := Color("#6c5b52")
	var alerted := false
	if not remembered:
		match state_symbol:
			"Zzz":
				border_color = Color("#4c5360")
				fill_color = Color("#636c7a")
			"?":
				border_color = Color("#896c28")
				fill_color = Color("#a17e2e")
			"!":
				border_color = Color("#7f221c")
				fill_color = Color("#b43329")
				alerted = true
	var shadow_rect := badge_rect
	shadow_rect.position.y += 4.0 * scale
	_draw_rounded_panel(canvas, shadow_rect, 8.0 * scale, Color(0.0, 0.0, 0.0, 0.4), Color.TRANSPARENT, 0.0)
	if alerted:
		_draw_rounded_panel(canvas, badge_rect.grow(3.0 * scale), 9.0 * scale, Color("#ff735b", 0.28), Color.TRANSPARENT, 0.0)
	_draw_rounded_panel(canvas, badge_rect, 8.0 * scale, fill_color, border_color, 2.0 * scale)
	var text_color := Color("#fff7e8")
	var text_top := badge_rect.position.y + 9.0 * scale
	var state_baseline := text_top + state_font_size * 0.9
	canvas.draw_string(state_font, Vector2(badge_rect.position.x + 8.0 * scale, state_baseline), state_symbol,
		HORIZONTAL_ALIGNMENT_CENTER, inner_width, state_font_size, text_color)
	var name_baseline := text_top + state_line_height + 2.0 * scale + name_font_size * 0.9
	for line in name_lines:
		canvas.draw_string(name_font, Vector2(badge_rect.position.x + 8.0 * scale, name_baseline), line,
			HORIZONTAL_ALIGNMENT_CENTER, inner_width, name_font_size, text_color)
		name_baseline += name_line_height


static func _wrap_enemy_name(font: Font, value: String, font_size: int, max_width: float) -> Array[String]:
	if value.is_empty():
		return []
	var lines: Array[String] = []
	var current := ""
	for word in value.split(" ", false):
		var candidate := word if current.is_empty() else current + " " + word
		if font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= max_width:
			current = candidate
			continue
		if not current.is_empty():
			lines.append(current)
			current = ""
		if font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= max_width:
			current = word
			continue
		for codepoint in word.to_utf32_buffer():
			var next_char := String.chr(codepoint)
			candidate = current + next_char
			if not current.is_empty() and font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
				lines.append(current)
				current = next_char
			else:
				current = candidate
	if not current.is_empty():
		lines.append(current)
	var truncated := lines.size() > 2
	if truncated:
		lines.resize(2)
	if truncated and lines.size() == 2:
		var ellipsis := "…"
		while not lines[1].is_empty() and font.get_string_size(lines[1] + ellipsis, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
			lines[1] = lines[1].substr(0, lines[1].length() - 1)
		lines[1] += ellipsis
	return lines


static func _draw_rounded_panel(canvas: CanvasItem, rect: Rect2, radius: float,
	fill: Color, border: Color, border_width: float) -> void:
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var points := PackedVector2Array()
	var corners := [
		[Vector2(rect.end.x - r, rect.position.y + r), -90.0],
		[Vector2(rect.end.x - r, rect.end.y - r), 0.0],
		[Vector2(rect.position.x + r, rect.end.y - r), 90.0],
		[Vector2(rect.position.x + r, rect.position.y + r), 180.0],
	]
	for corner in corners:
		var center: Vector2 = corner[0]
		var start_angle: float = corner[1]
		for step in range(5):
			var angle := deg_to_rad(start_angle + float(step) * 90.0 / 4.0)
			points.append(center + Vector2(cos(angle), sin(angle)) * r)
	canvas.draw_colored_polygon(points, fill)
	if border_width > 0.0 and not border.is_equal_approx(Color.TRANSPARENT):
		var closed_points := points.duplicate()
		closed_points.append(points[0])
		canvas.draw_polyline(closed_points, border, border_width, true)


static func draw_tinkerer_sticker(canvas: CanvasItem, rect: Rect2, tile_size: float,
	position: Vector2i, map_seed: int, draw_backing: bool = true, min_icon_size: float = 0.0) -> void:
	if draw_backing:
		var scale := tile_size / 136.0
		# Restore the classic light-gray stone building outer shell around the dark workshop interior,
		# keeping the region's biome floor untouched around the tile perimeter.
		var outer_rect := rect.grow(-tile_size * 0.025)
		_draw_rounded_panel(canvas, outer_rect, 4.0 * scale,
			Color("#c4c3bc"), Color("#16181a"), maxf(1.5, 2.5 * scale))
		var inner_rect := rect.grow(-tile_size * 0.11)
		_draw_rounded_panel(canvas, inner_rect, 3.0 * scale,
			Color("#292522"), Color("#1b1d1f"), maxf(1.2, 2.0 * scale))
	var sticker_id := StickerServices.tinkerer_sticker_at(position, map_seed)
	var icon_size := maxf(tile_size * 0.56, min_icon_size)
	StickerArtDraw.draw_map_sticker(canvas, sticker_id,
		Rect2(rect.get_center() - Vector2.ONE * icon_size * 0.5, Vector2.ONE * icon_size))


static func draw_safe_area_padlock(canvas: CanvasItem, rect: Rect2, color: Color) -> void:
	var side := minf(rect.size.x, rect.size.y) * 0.68
	var box := Rect2(rect.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side)
	PadlockGlyphArt.draw(canvas, box, color, 1.0)


static func draw_sealed_gate(canvas: CanvasItem, rect: Rect2, visible: bool, tint := Color.WHITE) -> void:
	var modulate := Color.WHITE if visible else Color(0.54, 0.56, 0.60, 1.0)
	canvas.draw_texture_rect(GATE_TEXTURE, rect, false, modulate * tint)


static func minimap_color(room_type: String) -> Color:
	match room_type:
		"empty", "safeEntry", "safeArea":
			return MINIMAP_FLOOR
		"rock":
			return MINIMAP_WALL
		"chasm":
			return MINIMAP_CHASM
		"portal", "safePortal", "timeReturnPortal", "timeRoomGate":
			return MINIMAP_PORTAL
		"heal", "recoveryShrine", "vitalityShrine":
			return MINIMAP_RECOVERY
		"blessing":
			return MINIMAP_BLESSING
		"boss":
			return MINIMAP_ENEMY
	return MINIMAP_SPECIAL


static func out_of_vision_color(color: Color, room_type: String) -> Color:
	if room_type == "rock":
		return _adjust_saturation_brightness(color, 0.75, 0.58)
	var gray := color.r * 0.2126 + color.g * 0.7152 + color.b * 0.0722
	var dimmed := clampf(gray * 0.48, 0.0, 1.0)
	return Color(dimmed * 0.96, dimmed * 0.98, dimmed * 1.03, color.a)


static func _region_tile_color(position: Vector2i, base: Color) -> Color:
	var hash := ((position.x * 0x45d9f3b) & 0xffffffff) ^ ((position.y * 0x119de1f3) & 0xffffffff)
	hash = ((hash ^ (hash >> 16)) * 0x45d9f3b) & 0xffffffff
	var brightness := 0.94 + float(hash & 255) / 255.0 * 0.12
	var saturation := 0.91 + float((hash >> 8) & 255) / 255.0 * 0.18
	var mean := (base.r + base.g + base.b) / 3.0
	return Color(
		clampf((mean + (base.r - mean) * saturation) * brightness, 0.0, 1.0),
		clampf((mean + (base.g - mean) * saturation) * brightness, 0.0, 1.0),
		clampf((mean + (base.b - mean) * saturation) * brightness, 0.0, 1.0),
		1.0
	)


static func _adjust_saturation_brightness(color: Color, saturation: float, brightness: float) -> Color:
	var mean := (color.r + color.g + color.b) / 3.0
	return Color(
		clampf((mean + (color.r - mean) * saturation) * brightness, 0.0, 1.0),
		clampf((mean + (color.g - mean) * saturation) * brightness, 0.0, 1.0),
		clampf((mean + (color.b - mean) * saturation) * brightness, 0.0, 1.0),
		color.a
	)
