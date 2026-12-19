extends Control

var player: Control
var files: Control
var center: Control
var enemies: Control
var hand: Control
var hand_height := 265.0
const HAND_DOWN_OFFSET := 30.0
enum Layout { DEFAULT, LEFT, BOTTOM }
var preview := Layout.DEFAULT
var backdrop: TextureRect
var energy: Control
var end_turn: Control
var divider := 0.0


func set_preview(mode: Layout) -> void:
	preview = mode
	enemies.split_preview = mode != Layout.DEFAULT
	enemies.single_row = mode == Layout.BOTTOM
	if mode != Layout.LEFT:
		end_turn.offset_left = -188
		end_turn.offset_right = -24
		energy.offset_left = -151
		energy.offset_right = -61
	arrange()
	enemies._arrange.call_deferred()
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(arrange)
	arrange.call_deferred()


func arrange() -> void:
	if size.x <= 0 or size.y <= 0:
		return
	var actor_width := 250.0
	if is_instance_valid(player):
		actor_width = maxf(actor_width, player.get_combined_minimum_size().x)
	var actor_center := maxf(size.x * 0.145, actor_width * 0.5 + 12.0)
	var first_row := maxf(160.0, minf(size.y * 0.54, size.y - hand_height - 80.0))
	var player_height := maxf(139.0, player.get_combined_minimum_size().y) if is_instance_valid(player) else 139.0
	if preview == Layout.BOTTOM:
		divider = roundf(clampf(size.y * 0.28, 175, 300))
		var hand_top := size.y - hand_height + HAND_DOWN_OFFSET - 16
		var hand_width := minf(1100, size.x - 392)
		var right := size.x - 130
		var left := maxf(actor_width + 32, right - maxf(420, enemies.get_child_count() * 184))
		_place(player, Rect2(actor_center - actor_width * 0.5, (divider - player_height) * 0.5, actor_width, player_height))
		_place(enemies, Rect2(left, 26, right - left, divider - 26))
		_place(files, Rect2(8, divider, size.x - 16, maxf(100, hand_top - divider - 2)))
		_place(center, Rect2(12, hand_top, size.x - 220, 112))
		_place(hand, Rect2((size.x - hand_width) * 0.5, hand_top, hand_width, hand_height))
		queue_redraw()
		return
	if preview == Layout.LEFT:
		divider = roundf(size.x - clampf(size.x * 0.31, 300.0, size.x * 0.42))
		var rail_center := (divider + size.x) * 0.5
		var hud_x := roundf(rail_center + position.x)
		end_turn.position.x = hud_x - end_turn.size.x * 0.5
		energy.position.x = hud_x - energy.size.x * 0.5
		var player_top := size.y - 166.0 - player_height
		var hand_top := size.y - hand_height + HAND_DOWN_OFFSET - 22
		var enemy_top := clampf(player_top - 280.0, 60, 148) if enemies.get_child_count() <= 2 else 60.0
		_place(player, Rect2(roundf(rail_center - actor_width * 0.5), player_top, actor_width, player_height))
		_place(enemies, Rect2(divider + 6, enemy_top, size.x - divider - 12, maxf(1, player_top - enemy_top - 16)))
		_place(files, Rect2(8, 16, divider - 16, maxf(100, hand_top - 68)))
		_place(center, Rect2(12, hand_top - 52, divider - 24, 112))
		var width := minf(1100.0, divider - 24)
		_place(hand, Rect2((divider - width) * 0.5, hand_top, width, hand_height))
		queue_redraw()
		return
	var screen_center := size.x * 0.5
	var resource_width := maxf(160.0, 2.0 * (screen_center - actor_center) - actor_width - 32.0)
	var play_center := size.x * 0.40
	var enemy_width := clampf(size.x * 0.25, 200.0, 320.0)
	var enemy_left := size.x - enemy_width - 12.0
	var file_right := enemy_left - 24.0
	var files_left := 0.0
	var file_width := maxf(160.0, file_right - files_left)
	# Identical column widths and mirrored centers keep both sides symmetric.
	_place(player, Rect2(actor_center - actor_width * 0.5, size.y * 0.5 - player_height * 0.5, actor_width, player_height))
	_place(files, Rect2(files_left, 0, file_width, first_row))
	_place(center, Rect2(screen_center - resource_width * 0.5, first_row - 10, resource_width, 112))
	# Reserve a separate right rail even when actors and files differ vertically.
	if is_instance_valid(enemies) and enemies.get_child_count() > 2:
		# Taller formations can use the space between give-up and the resource row.
		var top := 60.0
		var bottom := minf(size.y - 156.0, size.y * 0.85)
		_place(enemies, Rect2(enemy_left, top, enemy_width, maxf(1.0, bottom - top)))
	else:
		_place(enemies, Rect2(enemy_left, size.y * 0.36, enemy_width, size.y * 0.49))
	var hand_width := minf(1100.0, maxf(0.0, minf(play_center, size.x - play_center) * 2.0 - 24.0))
	_place(hand, Rect2(play_center - hand_width * 0.5, size.y - hand_height + HAND_DOWN_OFFSET, hand_width, hand_height))


func _place(control: Control, rectangle: Rect2) -> void:
	if is_instance_valid(control):
		control.position = rectangle.position
		control.size = rectangle.size


func _draw() -> void:
	if preview == Layout.DEFAULT:
		return
	var edge := -position
	var table := Rect2(edge, Vector2(divider - edge.x, size.y - 2 * edge.y))
	if preview == Layout.BOTTOM:
		table = Rect2(edge.x, divider, size.x - 2 * edge.x, size.y - edge.y - divider)
		_draw_ledge(Rect2(edge, Vector2(table.size.x, divider - edge.y)), 0.5)
	draw_rect(table, Color("#102e2d"))
	for i in 12:
		draw_rect(table.grow(-i * 3.0), Color(0, 0, 0, 0.30 - i * 0.024), false, 3)
	for inset in [7, 11]:
		draw_rect(table.grow(-inset), Color("#92734a"), false, 1)
	for x in [table.position.x + 11, table.end.x - 11]:
		for y in [table.position.y + 11, table.end.y - 11]:
			var corner := Vector2(x, y)
			var inward := (table.get_center() - corner).sign()
			for distance in [6, 12, 18]:
				draw_rect(Rect2(corner + inward * distance - Vector2(2, 2), Vector2(4, 4)), Color("#c3a268"))
	if preview == Layout.BOTTOM:
		return
	# Sample the two sides of the regional battlefield separately for the two ledges.
	var boundary := player.position.y - 54.0
	var rail := Rect2(divider, edge.y, size.x - edge.x - divider, boundary - edge.y)
	if enemies.get_child_count() > 2:
		rail.size.y *= 0.5
		_draw_ledge(rail, 0.66)
		rail.position.y += rail.size.y
	_draw_ledge(rail, 0.86, enemies.get_child_count() <= 2)
	rail.position.y = boundary
	rail.size.y = 294.0
	draw_rect(Rect2(rail.position, Vector2(rail.size.x, table.end.y - boundary)), Color("#090f12"))
	_draw_ledge(rail, 0.22)
	draw_rect(Rect2(divider, boundary, rail.size.x, 3), Color("#101719"))
	draw_rect(Rect2(divider, edge.y, 3, table.size.y), Color("#786143"))


func _draw_ledge(area: Rect2, focus: float, lower_floor := false) -> void:
	var tex := backdrop.texture
	var source := tex.get_size()
	var crop := area.size / maxf(area.size.x / source.x, area.size.y / source.y)
	if lower_floor:
		crop *= 0.76
	var origin := (source - crop) * Vector2(focus, 0.0 if lower_floor else 0.5)
	draw_texture_rect_region(tex, area, Rect2(origin, crop), backdrop.self_modulate)

