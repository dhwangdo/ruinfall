extends SceneTree

const Main = preload("res://scripts/main.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const Compact = preload("res://scripts/compact_card_view.gd")
const Hover = preload("res://scripts/card_hover_preview.gd")
const Art = preload("res://scripts/event_card_art.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := Main.new()
	game._install_theme()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(930, 792)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var board := ColorRect.new()
	board.color = Color("#11191b")
	board.size = viewport.size
	board.theme = game.theme
	viewport.add_child(board)

	var cards := [Catalog.create_god_heart(1), Catalog.create_gate_key(2)]
	for blueprint in Catalog.DEBUG_EVENT_CARDS:
		cards.append(Catalog._make_card(blueprint, cards.size() + 1))
	assert(cards.size() == Art.ILLUSTRATIONS.size())
	var full_cards: Array[Control] = []
	for i in cards.size():
		var cell := Control.new()
		cell.position = Vector2(310 * (i % 3), 264 * floori(i / 3.0))
		board.add_child(cell)
		full_cards.append(_add_event_card(game, cell, cards[i]))
	for i in 4:
		await process_frame
	for i in full_cards.size():
		var full := full_cards[i]
		var description := full.find_child("BattleCardDescription", true, false) as RichTextLabel
		assert(description.get_theme_color("default_color") == Color("#292b28"))
		assert(description.get_content_height() <= description.size.y)
		if cards[i].effect == "gate_key":
			assert(description.get_line_count() == 4, "Key should fit three lines plus permanent exhaust")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var path := ProjectSettings.globalize_path("res://../work/event_cards_preview.png")
		var error := viewport.get_texture().get_image().save_png(path)
		assert(error == OK)
		print(path)
	for i in cards.size():
		if cards[i].effect != "hunting_journal":
			continue
		for kill in 33:
			cards[i].kill_log.append("하수구 쥐")
		await game.card_info_tooltip.request(board, "keyword", cards[i], full_cards[i], null, Callable(), true)
		var tooltip := board.get_node("CardInfoTooltip") as Control
		assert(tooltip.size.x > 310 and board.get_global_rect().encloses(tooltip.get_global_rect()))
		assert(not is_instance_valid(tooltip._overflow_scroll))
		game.card_info_tooltip.clear()
	game.free()
	print("PASS: event illustrations, drag copies, compact cards and stacks")
	quit()


func _add_event_card(game: Main, board: Control, card: Dictionary) -> Control:
	assert(Art.applies_to(card))
	assert(not Compact.RoleMark.shows_on(card))
	assert(Compact.RoleMark.shows_on(Catalog.SPECIAL_CARDS[0]))
	assert(not Art.applies_to(Catalog.LEGENDARY_CARDS[0]))
	var full := game._card_widget(card, false, false, false, false)
	var frame := Hover.create(full)
	frame.position = Vector2(15, 15)
	board.add_child(frame)
	var body := full.get_child(0) as Art
	assert(body != null and body.illustration == Art.ILLUSTRATIONS[card.effect])
	assert(full.get_theme_stylebox("panel").bg_color == Art.PAPER)
	assert(body.get_child(0).get_theme_stylebox("panel").bg_color == Art.BAND)
	var title := full.find_child("CardTitle", true, false) as Label
	assert(title.get_theme_color("font_color") == Color.WHITE)
	var drag := full.duplicate()
	assert(drag.get_child(0).illustration == body.illustration)
	drag.free()

	for i in 2:
		var small := Compact.create(card, 1 + i, Callable(), Callable(), Callable(), null, false)
		small.position = Vector2(210, 41 + 100 * i)
		board.add_child(small)
		var face := small.get_node("CompactCardWrapper/CompactCardVisual")
		var band := face.get_node("RarityBand")
		assert(not (face is Art) and not (face is TextureRect))
		assert(not band.show_mark and band.get_theme_stylebox("panel").bg_color == Art.BAND)
		assert(small.get_theme_stylebox("panel").bg_color == Art.PAPER)
		assert(face.get_node("CompactCardName").text == card.name)
		if card.has("cost"):
			assert(face.get_node("CompactCardCost").display_text == str(card.cost))
		else:
			assert(not face.has_node("CompactCardCost"))
		if i == 1:
			assert(small.get_node("CompactCardStackBacks").band_color == Art.BAND)
	return full
