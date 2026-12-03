extends PanelContainer

class_name PortCardMechanicPreview

const CardUse = preload("res://scripts/card_use.gd")
const CardCatalog = preload("res://scripts/card_catalog.gd")
const CardKeywords = preload("res://scripts/card_keywords.gd")
const CardDescriptionFormatter = preload("res://scripts/card_description_formatter.gd")
const CardStickers = preload("res://scripts/stickers.gd")
const CardVisualScale = preload("res://scripts/card_visual_scale.gd")
const CardBackTexture = preload("res://assets/card-back-basic.png")
const BattleEnergyOrbScript = preload("res://scripts/battle_energy_orb.gd")
const ForgeBurstScript = preload("res://scripts/battle_forge_burst.gd")

const CARD_STACK_OFFSET := 22.0
const PILE_CARD_WIDTH := 122.4
const PILE_CARD_HEIGHT := 171.9
const PILE_CARD_SCALE := PILE_CARD_WIDTH / 149.6
const HAND_ANGLE_STEP := 4.2

class DemoCursor extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(32, 40)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var shape := PackedVector2Array([
			Vector2(3, 2), Vector2(3, 30), Vector2(10, 23),
			Vector2(16, 37), Vector2(22, 34), Vector2(16, 21), Vector2(27, 21),
		])
		draw_colored_polygon(shape, Color.WHITE)
		shape.append(shape[0])
		draw_polyline(shape, Color("#18231e"), 2.0, true)


var source_card: Dictionary = {}
var tooltip_theme: Theme
var full_card_builder: Callable = Callable()
var _missing_builder_reported := false
var modes: Array[String] = []
var mode_index := 0
var stage: Control
var moving_card: Control
var drag_cursor: Control
var resource_label: Label
var stars_container: Control
var pile_positions: Array[Vector2] = [Vector2(124.4, 24.0), Vector2(258.8, 24.0), Vector2(393.2, 24.0)]
var legal_drop_highlights: Array[PanelContainer] = []
var drop_highlights: Array[PanelContainer] = []
var pile_face_widgets: Array[Control] = []
var hand_position := Vector2(245.2, 412.0)


static func supports(card: Dictionary) -> bool:
	var effect := str(card.get("effect", ""))
	if effect == "odin_spear":
		return false
	var keywords := CardKeywords.tooltip_sections(card, CardDescriptionFormatter.format_markup(card))
	return keywords.any(func(section): return section.title in ["재련", "★"])


func configure(card: Dictionary, theme_for_tooltips: Theme, card_builder: Callable = Callable()) -> void:
	source_card = card.duplicate(true)
	tooltip_theme = theme_for_tooltips
	full_card_builder = card_builder
	modes.clear()
	var effect := str(source_card.get("effect", ""))
	if effect != "odin_spear":
		var keywords := CardKeywords.tooltip_sections(source_card, CardDescriptionFormatter.format_markup(source_card))
		if keywords.any(func(section): return section.title == "재련"):
			modes.append("forge")
		if keywords.any(func(section): return section.title == "★"):
			modes.append("star")


func _ready() -> void:
	custom_minimum_size = Vector2(680, 680)
	size = custom_minimum_size
	z_index = 250
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#111512")
	panel_style.border_color = Color("#b84750")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(7)
	panel_style.content_margin_left = 0
	panel_style.content_margin_top = 0
	panel_style.content_margin_right = 0
	panel_style.content_margin_bottom = 0
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	panel_style.shadow_size = 12
	panel_style.shadow_offset = Vector2(0, 4)
	add_theme_stylebox_override("panel", panel_style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)
	var board_frame := PanelContainer.new()
	var board_style := StyleBoxFlat.new()
	board_style.bg_color = Color("#263d35")
	board_style.border_color = Color("#676a5a")
	board_style.set_border_width_all(2)
	board_style.set_corner_radius_all(6)
	board_frame.add_theme_stylebox_override("panel", board_style)
	margin.add_child(board_frame)
	stage = Control.new()
	stage.custom_minimum_size = Vector2(648, 648)
	stage.clip_contents = true
	board_frame.add_child(stage)
	_build_stage()
	call_deferred("_cycle_examples")


func _make_card_back() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(PILE_CARD_WIDTH, PILE_CARD_HEIGHT)
	panel.size = Vector2(PILE_CARD_WIDTH, PILE_CARD_HEIGHT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#fbfaf5")
	style.border_color = Color("#454545")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 4
	style.content_margin_top = 4
	style.content_margin_right = 4
	style.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", style)
	panel.clip_contents = true
	var pattern := TextureRect.new()
	pattern.texture = CardBackTexture
	pattern.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pattern.stretch_mode = TextureRect.STRETCH_SCALE
	pattern.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(pattern)
	return panel


func _build_stage() -> void:
	var face_size := Vector2(PILE_CARD_WIDTH, PILE_CARD_HEIGHT)
	var top_card_y := 2.0 * CARD_STACK_OFFSET
	for index in range(3):
		var pile := Control.new()
		pile.position = pile_positions[index]
		pile.custom_minimum_size = Vector2(PILE_CARD_WIDTH, top_card_y + PILE_CARD_HEIGHT + CARD_STACK_OFFSET)
		pile.size = pile.custom_minimum_size
		pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(pile)
		for depth in range(2):
			var back := _make_card_back()
			back.position = Vector2(0, depth * CARD_STACK_OFFSET)
			pile.add_child(back)
		var face := _demo_pile_card(_sample_pile_card(index, modes[mode_index] if not modes.is_empty() else ""))
		face.position = Vector2(0, top_card_y)
		var legal_highlight := PanelContainer.new()
		legal_highlight.position = Vector2(0, top_card_y)
		legal_highlight.size = face_size
		legal_highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
		legal_highlight.visible = false
		var legal_style := StyleBoxFlat.new()
		legal_style.bg_color = Color(1.0, 0.68, 0.16, 0.03)
		legal_style.border_color = Color("#ef8129")
		legal_style.set_border_width_all(2)
		legal_style.set_corner_radius_all(5)
		legal_highlight.add_theme_stylebox_override("panel", legal_style)
		legal_drop_highlights.append(legal_highlight)
		pile.add_child(face)
		pile_face_widgets.append(face)
		pile.add_child(legal_highlight)
		var highlight := PanelContainer.new()
		highlight.position = Vector2(0, top_card_y)
		highlight.size = face_size
		highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
		highlight.visible = false
		var highlight_style := StyleBoxFlat.new()
		highlight_style.bg_color = Color(1.0, 0.72, 0.20, 0.10)
		highlight_style.border_color = Color("#f0c646")
		highlight_style.set_border_width_all(3)
		highlight_style.set_corner_radius_all(5)
		highlight.add_theme_stylebox_override("panel", highlight_style)
		pile.add_child(highlight)
		drop_highlights.append(highlight)

	var hand_left := _demo_card(CardCatalog.BASIC_CARDS[0].duplicate(true))
	hand_left.position = Vector2(124.0, 419.0)
	hand_left.pivot_offset = Vector2(149.6 * 0.5, 210.1)
	hand_left.rotation = deg_to_rad(-HAND_ANGLE_STEP)
	hand_left.z_index = 1
	stage.add_child(hand_left)

	var hand_right := _demo_card(CardCatalog.BASIC_CARDS[6].duplicate(true))
	hand_right.position = Vector2(366.0, 419.0)
	hand_right.pivot_offset = Vector2(149.6 * 0.5, 210.1)
	hand_right.rotation = deg_to_rad(HAND_ANGLE_STEP)
	hand_right.z_index = 3
	stage.add_child(hand_right)

	var resource_cluster := Control.new()
	resource_cluster.position = Vector2(520.0, 444.0)
	resource_cluster.size = Vector2(116.0, 118.0)
	resource_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(resource_cluster)
	var energy_orb := BattleEnergyOrbScript.new()
	energy_orb.configure(3, 3)
	energy_orb.position = Vector2(14.0, 0.0)
	energy_orb.custom_minimum_size = Vector2(88.0, 88.0)
	energy_orb.size = Vector2(88.0, 88.0)
	energy_orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resource_cluster.add_child(energy_orb)
	stars_container = Control.new()
	stars_container.position = Vector2(-4.0, 92.0)
	stars_container.size = Vector2(124.0, 24.0)
	stars_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resource_cluster.add_child(stars_container)
	resource_label = _stage_label("★ 2", Vector2(-999, -999), Vector2(1, 1))
	resource_label.visible = false
	stage.add_child(resource_label)
	_set_demo_stars(2)

	moving_card = _demo_card(source_card)
	moving_card.position = hand_position
	moving_card.z_index = 5
	stage.add_child(moving_card)
	drag_cursor = DemoCursor.new()
	drag_cursor.position = hand_position + Vector2(90, 20)
	drag_cursor.visible = false
	drag_cursor.z_index = 10
	stage.add_child(drag_cursor)


func _set_demo_stars(count: int) -> void:
	if is_instance_valid(resource_label):
		resource_label.text = "★ %d" % count
	if not is_instance_valid(stars_container):
		return
	for child in stars_container.get_children():
		stars_container.remove_child(child)
		child.queue_free()
	for i in range(maxi(0, count)):
		var star := Label.new()
		star.text = "★"
		star.size = Vector2(20, 24)
		star.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		star.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.add_theme_font_size_override("font_size", 18)
		# First star consumed is the temporary turn-start pink star, matching real combat.
		var is_temp := (count == 2 and i == 0)
		star.add_theme_color_override("font_color", Color("#ff70bd") if is_temp else Color("#f0c646"))
		star.position = Vector2(62.0 - float(count) * 8.0 + float(i) * 16.0, 0.0)
		stars_container.add_child(star)


func _cycle_examples() -> void:
	if modes.is_empty():
		return
	while is_inside_tree():
		var cycle_started := Time.get_ticks_msec()
		var mode := modes[mode_index]
		for index in range(pile_face_widgets.size()):
			_replace_pile_face(index, _sample_pile_card(index, mode))
		_replace_moving_card(_example_card_for_mode(mode), false)
		_set_drop_targets_hidden()
		moving_card.visible = true
		moving_card.position = hand_position
		drag_cursor.position = hand_position + Vector2(76, 20)
		drag_cursor.visible = false
		_set_demo_stars(2)
		await get_tree().create_timer(0.45).timeout
		if not is_inside_tree():
			return
		if mode == "forge":
			await _move_card_to(_pile_flight_position(2), 2, mode, -1, true)
			if not is_inside_tree():
				return
			_set_demo_stars(1)
			_replace_moving_card(_forged_card(), true)
			if str(source_card.get("effect", "")) == "exchange":
				_replace_pile_face(2, _exchanged_target_card())
			_play_demo_forge_burst(moving_card)
			drag_cursor.visible = false
			await get_tree().create_timer(1.55).timeout
		else:
			var first_file_position: Vector2 = _pile_flight_position(0)
			await _move_card_to(first_file_position, 0, mode, -1, true)
			if not is_inside_tree():
				return
			_set_demo_stars(1)
			await get_tree().create_timer(0.35).timeout
			if not is_inside_tree():
				return
			await _move_card_to(_pile_flight_position(2), 2, mode, 0, true)
			if not is_inside_tree():
				return
			_set_demo_stars(0)
			drag_cursor.visible = false
			await get_tree().create_timer(1.25).timeout
		if not is_inside_tree():
			return
		moving_card.position = hand_position
		moving_card.visible = false
		await get_tree().create_timer(0.9).timeout
		if not is_inside_tree():
			return
		moving_card.visible = true
		mode_index = (mode_index + 1) % modes.size()
		var elapsed := float(Time.get_ticks_msec() - cycle_started) / 1000.0
		await get_tree().create_timer(maxf(0.0, 5.6 - elapsed)).timeout


func _move_card_to(destination: Vector2, target_pile: int, mode: String, source_pile := -1, to_pile_scale := true) -> void:
	for index in range(legal_drop_highlights.size()):
		legal_drop_highlights[index].visible = index != source_pile and _can_demo_drop(mode, index)
	for index in range(drop_highlights.size()):
		drop_highlights[index].visible = index == target_pile
	drag_cursor.visible = true
	var target_scale := Vector2.ONE * (PILE_CARD_SCALE if to_pile_scale else 1.0)
	var move := create_tween()
	move.set_parallel(true)
	move.tween_property(moving_card, "position", destination, 0.72) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	move.tween_property(moving_card, "scale", target_scale, 0.72) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	move.tween_property(drag_cursor, "position", destination + Vector2(76, 18), 0.72) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await move.finished
	_set_drop_targets_hidden()


func _play_demo_forge_burst(target: Control) -> void:
	if not is_instance_valid(target) or not is_inside_tree():
		return
	var burst := ForgeBurstScript.new()
	add_child(burst)
	burst.configure(target, false)
	burst.finished.connect(func(_cancelled: bool) -> void:
		if is_instance_valid(burst):
			burst.queue_free()
	, CONNECT_ONE_SHOT)
	burst.play()


func _pile_flight_position(index: int) -> Vector2:
	var face := pile_face_widgets[index]
	var pile := face.get_parent() as Control
	return pile.position + face.position + Vector2(0, CARD_STACK_OFFSET)


func _set_drop_targets_hidden() -> void:
	for highlight in legal_drop_highlights:
		highlight.visible = false
	for highlight in drop_highlights:
		highlight.visible = false


func _can_demo_drop(mode: String, index: int) -> bool:
	var moving := _example_card_for_mode(mode)
	var target := _sample_pile_card(index, mode)
	if mode == "star":
		var rule := str(moving.get("solitaire_rule", ""))
		if rule == "top":
			return str(target.get("solitaire_rule", "")) == "bottom"
		if rule == "spell":
			return str(target.get("solitaire_rule", "")) == "spell" \
				and target.has("cost") and int(target.get("cost", -1)) == int(moving.get("cost", -2)) + 1
		return true
	if str(moving.get("effect", "")) in ["astronomy_research", "necromancy_research", "odin_spear"]:
		return false
	if str(moving.get("effect", "")) == "obsidian_dagger":
		return str(target.get("kind", "")) == "strike"
	if bool(moving.get("forged", false)):
		return false
	if not target.has("cost"):
		return false
	var target_cost := CardStickers.card_energy_cost(target)
	var forge_target_matches := false
	match str(moving.get("forge_target_name", "")):
		"소멸 카드":
			forge_target_matches = bool(target.get("exhaust", false))
		"사용 불가 카드":
			forge_target_matches = not CardUse.is_playable(target)
		_:
			forge_target_matches = str(moving.get("forge_target_name", "")) != "" \
				and str(moving.get("forge_target_name", "")) == str(target.get("name", ""))
	return (moving.has("forge_cost") and int(moving.get("forge_cost", -1)) == target_cost) \
		or (moving.has("forge_costs") and moving.get("forge_costs", []).has(target_cost)) \
		or bool(moving.get("forge_any", false)) or forge_target_matches


func _replace_moving_card(card: Dictionary, at_pile_scale := false) -> void:
	var old_position := moving_card.position if is_instance_valid(moving_card) else hand_position
	if is_instance_valid(moving_card):
		moving_card.queue_free()
	moving_card = _demo_pile_card(card) if at_pile_scale else _demo_card(card)
	moving_card.position = old_position
	moving_card.z_index = 5
	stage.add_child(moving_card)
	if is_instance_valid(drag_cursor):
		stage.move_child(drag_cursor, stage.get_child_count() - 1)


func _replace_pile_face(index: int, card: Dictionary) -> void:
	var old_widget := pile_face_widgets[index]
	var pile := old_widget.get_parent()
	if is_instance_valid(pile):
		pile.remove_child(old_widget)
	old_widget.queue_free()
	var new_widget := _demo_pile_card(card)
	new_widget.position = Vector2(0, 2.0 * CARD_STACK_OFFSET)
	if is_instance_valid(pile):
		pile.add_child(new_widget)
		if index < legal_drop_highlights.size() and is_instance_valid(legal_drop_highlights[index]):
			pile.move_child(legal_drop_highlights[index], pile.get_child_count() - 1)
		if index < drop_highlights.size() and is_instance_valid(drop_highlights[index]):
			pile.move_child(drop_highlights[index], pile.get_child_count() - 1)
	pile_face_widgets[index] = new_widget


func _demo_pile_card(card: Dictionary) -> Control:
	var widget := _demo_card(card)
	widget.custom_minimum_size = Vector2(PILE_CARD_WIDTH, PILE_CARD_HEIGHT)
	widget.size = Vector2(PILE_CARD_WIDTH, PILE_CARD_HEIGHT)
	CardVisualScale.apply(widget, PILE_CARD_SCALE)
	widget.pivot_offset = Vector2.ZERO
	widget.set_deferred("size", CardVisualScale.BASE_SIZE)
	return widget


func _sample_pile_card(index: int, mode: String = "") -> Dictionary:
	var candidate: Dictionary = {}
	var target_effect := ""
	var target_name := ""
	var moving := _example_card_for_mode(mode)
	if mode == "forge" or (mode == "" and modes.has("forge")):
		if index == 0:
			target_effect = "defend"
		elif index == 1:
			target_effect = "strike"
		else:
			candidate = _find_forge_target(moving).duplicate(true)
	else:
		if index == 0:
			target_effect = "defend"
		elif index == 1:
			target_name = CardCatalog.RULER_COMPASS_NAME
		else:
			target_name = CardCatalog.TRAILBLAZING_SLASH_NAME
	if candidate.is_empty():
		for cards in [CardCatalog.BASIC_CARDS, CardCatalog.SPECIAL_CARDS,
				CardCatalog.RARE_CARDS, CardCatalog.LEGENDARY_CARDS]:
			for card in cards:
				if (target_effect != "" and str(card.get("effect", "")) == target_effect) \
						or (target_name != "" and str(card.get("name", "")) == target_name):
					candidate = card.duplicate(true)
					break
			if not candidate.is_empty():
				break
	if candidate.is_empty():
		candidate = CardCatalog.BASIC_CARDS[index % CardCatalog.BASIC_CARDS.size()].duplicate(true)
	candidate["id"] = -91100 - index
	candidate["revealed"] = true
	return candidate


func _exchanged_target_card() -> Dictionary:
	var moving := _example_card_for_mode("forge")
	var target := _find_forge_target(moving).duplicate(true)
	target["cost"] = CardStickers.card_energy_cost(moving)
	return target


func _example_card_for_mode(mode: String) -> Dictionary:
	if mode == "star":
		var strike := CardCatalog.BASIC_CARDS[0].duplicate(true)
		strike["id"] = -91200
		strike["revealed"] = true
		return strike
	for cards in [CardCatalog.BASIC_CARDS, CardCatalog.SPECIAL_CARDS,
			CardCatalog.RARE_CARDS, CardCatalog.LEGENDARY_CARDS]:
		for card in cards:
			if str(card.get("effect", "")) == str(source_card.get("effect", "")) \
					and str(card.get("name", "")) == str(source_card.get("name", "")):
				var blueprint: Dictionary = card.duplicate(true)
				blueprint["forged"] = false
				blueprint["forge_costs_completed"] = []
				return blueprint
	var fallback := source_card.duplicate(true)
	fallback["forged"] = false
	fallback["forge_costs_completed"] = []
	return fallback


func _forged_card() -> Dictionary:
	var result := _example_card_for_mode("forge")
	var description := str(result.get("description", ""))
	if str(result.get("effect", "")) == "exchange":
		result["cost"] = CardStickers.card_energy_cost(_find_forge_target(result))
	if result.has("upgraded_value"):
		var before := int(result.get("value", 0))
		var after := int(result.get("upgraded_value", before))
		result["value"] = after
		description = description.replace("%d[%d]" % [before, after], str(after))
	if str(result.get("effect", "")) == "obsidian_dagger":
		var completed_forges: Array = result.get("forge_costs_completed", []).duplicate()
		completed_forges.append(completed_forges.size() + 1)
		result["forge_costs_completed"] = completed_forges
	elif str(result.get("effect", "")) == "spinning_slash":
		result["use_mode"] = "untargeted"
	result["description"] = description
	result["forged"] = true
	return result


func _find_forge_target(card: Dictionary) -> Dictionary:
	var candidates: Array[Dictionary] = []
	candidates.append_array(CardCatalog.BASIC_CARDS)
	candidates.append_array(CardCatalog.SPECIAL_CARDS)
	candidates.append_array(CardCatalog.RARE_CARDS)
	candidates.append_array(CardCatalog.LEGENDARY_CARDS)
	var effect := str(card.get("effect", ""))
	for candidate in candidates:
		if str(card.get("forge_target_name", "")) == "소멸 카드" and bool(candidate.get("exhaust", false)):
			return candidate
		if str(card.get("forge_target_name", "")) == "사용 불가 카드" and not CardUse.is_playable(candidate):
			return candidate
		if card.has("forge_cost") and int(candidate.get("cost", -1)) == int(card.get("forge_cost", -2)):
			return candidate
		if card.has("forge_costs") and card.get("forge_costs", []).has(int(candidate.get("cost", -1))):
			return candidate
		if bool(card.get("forge_any", false)) and candidate.has("cost"):
			return candidate
		if effect == "obsidian_dagger" and str(candidate.get("kind", "")) == "strike":
			return candidate
	return CardCatalog.BASIC_CARDS[0]


func _demo_card(card: Dictionary) -> Control:
	var demo := card.duplicate(true)
	demo["id"] = int(demo.get("id", -91000))
	demo["revealed"] = true
	if not full_card_builder.is_valid():
		if not _missing_builder_reported:
			push_error("PortCardMechanicPreview requires a full-card builder in configure().")
			_missing_builder_reported = true
		return _empty_card_widget()
	var built: Variant = full_card_builder.call(demo)
	if not (built is Control):
		if not _missing_builder_reported:
			push_error("PortCardMechanicPreview full-card builder must return a Control.")
			_missing_builder_reported = true
		return _empty_card_widget()
	var widget := built as Control
	var measured_size := widget.get_combined_minimum_size()
	if measured_size.x > 0.0 and measured_size.y > 0.0:
		widget.size = measured_size
	_disable_card_input(widget)
	return widget


func _empty_card_widget() -> Control:
	var empty := Control.new()
	empty.custom_minimum_size = Vector2(149.6, 210.1)
	empty.size = empty.custom_minimum_size
	return empty


func _disable_card_input(node: Node) -> void:
	if node is Control:
		var control := node as Control
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		control.tooltip_text = ""
	for child in node.get_children():
		_disable_card_input(child)


func _stage_label(text: String, at: Vector2, dimensions: Vector2) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.size = dimensions
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color("#e8e5dd"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
