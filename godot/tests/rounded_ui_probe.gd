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
	var cards := [Catalog.BASIC_CARDS[0], Catalog.SPECIAL_CARDS[0], Catalog.RARE_CARDS[0],
		Catalog.LEGENDARY_CARDS[0], Catalog.create_radiance_card(1), Catalog.create_god_heart(2),
		Catalog.create_rock_card(3), {"rarity": "permanent"}]
	for card in cards:
		var normal := game._card_style(card)
		var selected := game._card_style(card, true)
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
	var stacks := [Catalog.create_god_heart(1), Catalog.create_radiance_card(2),
		Catalog._make_permanent_card(Catalog.SOLAR_FRAGMENT, 3)]
	for i in stacks.size():
		var stack := Compact.create(stacks[i], 3, Callable(), Callable(), false)
		stack.position = Vector2(530 + i * 120, 590)
		board.add_child(stack)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var pixels := viewport.get_texture().get_image()
	for control: Control in [full, small, hp, row]:
		var bounds := control.get_global_rect()
		var inset := 2.0 * control.scale.x
		for point: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
			var corner := bounds.position + bounds.size * point
			var inward := Vector2.ONE - point * 2.0
			_check_color(pixels, corner + inward * 0.5, BACKGROUND)
			if control == full or control == small:
				_check_color(pixels, corner + inward * (inset + 0.5), Compact.LegendaryArt.FRAME)
	_check_color(pixels, full.position + Vector2(45, 90), Color.WHITE)
	_check_color(pixels, hp.position + Vector2(100, 0), Color("#512522"))
	_check_color(pixels, hp.position + Vector2(100, 10), Color("#ffc382"))
	_check_color(pixels, row.position + Vector2(90, 1), Color.GOLD)
	var gold := Compact.rarity_frame_color(Catalog.RARE_CARDS[0])
	# Sample each logical pixel at 2x, inside the antialiased edges of the 149.6px card.
	var extent := (rare_full.size * rare_full.scale).floor()
	for inset in [1, 3, 5]:
		for point in [Vector2(140, inset), Vector2(inset, 180), Vector2(extent.x - inset, 180), Vector2(140, extent.y - inset)]:
			_check_color(pixels, rare_full.position + point, gold)
	# The divider's two center samples exclude its antialiased edges when rotated.
	var divider := rare_full.position + Vector2(70, 40) * rare_full.scale
	_check_color(pixels, divider - Vector2.DOWN, gold)
	_check_color(pixels, divider, gold)
	_check_color(pixels, rare_full.position + Vector2(14, 6) * rare_full.scale, Color("#dfb65f"))
	# The compact rare frame is solid through its third pixel, with symmetric bookmark edges.
	for point in [Vector2(40, 2), Vector2(2, 40), Vector2(79, 40), Vector2(40, 79),
			Vector2(6, 12), Vector2(7, 12), Vector2(22, 12), Vector2(23, 12), Vector2(40, 22), Vector2(40, 23)]:
		_check_color(pixels, rare.position + point, gold)
	for x in [8, 21]:
		_check_color(pixels, rare.position + Vector2(x, 12), Color("#dfb65f"))
	for i in stacks.size():
		var ink := Compact.rarity_frame_color(stacks[i])
		var cap := ink.lerp(Compact.paper_color_for(stacks[i]), 0.38)
		var front := Vector2(530 + i * 120, 602)
		_check_color(pixels, front + Vector2(5, 0), ink)
		for offset in [7, 14]:
			_check_color(pixels, front + Vector2(1 - offset, 0), ink)
			_check_color(pixels, front + Vector2(5 - offset, 0), cap)
	viewport.queue_free()


func _check_color(image: Image, point: Vector2, expected: Color) -> void:
	var actual := image.get_pixelv(Vector2i(point))
	var error := Vector3(actual.r - expected.r, actual.g - expected.g, actual.b - expected.b)
	if error.length() >= 0.09:
		_failures += 1
		push_error("%s: expected %s, got %s" % [point, expected, actual])
