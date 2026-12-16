extends SceneTree

const Preview = preload("res://scripts/map_deck_preview.gd")
const View = preload("res://scripts/deck_card_view.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const EmptySlot = preload("res://scripts/deck_editor_empty_slot.gd")

class Game extends "res://scripts/main.gd":
	var keyword_requests := 0
	func _ready() -> void:
		_install_theme()
		set_process(false)
	func _request_info_tooltip(kind: String, _payload: Variant, _anchor: Control) -> void:
		if kind == "keyword":
			keyword_requests += 1


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	root.content_scale_size = Vector2i.ZERO
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var cards: Array = []
	for blueprint in Catalog.BASIC_CARDS + [Catalog.RARE_CARDS[0]]:
		var card: Dictionary = blueprint.duplicate(true)
		card.id = cards.size() + 1
		cards.append(card)
	var deck := {"name": "preview", "capacity": 25, "rare_slot_capacity": 3, "cards": cards}
	var ordinary := View.create(deck)
	var compact := View.create(deck, false)
	assert(ordinary.items.filter(func(i): return i.kind == "normal-slot").size() == 22 - Catalog.BASIC_CARDS.size())
	assert(compact.items.filter(func(i): return i.kind == "normal-slot").is_empty())
	assert(compact.items.filter(func(i): return i.kind == "rare-slot").size() == 2)
	assert(compact.items.filter(func(i): return i.kind == "card").size() == cards.size())
	var rare_only := View.create({"capacity": 20, "rare_slot_capacity": 3, "cards": [cards[-1]]}, false)
	assert(rare_only.items.filter(func(i): return i.kind == "divider").is_empty())
	for width in [1280, 640, 400]:
		root.size = Vector2i(width, 720)
		await process_frame
		var preview := Preview.new()
		root.add_child(preview)
		preview.configure(deck, Rect2(Vector2(18, 18), Vector2(90, 90)))
		for frame in range(8):
			await process_frame
		var panel: Control = preview._panel
		print("Preview window ", width, " viewport ", preview.get_viewport_rect(), " panel ", panel.get_global_rect(), " min ", panel.get_combined_minimum_size())
		assert(panel.modulate.a == 1.0)
		assert(panel.size.x <= minf(620.0, width - 24.0) + 0.1)
		assert(panel.global_position.x >= 11.9 and panel.get_global_rect().end.x <= width - 11.9)
		var flow: HFlowContainer = panel.find_child("DeckCards", true, false)
		var rare_slots := 0
		for child in flow.get_children():
			if child is EmptySlot:
				assert(child.slot_kind != "normal")
				rare_slots += int(child.slot_kind == "rare")
		assert(rare_slots == 2)
		preview.queue_free()
		await process_frame
	var game := Game.new()
	root.add_child(game)
	await _check_titles(game)
	var source := Control.new()
	game.add_child(source)
	game._show_card_hover_preview(source, cards[0], false)
	assert(is_instance_valid(game.active_card_hover_preview) and game.keyword_requests == 0)
	game._show_card_hover_preview(source, cards[0])
	assert(is_instance_valid(game.active_card_hover_preview) and game.keyword_requests == 1)
	game.queue_free()
	await process_frame
	print("PASS: map preview slots and viewport bounds, full-card preview with keyword suppression, default keyword behavior preserved")
	quit()


func _check_titles(game: Game) -> void:
	var widgets: Array[Control] = []
	var pool: Array = Catalog.BASIC_CARDS + Catalog.SPECIAL_CARDS + Catalog.RARE_CARDS + Catalog.LEGENDARY_CARDS
	for blueprint in Catalog.PERMANENT_CARDS:
		pool.append(Catalog._make_permanent_card(blueprint, 1))
	pool.append(Catalog.create_radiance_card(2))
	for card in pool:
		var widget := game._card_widget(card.duplicate(true), false, false, false, false)
		game.add_child(widget)
		widgets.append(widget)
	for frame in 4:
		await process_frame
	for widget in widgets:
		var title := widget.find_child("CardTitle", true, false) as Label
		var body := widget.find_child("BattleCardDescription", true, false) as RichTextLabel
		assert(body.get_content_width() <= body.size.x + 1.0 and body.get_content_height() <= body.size.y + 1.0, title.text)
		var parsed := body.get_parsed_text()
		for i in range(1, parsed.length() - 1):
			if parsed[i] == "\u2060":
				assert(body.get_character_line(i - 1) == body.get_character_line(i + 1), title.text)
		assert(absf(title.get_global_rect().get_center().x - widget.get_global_rect().get_center().x) < 1.0, title.text)
		var font := title.get_theme_font("font")
		assert(font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x <= title.size.x, title.text)
		widget.queue_free()
	await process_frame
