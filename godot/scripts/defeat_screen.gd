extends "res://scripts/title_screen.gd"

const Avatar = preload("res://scripts/player_tile_art.gd")
const Location = preload("res://scripts/location_title.gd")
const Storage = preload("res://scripts/deck_storage_service.gd")
const Editions = preload("res://scripts/deck_edition_list.gd")
const GOLD := Color("#e8cd95")
const IVORY := Color("#eee7d9")
const START_DELAY := 3.5
const SPEED := 44.0
signal title_requested
signal preview_cleared

var card_builder: Callable
var _avatar: Texture2D
var _decks: Array
var _active := -1
var _place: String
var _reason: String
var _stats: Dictionary
var _scroll := ScrollContainer.new()
var _rolling := true
var _distance := 0.0
var _tail: Control
var _touch_index := -1
var _touch_origin := 0.0
var _glow := GradientTexture2D.new()
var _seconds := 0.0


func _init(state: Dictionary, reason: String) -> void:
	defeat = true
	_avatar = Avatar.texture_for(state.get("player_avatar", "human"))
	# Only the final deck lists outlive the run. No map, combat piles or save.
	_decks = state.get("owned_decks", [])
	for i in _decks.size():
		if _decks[i].id == state.get("active_deck_id", ""):
			_active = i
	var region := Location.location_at(state)
	if region > 0 and region < Location.REGION_NAMES.size():
		_place = "%d지역  ·  %s" % [region, Location.REGION_NAMES[region]]
	elif region == Location.GATEWAY:
		_place = "관문"
	else:
		_place = "???"
	_reason = reason if not reason.is_empty() else "탐험 도중 쓰러졌습니다."
	_stats = {
		"이동": "%d번" % state.get("steps_taken", 0),
		"발견한 덱": "%d개" % _discovered_decks(state),
		"전투 승리": "%d회" % state.get("defeated_enemies", []).size(),
		"카드 사용": "%d번" % state.get("cards_played", 0),
		"입힌 피해": str(state.get("damage_dealt", 0)),
		"탐험 턴": "%d턴" % state.get("map_turn", 0),
	}


static func _discovered_decks(state: Dictionary) -> int:
	# Original spawn tiles survive pickup, destruction and dropping the same deck again.
	var world: Dictionary = state.get("overworld_map", {}) if state.get("in_time_room", false) else state.get("map", {})
	var count := 1 if state.get("time_room_generated", false) else 0
	for tile in world.get("floor_deck_spawn_positions", []):
		if Location.MapRules.has_direct_sight_history(world, tile):
			count += 1
	return count


func _ready() -> void:
	super._ready()
	_glow.gradient = Gradient.new()
	_glow.gradient.colors = PackedColorArray([Color("#da845736"), Color("#a5463200")])
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(0.5, 1.0)
	texture_filter = TEXTURE_FILTER_NEAREST
	_scroll.name = "Credits"
	_scroll.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_scroll.offset_bottom = -94
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_started.connect(_pause)
	add_child(_scroll)
	_scroll.get_v_scroll_bar().modulate = Color(GOLD, 0.5)
	_add_edge_fade(true)
	_add_edge_fade(false)
	_center.reparent(_scroll, false)
	_center.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	_center.size_flags_horizontal = SIZE_EXPAND_FILL
	_center.size_flags_vertical = SIZE_EXPAND_FILL
	menu.custom_minimum_size.x = 760
	var sky := Control.new()
	menu.add_theme_constant_override("separation", 32)
	sky.custom_minimum_size.y = 182
	menu.add_child(sky)
	menu.move_child(sky, 0)
	menu.add_child(_line(_place, 23, GOLD, "Place"))
	menu.add_child(_line(_reason, 21, IVORY, "Reason"))
	_add_divider(menu)
	var stats := VBoxContainer.new()
	stats.name = "Stats"
	stats.add_theme_constant_override("separation", 46)
	menu.add_child(stats)
	for caption in _stats:
		var entry := VBoxContainer.new()
		entry.name = caption
		entry.add_theme_constant_override("separation", 10)
		entry.add_child(_line(caption, 19, GOLD, "Caption"))
		entry.add_child(_line(_stats[caption], 31, IVORY, "Value"))
		stats.add_child(entry)
	if _active >= 0:
		_add_deck(_decks[_active], true)
	for i in _decks.size():
		if i != _active:
			_add_deck(_decks[i], false)
	_tail = Control.new()
	menu.add_child(_tail)
	_scroll.resized.connect(_resize_tail)
	_resize_tail()

	var footer := HBoxContainer.new()
	footer.name = "Actions"
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	footer.offset_top = -74
	footer.offset_bottom = -22
	add_child(footer)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_value): preview_cleared.emit())
	var home := _menu_button("메인 화면으로", _leave_credits, true)
	footer.add_child(home)
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#271a19") if state == "normal" else Color("#442722")
		style.border_color = Color("#a86756") if state == "normal" else Color("#eba185")
		style.set_border_width_all(1)
		style.set_corner_radius_all(3)
		home.add_theme_stylebox_override(state, style)
	for section in [_scroll, footer]:
		section.modulate.a = 0.0
		section.create_tween().tween_property(section, "modulate:a", 1.0, 0.65).set_delay(0.55)
	footer.hide()
	set_process_input(false)
	var intro := create_tween()
	intro.tween_callback(footer.show).set_delay(0.55)
	intro.tween_callback(set_process_input.bind(true))


func _leave_credits() -> void:
	set_process_input(false)
	_pause()
	preview_cleared.emit()
	title_requested.emit()


func _resize_tail() -> void:
	_tail.custom_minimum_size.y = _scroll.size.y * 0.36


func _add_edge_fade(top: bool) -> void:
	var shade := GradientTexture2D.new()
	shade.gradient = Gradient.new()
	var bg := TileArt.void_background_color()
	shade.gradient.colors = PackedColorArray([bg, Color(bg, 0)])
	shade.fill_from = Vector2.ZERO if top else Vector2.DOWN
	shade.fill_to = Vector2.DOWN if top else Vector2.ZERO
	var edge := TextureRect.new()
	edge.mouse_filter = MOUSE_FILTER_IGNORE
	edge.texture = shade
	edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(edge)
	edge.set_anchors_and_offsets_preset(PRESET_TOP_WIDE if top else PRESET_BOTTOM_WIDE)
	edge.offset_top = 0 if top else -164
	edge.offset_bottom = 56 if top else -94
	edge.offset_right = -10


func _add_deck(deck: Dictionary, active: bool) -> void:
	var block := VBoxContainer.new()
	block.name = "ActiveDeck" if active else "OwnedDeck"
	block.add_theme_constant_override("separation", 12)
	menu.add_child(block, true)
	_add_divider(block)
	var cards: Array = deck.get("cards", [])
	block.add_child(_line("마지막 사용 덱" if active else "보유 덱", 18, GOLD, "Heading"))
	block.add_child(_line("「%s」   %d / %d장" % [deck.name, Storage.DeckEditorRules.used_slots(cards), deck.capacity], 24, IVORY, "DeckName"))
	var editions := Editions.build(deck.get("editions", []), deck.get("edition_colors", {}), TYPEFACE, 17, GOLD, 10)
	editions.name = "Editions"
	editions.alignment = FlowContainer.ALIGNMENT_CENTER
	block.add_child(editions)
	var flow := HFlowContainer.new()
	flow.name = "Cards"
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 12)
	block.add_child(flow)
	for group in Storage.group_cards(cards):
		flow.add_child(card_builder.call(Storage.group_representative(group), group.ids.size()))
	if cards.is_empty():
		flow.add_child(_line("빈 덱", 19, IVORY, "Empty"))


func _line(caption: String, pixels: int, tint: Color, node_name: String) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", TYPEFACE)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", tint)
	return label


func _add_divider(parent: Container) -> void:
	var divider := Control.new()
	divider.custom_minimum_size.y = 54
	divider.draw.connect(_draw_divider.bind(divider))
	parent.add_child(divider)


func _draw_divider(bar: Control) -> void:
	var mid := bar.size * 0.5
	for side in [-1, 1]:
		bar.draw_line(mid + Vector2(side * 15, 0), mid + Vector2(side * 139, 0), Color("#6f5042"))
	bar.draw_set_transform(mid, PI / 4)
	bar.draw_rect(Rect2(-4, -4, 8, 8), GOLD)


func _process(delta: float) -> void:
	super._process(delta)
	_seconds += delta
	if _rolling and _seconds >= START_DELAY:
		_distance += delta * SPEED
		_scroll.scroll_vertical = int(_distance)
		if _at_end():
			_pause()


func _draw() -> void:
	super._draw()
	var t := clampf(_seconds / 2.4, 0.0, 1.0)
	var fall := 1.0 - pow(1.0 - t, 3)
	var mid := _title.global_position - global_position + Vector2(_title.size.x * 0.5, -78)
	mid.y += lerpf(-310.0, 0.0, fall) + 4 * sin(_seconds * 1.6)
	var width := lerpf(142.0, 64.0, fall)
	draw_texture_rect(_glow, Rect2(mid - Vector2(190, 160), Vector2(380, 320)), false)
	# Rising sparks keep the sense of falling once the portrait settles.
	for i in 28:
		var phase := fposmod(i * 0.618 + (_seconds + fall * 2) * (0.16 + 0.025 * (i % 6)), 1.0)
		var x := (1 if i % 2 else -1) * (32 + (i * 37) % 112)
		var pos := mid + Vector2(x, 62 - 220 * phase)
		draw_line(pos, pos + Vector2.UP * (3 + 18 * (1 - fall)), Color(GOLD, 0.55 * sin(phase * PI)), 1.5)
	draw_set_transform(mid, -0.4 * (1 - fall) + 0.06 * sin(_seconds))
	draw_texture_rect(_avatar, Rect2(-width / 2, -width / 2, width, width), false)


func _at_end() -> bool:
	var bar := _scroll.get_v_scroll_bar()
	return bar.value >= bar.max_value - bar.page - 1


func _pause() -> void:
	_rolling = false


func _toggle_roll() -> void:
	if _rolling:
		_pause()
		return
	if _at_end():
		_scroll.scroll_vertical = 0
		_seconds = 2.4
	_distance = _scroll.scroll_vertical
	_rolling = true


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _scroll.get_global_rect().has_point(event.position):
		_pause()
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var direction := -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
			var amount: float = event.factor if event.factor > 0 else 1.0
			_scroll.scroll_vertical += roundi(direction * 76 * amount)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		if event.pressed and _touch_index < 0 and _scroll.get_global_rect().has_point(event.position):
			_pause()
			_touch_index = event.index
			_touch_origin = event.position.y + _scroll.scroll_vertical
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_scroll.scroll_vertical = roundi(_touch_origin - event.position.y)
		get_viewport().set_input_as_handled()
	elif event is InputEventPanGesture:
		_pause()
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN, KEY_HOME, KEY_END:
				_pause()
				var steps := {KEY_UP: -48, KEY_DOWN: 48, KEY_PAGEUP: -_scroll.size.y * 0.8,
					KEY_PAGEDOWN: _scroll.size.y * 0.8, KEY_HOME: -menu.size.y, KEY_END: menu.size.y}
				_scroll.scroll_vertical += int(steps[event.keycode])
			KEY_SPACE:
				if not event.echo:
					_toggle_roll()
			_:
				return
		get_viewport().set_input_as_handled()
