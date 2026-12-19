extends SceneTree

const Main = preload("res://scripts/main.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Compact = preload("res://scripts/compact_card_view.gd")
const Health = preload("res://scripts/battle_hp_bar.gd")
const DropArea = preload("res://scripts/deck_case_drop_area.gd")
const BACKGROUND := Color("#151c1b")
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := Main.new()
	game._install_theme()
	var cards := [Catalog.BASIC_CARDS[0], Catalog.COMMON_CARDS[0], Catalog.RARE_CARDS[0],
		Catalog.LEGENDARY_CARDS[0], Catalog.create_radiance_card(1), Catalog.create_god_heart(2),
		Catalog.create_rock_card(3), {"rarity": "permanent"}]
	for card in cards:
		var normal := game._card_style(card)
		var selected := game._card_style(card, true)
		assert(normal.border_width_left == 0)
		assert(normal.border_width_left == selected.border_width_left - selected.expand_margin_left)
		assert(normal.corner_radius_top_left == selected.corner_radius_top_left - selected.expand_margin_left)
		assert(normal.get_margin(SIDE_LEFT) == selected.get_margin(SIDE_LEFT))
		assert(normal.corner_radius_top_left - normal.border_width_left == game._card_header_style(card).corner_radius_top_left)
	var area := DropArea.new()
	area.size = Vector2(440, 110)
	area.scale = Vector2(2, 2)
	root.add_child(area)
	area.swap_zone_control = Control.new()
	area.swap_zone_control.size = Vector2(180, 110)
	area.add_child(area.swap_zone_control)
	assert(is_equal_approx(area._split_x(), 180.0))
	area.free()
	if DisplayServer.get_name() != "headless":
		await _check_pixels(game)
		if _failures > 0:
			game.free()
			quit(1)
			return
		print("PASS: rendered card, deck overlay and HP corners")
	game.free()
	print("PASS: card frame and highlight geometry")
	quit()


func _check_pixels(game: Main) -> void:
	# Use an opaque texture so changes to the painting cannot hide a square corner.
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1260, 690)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var board := ColorRect.new()
	board.color = BACKGROUND
	board.size = viewport.size
	board.theme = game.theme
	viewport.add_child(board)
	var image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var card := Catalog.LEGENDARY_CARDS[0]
	var full := game._card_widget(card, false, false, false)
	full.position = Vector2(16, 16)
	full.scale = Vector2.ONE * 3
	full.get_child(0).sky = ImageTexture.create_from_image(image)
	board.add_child(full)
	var small := Compact.create(card, 1, Callable(), Callable(), false)
	assert(small.get_theme_stylebox("panel").border_width_left == 0)
	small.position = Vector2(510, 16)
	small.scale = Vector2.ONE * 4
	board.add_child(small)
	var hp := ProgressBar.new()
	Health.apply_style(hp, Label.new())
	hp.position = Vector2(510, 380)
	hp.size = Vector2(218, 28)
	hp.set_meta("hp_trail", 1.0)
	board.add_child(hp)
	var row := Control.new()
	row.position = Vector2(510, 460)
	row.size = Vector2(360, 110)
	row.draw.connect(DropArea.draw_row_overlay.bind(row, Color.WHITE, Color.GOLD))
	board.add_child(row)
	var rare := Compact.create(Catalog.RARE_CARDS[0], 1, Callable(), Callable(), false)
	rare.position = Vector2(830, 358)
	board.add_child(rare)
	var rare_full := game._card_widget(Catalog.RARE_CARDS[0], false, false, false)
	rare_full.position = Vector2(940, 16)
	board.add_child(rare_full)
	Compact.FullFace.VisualScale.apply(rare_full, 2.0)
	var normal_card := Catalog.BASIC_CARDS[0].duplicate()
	normal_card.cost = 1
	var normal_full := game._card_widget(normal_card, false, false, false)
	normal_full.position = Vector2(945, 455)
	normal_full.pivot_offset = normal_full.size / 2
	normal_full.rotation_degrees = 8.4
	board.add_child(normal_full)
	var normal_small := Compact.create(normal_card, 1, Callable(), Callable(), false)
	normal_small.position = Vector2(1120, 495)
	board.add_child(normal_small)
	var stacks := [Catalog.create_god_heart(1), Catalog.create_radiance_card(2),
		Catalog._make_permanent_card(Catalog.SOLAR_FRAGMENT, 3)]
	for i in stacks.size():
		var stack := Compact.create(stacks[i], 3, Callable(), Callable(), false)
		assert(stack.get_node("CompactCardStackBacks").print_art == Compact.Face.frame_art(stacks[i]))
		stack.position = Vector2(530 + i * 120, 590)
		board.add_child(stack)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var pixels := viewport.get_texture().get_image()
	for control: Control in [full, small, hp, row]:
		var bounds := control.get_global_rect()
		for point: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
			var corner := bounds.position + bounds.size * point
			var inward := Vector2.ONE - point * 2.0
			_check_color(pixels, corner + inward * 0.5, BACKGROUND)
			if control == full:
				_check_color(pixels, corner + inward * (3 * control.scale.x), Color.WHITE)
			elif control == small:
				var sky := pixels.get_pixelv(Vector2i(corner + inward * (2 * control.scale.x)))
				assert(sky.b > sky.g and sky.get_luminance() < 0.3, str(sky))
	# Even the former rim must be occupied by the sky.
	for side in [Vector2(1, 90), Vector2(148, 90), Vector2(67, 1), Vector2(67, 209)]:
		_check_color(pixels, full.get_global_transform() * side, Color.WHITE)
	_check_color(pixels, full.position + Vector2(45, 90), Color.WHITE)
	_check_color(pixels, hp.position + Vector2(100, 0), Color("#512522"))
	_check_color(pixels, hp.position + Vector2(100, 10), Color("#ffc382"))
	_check_color(pixels, row.position + Vector2(90, 1), Color.GOLD)
	# Printed frames have a paper margin and the bookmark starts at the top edge.
	for control: Control in [normal_full, normal_small, rare_full, rare]:
		for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
			var inward := Vector2.ONE - 2 * corner
			var pos := control.size * corner
			_check_color(pixels, control.get_global_transform() * (pos + inward * 0.3), BACKGROUND)
			var inside := control.get_global_transform() * (pos + inward * 4)
			assert(pixels.get_pixelv(Vector2i(inside)).get_luminance() > 0.3)
	for control: Control in [rare_full, rare]:
		var full_size := control == rare_full
		var band := Vector2(51, 10) if full_size else Vector2(41, 10)
		var transform := control.get_global_transform()
		_check_color(pixels, transform * band, Color("#362040"))
		# Both vertical rules start under the fabric, never beside it.
		for x in ([5.0, 7.5] if full_size else [3.5]):
			var cloth := pixels.get_pixelv(Vector2i(transform * Vector2(x, 14)))
			assert(cloth.r > 0.72 and cloth.g - cloth.b > 0.13, str(cloth))
		# The fabric has alternating threads. Check the base dye over a patch,
		# and separately check the antialiased top row for a gap above the tab.
		var x0 := 12 if full_size else 10
		var dye := Vector3.ZERO
		for x in range(x0, x0 + 10):
			var edge := pixels.get_pixelv(Vector2i(transform * Vector2(x, 0)))
			assert(edge.r - edge.b > 0.12, str(edge))
			for y in range(2, 7):
				var sample := pixels.get_pixelv(Vector2i(transform * Vector2(x, y)))
				dye += Vector3(sample.r, sample.g, sample.b)
		var b2 := Color("#ecc982")
		assert((dye / 50).distance_to(Vector3(b2.r, b2.g, b2.b)) < 0.07, str(dye / 50))
	_check_rotated_digit(pixels, normal_full)
	for i in stacks.size():
		for offset: int in [0, 7, 14]:
			var left := 530 + i * 120 - offset
			var paper := pixels.get_pixel(left + 5, 602)
			var line := pixels.get_pixel(left + 3, 632)
			assert(paper.get_luminance() > 0.65 and line.get_luminance() < 0.55, str(stacks[i]))
	viewport.queue_free()


func _check_rotated_digit(image: Image, card: Control) -> void:
	var transform := card.get_global_transform()
	var center := Compact.RoleMark.COST_CENTER
	var origin := Vector2i(transform * center)
	var bounds := Rect2()
	for x in range(origin.x - 13, origin.x + 14):
		for y in range(origin.y - 13, origin.y + 14):
			var delta := transform.affine_inverse() * Vector2(x + 0.5, y + 0.5) - center
			if delta.length() < 12 and image.get_pixel(x, y).get_luminance() < 0.65:
				bounds = bounds.expand(delta)
	if bounds.size.y <= 13 or bounds.get_center().length() >= 1.0:
		_failures += 1
		push_error("Rotated cost bounds relative to arc center: %s" % bounds)


func _check_color(image: Image, point: Vector2, expected: Color) -> void:
	var actual := image.get_pixelv(Vector2i(point))
	var error := Vector3(actual.r - expected.r, actual.g - expected.g, actual.b - expected.b)
	if error.length() >= 0.09:
		_failures += 1
		push_error("%s: expected %s, got %s" % [point, expected, actual])
