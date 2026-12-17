extends RefCounted

const Rules = preload("res://scripts/gold_thread.gd")
const DETAILS = preload("res://assets/terrain/thread_details.png")
# Each incision has a second frame for the closed loop.
const MARKS := {Rules.SIGIL: 1, "rare": 5}
const KEY_CUTS := [3, 7, 9]
const PULL_DURATION := 0.38
const GOLD := Color("#ffd553")
const RED := Color("#d54936")
const SHADOW := Color("#42251a", 0.88)


static func draw_board(view, layer: CanvasItem, room: Dictionary, seen: Dictionary) -> void:
	var spool: Vector2i = room.spool
	var size: float = view.tile_size
	var active: bool = view.player_position == room.path.back()
	if active:
		_draw_thread(view, layer, room, 0.0)
	var key_number := 0
	for pos: Vector2i in room.items:
		# Keep each key at its original angle when more of the room comes into sight.
		var kind: String = room.items[pos]
		var index: int
		if kind == "key":
			index = KEY_CUTS[key_number]
			key_number += 1
		else:
			index = MARKS[kind]
		if not view._can_draw_tile(pos, seen):
			continue
		if Rules.inside(room, pos):
			index += 1
		_detail(layer, view._snapped_cell_rect(pos), index)
	if view._can_draw_tile(spool, seen):
		var home: Rect2 = view._snapped_cell_rect(spool)
		if view.player_position == spool:
			home = home.grow(-size * 0.17)
			home.position += Vector2(-0.33, 0.22) * size
		_detail(layer, home, 0)


static func _detail(layer: CanvasItem, rect: Rect2, index: int) -> void:
	var side := DETAILS.get_height()
	layer.draw_texture_rect_region(DETAILS, rect, Rect2(index * side, 0, side, side))


static func _draw_thread(view, layer: CanvasItem, room: Dictionary, pull: float) -> void:
	if room.path.size() < 2 or pull >= 1.0:
		return
	var anchor: Vector2 = view._cell_rect(room.spool).get_center()
	var width := maxf(1.0, float(view.tile_size) / 38.0)
	var points := PackedVector2Array([anchor])
	var split := 0
	for i in range(1, room.path.size()):
		var p: Vector2 = view._cell_rect(room.path[i]).get_center().lerp(anchor, pull)
		if i < room.path.size() - 1:
			var incoming := Vector2(room.path[i] - room.path[i - 1])
			var outgoing := Vector2(room.path[i + 1] - room.path[i])
			if incoming != outgoing:
				var slack: float = view.tile_size * 0.14 * (1.0 - pull)
				points.append(p - incoming * slack)
				points.append(p + (outgoing - incoming) * slack * 0.25)
				p += outgoing * slack
		points.append(p)
		if i == Rules.FREE_STEPS:
			split = points.size() - 1
	layer.draw_polyline(points, SHADOW, width + 1.8, true)
	layer.draw_polyline(points.slice(0, split + 1) if split else points, GOLD, width, true)
	if split and split < points.size() - 1:
		layer.draw_polyline(points.slice(split), RED, width, true)


static func draw_pull(layer: CanvasItem, view, room: Dictionary, elapsed: float) -> void:
	var t := smoothstep(0.0, PULL_DURATION, elapsed)
	_draw_thread(view, layer, room, t)
	var home: Vector2 = view._cell_rect(room.spool).get_center()
	for tile: Vector2i in room.items:
		if room.items[tile] != Rules.SIGIL and Rules.inside(room, tile):
			var rect: Rect2 = view._cell_rect(tile)
			rect.position = rect.position.lerp(home - rect.size * 0.5, t)
			view._draw_card_drop_on(layer, rect, Rules.reward_card(room, room.items[tile], 0))
