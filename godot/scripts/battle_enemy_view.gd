extends RefCounted

const Portrait = preload("res://scripts/battle_enemy_portrait.gd")
const Intent = preload("res://scripts/battle_enemy_intent.gd")
const Fonts = preload("res://scripts/game_fonts.gd")
const BattleHPBar = preload("res://scripts/battle_hp_bar.gd")
const BattleIndicatorBadge = preload("res://scripts/battle_indicator_badge.gd")
const INTENT_WIDTH := 158.0
const INTENT_GAP := 10


static func populate(target: Button, enemy: Dictionary, state: Dictionary, statuses: Array,
		selected: Callable, _trait_text: String, crowded: bool, _choosing_target: bool) -> void:
	target.custom_minimum_size = Vector2(176, 232)
	target.focus_mode = Control.FOCUS_NONE
	target.pressed.connect(func() -> void:
		if not target.has_method("enemy_click_is_inside") or target.call("enemy_click_is_inside"):
			selected.call())
	for mode in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color.TRANSPARENT
		style.border_color = Color.TRANSPARENT
		style.set_border_width_all(2)
		style.set_corner_radius_all(5)
		style.content_margin_left = 0
		style.content_margin_right = 0
		style.content_margin_top = 0
		style.content_margin_bottom = 0
		target.add_theme_stylebox_override(mode, style)
	var inset := MarginContainer.new()
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inset.add_theme_constant_override("margin_left", 15)
	inset.add_theme_constant_override("margin_right", 15)
	inset.add_theme_constant_override("margin_top", 42 if crowded else 24)
	inset.add_theme_constant_override("margin_bottom", 20 if crowded else 10)
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target.add_child(inset)
	var contents := VBoxContainer.new()
	contents.custom_minimum_size.x = 140
	contents.add_theme_constant_override("separation", 0)
	contents.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inset.add_child(contents)
	var portrait_center := CenterContainer.new()
	portrait_center.custom_minimum_size.y = 75
	portrait_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contents.add_child(portrait_center)
	var portrait = Portrait.new()
	portrait.custom_minimum_size = Vector2(70, 75)
	portrait.configure(enemy)
	portrait_center.add_child(portrait)
	target.set_meta("enemy_portrait", portrait)
	var intent_row := BoxContainer.new()
	intent_row.name = "EnemyIntentRow"
	intent_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intent_row.alignment = BoxContainer.ALIGNMENT_CENTER
	intent_row.add_theme_constant_override("separation", INTENT_GAP)
	portrait.add_child(intent_row)
	var intent = Intent.new()
	intent.portrait_scale = 0.82 if portrait.enemy_variant == "rat" else 0.88 if portrait.enemy_variant == "goblin" else 1.0
	intent.configure(enemy, state)
	intent.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	intent.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	intent_row.add_child(intent)
	_spacer(contents, 6)
	var title := _label(str(enemy.get("name", "적")), 14, Color("#e1e7de"))
	title.name = "EnemyName"
	title.add_theme_font_override("font", Fonts.make(550))
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	contents.add_child(title)
	_spacer(contents, 4)
	var hp := ProgressBar.new()
	hp.name = "EnemyHP"
	hp.custom_minimum_size.y = 26
	hp.max_value = maxi(1, int(enemy.get("max_hp", enemy.get("hp", 1))))
	hp.value = int(enemy.get("hp", 0))
	var hp_text := _label("%d / %d" % [int(hp.value), int(hp.max_value)], 16)
	hp_text.name = "EnemyHPText"
	BattleHPBar.apply_style(hp, hp_text)
	contents.add_child(hp)
	target.set_meta("enemy_hp_bar", hp)
	target.set_meta("enemy_hp_text", hp_text)
	_spacer(contents, 6)
	var badges := HFlowContainer.new()
	badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badges.alignment = FlowContainer.ALIGNMENT_CENTER
	badges.add_theme_constant_override("v_separation", 4)
	contents.add_child(badges)
	target.set_meta("status_badges", badges)
	refresh_statuses(target, statuses)
	if crowded:
		# FlowContainer measures wrapped rows after it gets its width. Keep the
		# space for the rest of this view as attacks and statuses are consumed.
		var fit_contents := func() -> void:
			target.custom_minimum_size.y = maxf(target.custom_minimum_size.y, inset.get_combined_minimum_size().y)
		inset.minimum_size_changed.connect(fit_contents, CONNECT_DEFERRED)
		fit_contents.call_deferred()
	if not intent.effects.is_empty():
		var effects := VBoxContainer.new()
		effects.name = "EnemyIntentDescription"
		effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
		effects.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		effects.add_theme_constant_override("separation", 1)
		intent_row.add_child(effects)
		target.set_meta("intent_effects", effects)
		var parts: Array[String] = []
		for effect in intent.effects:
			parts.append(effect.text())
			effects.add_child(_effect_line(effect))
		target.set_meta("remaining_intent_description", " · ".join(parts))
		if intent.has_attack and intent.custom_minimum_size.x + INTENT_GAP + effects.get_combined_minimum_size().x > INTENT_WIDTH:
			intent_row.vertical = true
			intent_row.add_theme_constant_override("separation", 1)
	var place_intent := func() -> void:
		intent_row.size = intent_row.get_combined_minimum_size()
		var factor := minf(1.0, INTENT_WIDTH / maxf(1.0, intent_row.size.x))
		intent_row.scale = Vector2.ONE * factor
		intent_row.position = Vector2((portrait.size.x - intent_row.size.x * factor) * 0.5,
			-8.0 - intent_row.size.y * factor)
		if crowded and -intent_row.position.y > inset.get_theme_constant("margin_top"):
			inset.add_theme_constant_override("margin_top", ceili(-intent_row.position.y))
	portrait.resized.connect(place_intent)
	intent_row.minimum_size_changed.connect(place_intent, CONNECT_DEFERRED)
	place_intent.call_deferred()
	if int(enemy.get("hp", 0)) <= 0:
		target.modulate.a = 0.42


static func refresh_statuses(target: Control, statuses: Array) -> void:
	var badges = target.get_meta("status_badges", null)
	if not is_instance_valid(badges):
		return
	for child in badges.get_children():
		badges.remove_child(child)
		child.queue_free()
	badges.visible = not statuses.is_empty()
	# Four 36px badges fit the 146px HP bar without a trailing row.
	badges.add_theme_constant_override("h_separation", 0 if statuses.size() >= 4 else 8)
	for status in statuses:
		badges.add_child(BattleIndicatorBadge.create(status, 11))


static func consume_effect_description(target: Control, message: String, finished: bool) -> void:
	if not target.has_meta("intent_effects"):
		return
	var remaining: Array[String] = []
	for part in str(target.get_meta("remaining_intent_description")).split(" · ", false):
		var normalized := str(part).replace("+", "").replace(" 부여", "").replace(" ", "")
		var performed := message.replace("+", "").replace(" ", "")
		if performed.contains(normalized) or (str(part).begins_with("버리기") and message.contains("버림")):
			continue
		remaining.append(part)
	var text := "" if finished else " · ".join(remaining)
	set_effect_description(target, text)


static func set_effect_description(target: Control, text: String) -> void:
	if not target.has_meta("intent_effects"):
		return
	target.set_meta("remaining_intent_description", text)
	var effects: VBoxContainer = target.get_meta("intent_effects")
	var parts := text.split(" · ", false)
	for line in effects.get_children():
		line.visible = parts.has(line.get_meta("effect_text"))
	effects.visible = not parts.is_empty()


static func _effect_line(effect: Intent.Effect) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.set_meta("effect_text", effect.text())
	line.add_theme_constant_override("separation", 5)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if effect.icon:
		var icon := BattleIndicatorBadge.create_icon(effect.icon, 26)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(icon)
	var title := effect.title.replace("플레이어 ", "내 ")
	line.add_child(_effect_label(title, 21, effect.tint))
	if effect.amount:
		line.add_child(_effect_label(effect.amount, 24, effect.tint))
	if effect.suffix:
		line.add_child(_effect_label(effect.suffix, 18, effect.tint))
	return line


static func _effect_label(text: String, font_size: int, tint: Color) -> Label:
	var label := _label(text, font_size, tint)
	label.add_theme_font_override("font", Fonts.make(800 if font_size == 24 else 750))
	label.add_theme_color_override("font_outline_color", Intent.OUTLINE)
	label.add_theme_constant_override("outline_size", 5)
	return label


static func set_consumed_attack_hits(target: Control, count: int) -> void:
	target.set_meta("consumed_attack_hits", count)
	var row := target.find_child("EnemyIntentRow", true, false)
	if is_instance_valid(row):
		row.get_child(0).set_consumed_hits(count)


static func consume_intent(target: Control, attack_done: bool, effects_done: bool) -> void:
	target.set_meta("attack_done", bool(target.get_meta("attack_done", false)) or attack_done)
	target.set_meta("effects_done", bool(target.get_meta("effects_done", false)) or effects_done)
	var row := target.find_child("EnemyIntentRow", true, false)
	if not is_instance_valid(row):
		return
	if bool(target.get_meta("attack_done", false)):
		row.get_child(0).hide()
	var description := row.get_node_or_null("EnemyIntentDescription")
	if bool(target.get_meta("effects_done", false)) and is_instance_valid(description):
		description.hide()


static func set_display_hp(target: Control, value: int, animate: bool = true) -> void:
	if not is_instance_valid(target):
		return
	var hp := target.get_meta("enemy_hp_bar", null) as ProgressBar
	var hp_text := target.get_meta("enemy_hp_text", null) as Label
	if not is_instance_valid(hp) or not is_instance_valid(hp_text):
		return
	BattleHPBar.set_display_hp(hp, hp_text, value, animate)


static func _spacer(parent: Control, height: float) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = height
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(spacer)


static func _label(text: String, size: int, color: Color = Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
