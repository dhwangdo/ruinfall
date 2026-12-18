extends RefCounted

const BattleSpeed = preload("res://scripts/battle_animation_speed.gd")
const FRAME_WIDTH := 2
const FILL_RADIUS := 2


static func apply_style(bar: ProgressBar, label: Label) -> void:
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#2c2825")
	background.border_color = Color("#512522")
	background.set_border_width_all(FRAME_WIDTH)
	background.set_corner_radius_all(FRAME_WIDTH + FILL_RADIUS)
	bar.add_theme_stylebox_override("background", background)
	# ProgressBar normally paints the fill over the entire frame. Both layers
	# need the same inset, including at zero HP and when a hit starts at full HP.
	bar.add_theme_stylebox_override("fill", StyleBoxEmpty.new())
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#b34a42")
	fill.set_corner_radius_all(FILL_RADIUS)
	var trail := fill.duplicate() as StyleBoxFlat
	trail.bg_color = Color("#ffc382")
	bar.draw.connect(_draw_health.bind(bar, fill, trail))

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


static func _draw_health(bar: ProgressBar, fill: StyleBoxFlat, trail: StyleBoxFlat) -> void:
	var inner := Rect2(Vector2.ZERO, bar.size).grow(-FRAME_WIDTH)
	if not inner.has_area():
		return
	var previous := clampf(float(bar.get_meta("hp_trail", 0.0)), 0.0, 1.0)
	if previous > bar.ratio:
		bar.draw_style_box(trail, Rect2(inner.position, Vector2(inner.size.x * previous, inner.size.y)))
	if bar.ratio > 0:
		inner.size.x *= bar.ratio
		bar.draw_style_box(fill, inner)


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
