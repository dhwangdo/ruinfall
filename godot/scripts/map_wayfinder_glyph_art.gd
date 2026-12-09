extends RefCounted

# 導 rasterized from the bundled Source Han Serif KR Heavy.
const GLYPH_ROWS := [
	"............##....##.......",
	"....####....###...####.....",
	".....###.....###..##...#...",
	"......###...####..##..####.",
	"..###.##..##...####..#.....",
	"...####...##...##....##....",
	"....###...##############...",
	"....###...####......####...",
	".....##...##############...",
	".....###..####......####...",
	"..#######.##############...",
	".....###..####......####...",
	".....###..##############...",
	".....###..####......###....",
	".######.#####.......##.....",
	".#####..##################.",
	"..###....################..",
	"..##........#############..",
	"................####..###..",
	".#########################.",
	"......##........####.......",
	"......####......####.......",
	".......####.....####.......",
	"........####.#######.......",
	"........###....#####.......",
	"...............####........",
	"................#..........",
]
const TEXTURE_SIDE := 29
const FRAGMENT_SIDE := 4
const OUTLINE_COLOR := Color("#253a1dce")

static var _texture: ImageTexture
static var _fragments: Array[Rect2] = []


static func draw(canvas: CanvasItem, center: Vector2, side: float, tint: Color) -> void:
	_prepare_texture()
	var size := Vector2.ONE * side
	canvas.draw_texture_rect(_texture, Rect2(center - size * 0.5, size), false, tint)


static func dissolve(canvas: CanvasItem, center: Vector2, side: float, progress: float, tint: Color, seed: float) -> void:
	_prepare_texture()
	var scale := side / TEXTURE_SIDE
	var spread := 1.0 - (1.0 - progress) * (1.0 - progress)
	var fade := 1.0 - progress
	for index in _fragments.size():
		var fragment := _fragments[index]
		var offset := (fragment.get_center() - Vector2.ONE * TEXTURE_SIDE * 0.5) * scale
		var angle := sin(index * 2.4 + seed) * 0.65
		var drift := offset.normalized().rotated(angle) * side * (0.15 + 0.075 * (index % 5)) * spread
		var size := fragment.size * scale * lerpf(1.0, 0.50, progress)
		var rect := Rect2(center + offset + drift - size * 0.5, size)
		canvas.draw_texture_rect_region(_texture, rect, fragment, Color(tint, fade))


static func _prepare_texture() -> void:
	if _texture != null:
		return
	var glyph := Image.create_empty(TEXTURE_SIDE, TEXTURE_SIDE, false, Image.FORMAT_RGBA8)
	var ink: Array[Vector2i] = []
	var blocks: Dictionary = {}
	for y in GLYPH_ROWS.size():
		for x in GLYPH_ROWS[y].length():
			if GLYPH_ROWS[y][x] != "#":
				continue
			var pixel := Vector2i(x + 1, y + 1)
			ink.append(pixel)
			var block := pixel - Vector2i(pixel.x % FRAGMENT_SIDE, pixel.y % FRAGMENT_SIDE)
			blocks[block] = true
	for pixel in ink:
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			glyph.set_pixelv(pixel + direction, OUTLINE_COLOR)
	for pixel in ink:
		glyph.set_pixelv(pixel, Color.WHITE)
	for block: Vector2i in blocks:
		var width := mini(FRAGMENT_SIDE, TEXTURE_SIDE - block.x)
		var height := mini(FRAGMENT_SIDE, TEXTURE_SIDE - block.y)
		_fragments.append(Rect2(block.x, block.y, width, height))
	_texture = ImageTexture.create_from_image(glyph)
