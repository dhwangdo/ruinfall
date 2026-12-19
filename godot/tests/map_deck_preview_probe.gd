extends SceneTree

const Preview = preload("res://scripts/map_deck_preview.gd")
const View = preload("res://scripts/deck_card_view.gd")
const Catalog = preload("res://scripts/card_catalog.gd")
const EmptySlot = preload("res://scripts/deck_editor_empty_slot.gd")
const Compact = preload("res://scripts/compact_card_view.gd")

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
	_check_compact_cards()
	root.content_scale_size = Vector2i.ZERO
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var cards: Array = []
	for blueprint in Catalog.BASIC_CARDS + [Catalog.RARE_CARDS[0]]:
		var card: Dictionary = blueprint.duplicate(true)
		card.id = cards.size() + 1
		cards.append(card)
	var deck := {"name": "preview", "capacity": 25, "rare_slot_capacity": 3, "cards": cards,
		"editions": ["firstSolitaire", "quickHammer", "ambush"]}
	var ordinary := View.create(deck)
	var compact := View.create(deck, false)
	var normal_slots := (ordinary.items as Array).filter(func(i): return i.kind == "normal-slot")
	assert(normal_slots.size() == 1 and normal_slots[0].count == 22 - Catalog.BASIC_CARDS.size())
	assert(compact.items.filter(func(i): return i.kind == "normal-slot").is_empty())
	var rare_items := (compact.items as Array).filter(func(i): return i.kind == "rare-slot")
	assert(rare_items.size() == 2 and rare_items[0].slot == 0 and rare_items[1].slot == 1)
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
		var editions := panel.find_child("DeckCaseEditions", true, false) as HFlowContainer
		assert(editions.get_child_count() == 3)
		for item in editions.get_children():
			assert(item.get_child(0) is TextureRect and item.get_child(0).texture)
			assert(panel.get_global_rect().encloses(item.get_global_rect()))
		var flow: HFlowContainer = panel.find_child("DeckCards", true, false)
		var rare_slots := 0
		for child in flow.get_children():
			if child is EmptySlot:
				assert(child.slot_kind != "normal")
				if child.slot_kind == "rare":
					assert(child.count == 1)
					rare_slots += 1
		assert(rare_slots == 2)
		preview.queue_free()
		await process_frame
	var game := Game.new()
	root.add_child(game)
	await _check_titles(game)
	await _check_hand_text(game)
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


func _check_compact_cards() -> void:
	for blueprint in Catalog.BASIC_CARDS + Catalog.COMMON_CARDS + Catalog.RARE_CARDS + Catalog.PERMANENT_CARDS + Catalog.LEGENDARY_CARDS:
		var title := str(blueprint.name)
		var pixels := Compact.Face.name_size(title)
		assert(Compact.Face._width(title, pixels) <= Compact.Face.NAME_WIDTH, title)
		assert(pixels == 14 or Compact.Face._width(title, pixels + 1) > Compact.Face.NAME_WIDTH, title)
	var card := {"name": "쌍둥이 송곳니", "kind": "strike", "rarity": "common", "cost": 1}
	assert(Compact.Face.name_size(card.name) < 14)
	var stack := Compact.create(card, 12, Callable(), Callable(), false)
	root.add_child(stack)
	assert(stack.get_theme_stylebox("panel").border_width_left == 0)
	assert(stack.get_node("CompactCardStackBacks").print_art == Compact.RoleMark.SMALL_FRAMES[0])
	var label := stack.get_node("CompactCardWrapper/InventoryCardCount") as Compact.Quantity
	assert(stack.size == Vector2(82, 82) and label.text == "×12" and label.position.y > 50)
	assert(label.get_rect().end == Vector2(77, 77))
	Compact.set_display_count(stack, 2)
	assert(label.text == "×2" and stack.get_node("CompactCardStackBacks").layers == 1)
	assert(label.get_rect().end == Vector2(77, 77))
	var drag: Control = stack._make_drag_preview({"kind": "run-card"})
	assert(drag.find_child("CompactCardVisual", true, false).title == card.name)
	assert(not drag.find_child("InventoryCardCount", true, false))
	drag.free()
	Compact.set_display_count(stack, 1)
	assert(not label.visible and not stack.get_node("CompactCardStackBacks").visible)
	stack.free()


func _check_hand_text(game: Game) -> void:
	var fan := game.BattleHandFanScript.new()
	game.add_child(fan)
	var cards: Array[Control] = []
	var pool: Array = Catalog.RARE_CARDS + Catalog.COMMON_CARDS + Catalog.BASIC_CARDS
	for title in ["올인", "백스텝", "법전 뒤지기", "진압", "베기", "수비", "방패진", "예지", "치환 합금"]:
		var blueprint: Dictionary = pool.filter(func(c): return c.name == title).front()
		cards.append(game._card_widget(blueprint.duplicate(true), false, false, false))
	fan.size = Vector2(980, 265)
	fan.set_cards(cards)
	await process_frame
	for card in cards:
		var body := card.find_child("BattleCardDescription", true, false) as RichTextLabel
		var box := body.get_rect()
		var lines := _line_indices(body)
		assert(card.scale == Vector2.ONE)
		var angle := card.rotation
		var local_center: Vector2 = body.get_parent().position + box.get_center()
		assert(absf(local_center.x - card.size.x * 0.5) < 1.0)
		fan._raise_card(card)
		await process_frame
		assert(card.scale.x > 1.0 and is_zero_approx(card.rotation) and body.get_rect().is_equal_approx(box))
		assert(_line_indices(body) == lines, "Hover must preserve every line break")
		fan._lower_cards()
		assert(is_equal_approx(card.rotation, angle) and _line_indices(body) == lines)
	fan.queue_free()
	await process_frame


func _line_indices(body: RichTextLabel) -> Array[int]:
	var indices: Array[int] = []
	for i in body.get_parsed_text().length():
		indices.append(body.get_character_line(i))
	return indices


func _check_titles(game: Game) -> void:
	var widgets: Array[Control] = []
	var pool: Array = Catalog.BASIC_CARDS + Catalog.COMMON_CARDS + Catalog.RARE_CARDS + Catalog.LEGENDARY_CARDS
	for blueprint in Catalog.PERMANENT_CARDS:
		pool.append(Catalog._make_permanent_card(blueprint, 1))
	pool.append(Catalog.create_radiance_card(2))
	pool.append(Catalog.create_rock_card(3))
	pool.append(Catalog.EGG)
	pool.append(Catalog.HUNTING_JOURNAL)
	for card in pool:
		var widget := game._card_widget(card.duplicate(true), false, false, false)
		game.add_child(widget)
		widgets.append(widget)
	for frame in 4:
		await process_frame
	for index in widgets.size():
		var widget := widgets[index]
		var title := widget.find_child("CardTitle", true, false) as Label
		var title_width := title.get_theme_font("font").get_string_size(
			title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
		assert(title_width <= title.size.x, title.text)
		var body := widget.find_child("BattleCardDescription", true, false) as RichTextLabel
		assert(body.get_content_width() <= body.size.x + 1.0 and body.get_content_height() <= body.size.y + 1.0, title.text)
		var parsed := body.get_parsed_text()
		_check_description_lines(body, pool[index])
		for i in range(1, parsed.length() - 1):
			if parsed[i] == "\u2060":
				assert(body.get_character_line(i - 1) == body.get_character_line(i + 1), title.text)
		var cost := widget.find_child("CardCost", true, false) as Label
		var expected_left := 43.0 if cost else 12.0
		var face := widget.get_child(0)
		if not pool[index].has("cost"):
			assert(cost == null and face.printed_cost.is_empty(), title.text)
			assert(Compact.Face.cost_text(pool[index]).is_empty(), title.text)
		elif pool[index].cost == 0:
			assert(Compact.Face.cost_text(pool[index]) == "0", title.text)
			assert((cost.text if cost else face.printed_cost) == "0", title.text)
		if pool[index].rarity == "legendary":
			assert(widget.get_theme_stylebox("panel").border_width_left == 0)
			assert(face.sky == Compact.LegendaryArt.SKIES[pool[index].effect])
			assert(title.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER, title.text)
			assert(absf(title.get_global_rect().get_center().x - widget.get_global_rect().get_center().x) < 1.0, title.text)
			assert(title.get_theme_color("font_color") == Color("#ffda83"))
			assert(cost.get_theme_color("font_color") == Color("#d0dafe"))
			assert(title.get_global_rect().get_center().x - title_width / 2 > cost.get_global_rect().get_center().x + 10)
		elif face.arc != Compact.RoleMark.Arc.NONE or face.bookmark:
			assert(title.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER, title.text)
			assert(widget.get_theme_stylebox("panel").border_width_left == 0)
			assert(title.offset_top == 3 and title.offset_bottom == 3)
			if face.arc != Compact.RoleMark.Arc.NONE:
				assert(title.get_global_rect().position.x - widget.global_position.x >= 42.0, title.text)
				assert(cost == null)
				assert(face.printed_cost == Compact.Face.cost_text(pool[index]), title.text)
			elif cost:
				assert(cost.get_rect().get_center().y == title.get_rect().get_center().y)
		else:
			assert(title.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT, title.text)
			assert(absf(title.global_position.x - widget.global_position.x - expected_left) < 1.0, title.text)
		assert(title.get_theme_font("font") == game.CardTypefaces.CARD_BOLD)
		assert(body.get_theme_font("normal_font") == game.CardTypefaces.CARD_BODY)
		if title.text == "광채":
			assert(face.illustration == Compact.FullFace.RADIANCE)
			assert(face.arc == Compact.RoleMark.Arc.TOKEN)
			var copy := face.duplicate()
			assert(copy.illustration == face.illustration)
			copy.free()
		if title.text == "진압":
			assert(widget.get_child(0).bookmark)
			assert(title.get_theme_color("font_color") == Color("#fff9eb"))
			assert(cost.text == "3" and cost.get_theme_color("font_color") == Color("#40254c"))
			var full_width := body.size.x
			var preview: Control = widget._make_drag_preview({"kind": "battle-card", "source": "hand"})
			game.add_child(preview)
			await process_frame
			assert(preview.get_child(0).get_child(0).bookmark)
			var copy := preview.find_child("BattleCardDescription", true, false) as RichTextLabel
			assert(is_equal_approx(copy.size.x, full_width))
			assert(copy.get_parsed_text() == body.get_parsed_text())
			preview.free()
		var font := title.get_theme_font("font")
		assert(font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x <= title.size.x, title.text)
		assert(absf(body.get_global_rect().get_center().x - widget.get_global_rect().get_center().x) < 1.0, title.text)
		widget.queue_free()
	await process_frame


func _check_description_lines(body: RichTextLabel, card: Dictionary) -> void:
	var phrases: Array[String] = []
	match card.name:
		"비르고":
			assert(body.get_paragraph_count() == 2)
			phrases = ["이번 턴 동안", "마법 저항을", "2 얻습니다."]
		"분해 광선":
			assert(body.get_paragraph_count() == 1)
			phrases = ["15+ 주사위를 소모해"]
		"승부수":
			assert(body.get_paragraph_count() == 2)
			return
		"사냥 일지": phrases = ["처치할 때마다 피해가", "영구히 5 증가합니다."]
		"청동 철퇴": phrases = ["[한 번 더 공격합니다.]", "재련: [2코스트 이상]"]
		"회전 베기": phrases = ["[모든 적을 공격합니다.]"]
		"철의 노래": phrases = ["다음 턴[과 다다음 턴]", "시작 시 반복합니다.", "재련: [사용 불가 카드]"]
		"치환 합금": phrases = ["[비용이 있는 카드]"]
		"흑요석 단검": phrases = ["재련 x99: [공격 카드]"]
		_: return
	assert(body.get_theme_font_size("normal_font_size") >= 13, card.name)
	var parsed := body.get_parsed_text()
	var lines: Array[String] = []
	for i in body.get_line_count():
		var span := body.get_line_range(i)
		var line := parsed.substr(span.x, span.y - span.x).strip_edges()
		lines.append(line.replace("\u2060", "").replace("\u00a0", " ").replace("\u202f", " "))
	for phrase in phrases:
		assert(phrase in lines, "%s: %s" % [card.name, lines])
