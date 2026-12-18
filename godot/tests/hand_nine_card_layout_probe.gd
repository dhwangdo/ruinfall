extends SceneTree

const Fan = preload("res://scripts/battle_hand_fan.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var fan := Fan.new()
	root.add_child(fan)
	var cards: Array[Control] = []
	for index in 11:
		cards.append(Control.new())
	fan.set_cards(cards)
	for width in [400.0, 600.0, 980.0, 1100.0]:
		fan.size = Vector2(width, 350)
		fan._layout_cards()
		if width >= 980:
			assert(fan.layout_visible_count == 9, "Nine cards should fit a normal window")
		else:
			assert(fan.layout_visible_count < 9, "Use a smaller window on narrow screens")
		var count := 0
		var previous := Rect2()
		for card in cards:
			if not card.visible:
				continue
			count += 1
			var bounds: Rect2 = card.get_transform() * Rect2(Vector2.ZERO, card.size)
			assert(card.scale == Vector2.ONE)
			assert(bounds.position.x >= 0.0 and bounds.end.x <= width)
			assert(bounds.end.y <= fan.layout_height - Fan.Board.HAND_DOWN_OFFSET + 0.01)
			if count > 1:
				assert(previous.intersects(bounds) and previous.get_center().x < bounds.get_center().x)
			previous = bounds
		assert(count == fan.layout_visible_count)
		assert(is_equal_approx(cards[0].rotation_degrees, -Fan.HAND_ANGLE_STEP * (count - 1) * 0.5))
		assert(is_equal_approx(cards[count - 1].rotation_degrees, -cards[0].rotation_degrees))
		if width >= 980:
			assert(is_equal_approx(absf(cards[0].rotation_degrees), 16.8))
		for index in [0, count - 1]:
			fan._raise_card(cards[index])
			var raised: Rect2 = cards[index].get_transform() * Rect2(Vector2.ZERO, cards[index].size)
			assert(raised.position.x >= 0 and raised.end.x <= width + 0.5)
			assert(is_zero_approx(cards[index].rotation))
			assert(is_equal_approx(cards[index].scale.x, 1.3))
			fan._lower_cards()
	fan.queue_free()
	await process_frame
	print("PASS: full-size overlapping hand, nine-card and narrow layouts, hover bounds")
	quit()
