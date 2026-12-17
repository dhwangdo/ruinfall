extends RefCounted

const STATUE := preload("res://assets/terrain/heart_statue.png")
const MASK_SIZE := 64
const FISSURE := [1, 0, 1, 2, 1, 0, -1, 0, 1, 0, -1, -2]
const CRACK_COLOR := Color("#242428")
const BREAK_DURATION := 0.72
static var _textures := {}


static func draw_break(canvas: CanvasItem, rect: Rect2, elapsed: float, reduced: bool) -> void:
	var center := rect.get_center()
	var unit := maxf(1.0, roundf(rect.size.x / 36.0))
	var glow := 1.0 - smoothstep(0.04, 0.32, elapsed)
	if glow > 0.0:
		for radius in [5, 9, 13]:
			canvas.draw_circle(center, unit * radius, Color(1.0, 0.88, 0.55, glow * 0.19))
	if reduced:
		return
	# The last few chips fall back to the base while the glints fade above the card.
	for i in 16:
		var t := elapsed / (0.36 + (i * 7 % 11) * 0.024)
		if t >= 1.0:
			continue
		var dx := (1 if i % 2 else -1) * (3.0 + t * (9 + i * 5 % 16))
		var dy := 11.0 - (15 + i * 13 % 27) * 4.0 * t * (1.0 - t)
		var pos := (center + Vector2(dx, dy) * unit).round()
		var size := Vector2(2 + i % 3, 2 + i % 2) * unit
		var alpha := 1.0 - smoothstep(0.68, 1.0, t)
		canvas.draw_rect(Rect2(pos, size), Color(0.32, 0.31, 0.36, alpha))
		canvas.draw_rect(Rect2(pos, size - Vector2.ONE * unit), Color(0.81, 0.80, 0.84, alpha))
	for i in 6:
		var t := clampf((elapsed - 0.1 - i * 0.036) / 0.42, 0.0, 1.0)
		var pos := (center + (Vector2.RIGHT.rotated(i * TAU / 6.0) * 11.0 + Vector2.UP * t * 7.0) * unit).round()
		var shine := Color(1.0, 0.88, 0.56, sin(t * PI))
		canvas.draw_rect(Rect2(pos - Vector2.RIGHT * unit, Vector2(3, 1) * unit), shine)
		canvas.draw_rect(Rect2(pos - Vector2.UP * unit * 2, Vector2(1, 5) * unit), shine)


static func texture(hits: int) -> Texture2D:
	if hits == 0:
		return STATUE
	var stage := 1 + mini(6, hits / 5)
	if _textures.has(stage):
		return _textures[stage]
	# Headless rendering can return the texture's shared image.
	var image := STATUE.get_image().duplicate() as Image
	# Keep the fracture pattern aligned to the original 64-pixel body grid.
	for py in image.get_height():
		var y := py * MASK_SIZE / image.get_height()
		var crack: int = FISSURE[y % FISSURE.size()]
		for px in image.get_width():
			if image.get_pixel(px, py).a == 0.0:
				continue
			var column := px * MASK_SIZE / image.get_width()
			var x := column - MASK_SIZE / 2
			var edge: int = FISSURE[column % FISSURE.size()]
			if _broken_off(stage, x, y, crack, edge):
				image.set_pixel(px, py, Color.TRANSPARENT)
			elif (x == crack and y >= 24 - 4 * stage and y <= 27 + 5 * stage) \
					or (stage >= 2 and y == 28 - absi(x) + edge and y < 28):
				image.set_pixel(px, py, CRACK_COLOR)
	var result := ImageTexture.create_from_image(image)
	_textures[stage] = result
	return result


static func _broken_off(stage: int, x: int, y: int, crack: int, edge: int) -> bool:
	if stage >= 7:
		return y < 56 + edge or absi(x) > 12 + crack
	if stage >= 6 and (y < 41 + edge or (x < crack and y < 47 + edge)):
		return true
	if stage >= 5 and (y < 24 + edge or (x < -6 + crack and y < 43)):
		return true
	if stage >= 4 and (y < 12 + edge or (x > 4 + crack and y < 39)):
		return true
	return stage >= 3 and x < -8 + mini(0, crack) and y < 25
