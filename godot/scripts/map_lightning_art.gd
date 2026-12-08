extends RefCounted

const WIDTH := 76
const HEIGHT := 144
const IMPACT_X := 38.0

# Each point gives a row's center and half-width in sprite pixels.
const MAIN := [
	Vector3(37, 0, 9), Vector3(39, 12, 8), Vector3(33, 23, 8), Vector3(19, 32, 10),
	Vector3(16, 41, 12), Vector3(23, 49, 10), Vector3(22, 57, 8), Vector3(36, 68, 12),
	Vector3(39, 77, 11), Vector3(48, 89, 11), Vector3(49, 100, 9), Vector3(55, 111, 7),
	Vector3(49, 123, 7), Vector3(40, 134, 5), Vector3(IMPACT_X, HEIGHT - 1, 1),
]
const UPPER_BRANCH := [
	Vector3(39, 10, 4), Vector3(48, 18, 4), Vector3(53, 31, 3), Vector3(65, 41, 4),
	Vector3(60, 50, 2), Vector3(64, 57, 2), Vector3(73, 66, 0.5),
]
const UPPER_FORK := [Vector3(64, 42, 2), Vector3(56, 46, 2), Vector3(51, 52, 0.5)]
const LOWER_BRANCH := [
	Vector3(23, 54, 5), Vector3(17, 67, 4), Vector3(11, 77, 3), Vector3(24, 90, 3),
	Vector3(26, 98, 2), Vector3(21, 106, 3), Vector3(10, 117, 2), Vector3(8, 127, 0.5),
]
const LOWER_FORK := [Vector3(21, 105, 2), Vector3(14, 111, 2), Vector3(18, 123, 0.5)]
const GROUND_ARC := [Vector3(48, 116, 3), Vector3(59, 127, 2), Vector3(52, 135, 2), Vector3(44, 140, 0.5)]

static var _texture: ImageTexture


static func draw(canvas: CanvasItem, impact: Vector2, reveal: float, opacity: float) -> void:
	if _texture == null:
		_texture = _create_texture()
	# Start above the view even when the target is close to the top edge.
	var height := maxf(180.0, impact.y + 20.0)
	var width := clampf(height * 0.34, 82.0, 228.0)
	var rows := clampi(floori(reveal * HEIGHT), 1, HEIGHT)
	var origin := (impact - Vector2(width * IMPACT_X / WIDTH, height)).round()
	var visible_height := roundf(height * rows / HEIGHT)
	canvas.draw_texture_rect_region(_texture, Rect2(origin, Vector2(roundf(width), visible_height)),
		Rect2(0.0, 0.0, WIDTH, rows), Color(1.0, 1.0, 1.0, opacity))


static func _create_texture() -> ImageTexture:
	var art := Image.create_empty(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
	for branch in [UPPER_BRANCH, UPPER_FORK, LOWER_BRANCH, LOWER_FORK, GROUND_ARC]:
		_paint_channel(art, branch, Color("#777b80"), Color("#b7b8b3"))
	_paint_channel(art, MAIN, Color("#969a9d"), Color("#eeede1"))
	return ImageTexture.create_from_image(art)


static func _paint_channel(art: Image, path: Array, edge: Color, fill: Color) -> void:
	for index in range(path.size() - 1):
		var start: Vector3 = path[index]
		var end: Vector3 = path[index + 1]
		for row in range(int(start.y), int(end.y) + 1):
			var point := start.lerp(end, inverse_lerp(start.y, end.y, float(row)))
			var left := clampi(roundi(point.x - point.z) - int(row % 9 < 2), 0, WIDTH - 1)
			var right := clampi(roundi(point.x + point.z) + int(row % 11 < 2), left, WIDTH - 1)
			var span := right - left + 1
			art.fill_rect(Rect2i(left, row, span, 1), edge)
			var inset := floori(span * 0.12)
			art.fill_rect(Rect2i(left + inset, row, span - inset * 2, 1), fill)
