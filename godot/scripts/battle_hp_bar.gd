extends RefCounted

const BattleSpeed = preload("res://scripts/battle_animation_speed.gd")


static func apply_style(bar: ProgressBar, label: Label) -> void:
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#2c2825")
	background.border_color = Color("#512522")
	background.set_border_width_all(2)
	background.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", background)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#b34a42")
	fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("fill", fill)
	bar.draw.connect(_draw_damage_trail.bind(bar))

	var font := preload("res://scripts/game_fonts.gd").make(800)
	label.add_theme_font_override("font", font)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color("#351919"))
	label.add_theme_constant_override("outline_size", 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func _draw_damage_trail(bar: ProgressBar) -> void:
	if not bar.has_meta("hp_trail"):
		return
	var start := roundf(bar.size.x * bar.ratio)
	var end := roundf(bar.size.x * float(bar.get_meta("hp_trail")))
	if end > start:
		bar.draw_rect(Rect2(start, 0, end - start, bar.size.y), Color("#ffc382"))


static func set_display_hp(bar: ProgressBar, label: Label, target: int, animate: bool = true) -> void:
	var displayed := clampi(target, int(bar.min_value), int(bar.max_value))
	if int(bar.get_meta("hp_target", roundi(bar.value))) == displayed \
			and (animate or (not bar.has_meta("hp_trail") and is_equal_approx(bar.value, float(displayed)))):
		return
	var previous_tween: Tween = bar.get_meta("hp_tween") if bar.has_meta("hp_tween") else null
	if previous_tween and previous_tween.is_running():
		previous_tween.kill()
	var previous_ratio := maxf(bar.ratio, float(bar.get_meta("hp_trail", 0.0)))
	bar.remove_meta("hp_trail")
	bar.queue_redraw()
	bar.set_meta("hp_target", displayed)
	if not animate or not bar.is_inside_tree():
		bar.value = displayed
		label.text = "%d / %d" % [displayed, int(bar.max_value)]
		return
	var tween := bar.create_tween().set_speed_scale(BattleSpeed.multiplier())
	bar.set_meta("hp_tween", tween)
	var update := func(value: float) -> void:
		bar.value = value
		label.text = "%d / %d" % [roundi(value), int(bar.max_value)]
	var taking_damage := displayed < bar.value
	tween.tween_method(update, bar.value, float(displayed), 0.18 if taking_damage else 0.38) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if taking_damage:
		# Start consecutive hits at the previous trail edge.
		var draw_trail := func(ratio: float) -> void:
			bar.set_meta("hp_trail", ratio)
			bar.queue_redraw()
		draw_trail.call(previous_ratio)
		tween.tween_method(draw_trail, previous_ratio, displayed / bar.max_value, 0.20)
		tween.tween_callback(bar.remove_meta.bind("hp_trail"))
