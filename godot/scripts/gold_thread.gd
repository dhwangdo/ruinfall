extends RefCounted

const Catalog = preload("res://scripts/card_catalog.gd")
const SIDE := 7
const FREE_STEPS := 16
# Keep the original serialized kind so saved loops retain their hazard.
const SIGIL := "eye"
const SIGIL_COST := 8
const TERRAIN := "goldThread"
# Offsets from the spool, across the room and towards the far wall.
# The first knot always fits in a short loop. The border always encloses everything.
const LAYOUTS := [
	[Vector2i(0, 1), Vector2i(-2, 3), Vector2i(2, 5), Vector2i(2, 3), Vector2i(0, 3)],
	[Vector2i(0, 1), Vector2i(2, 3), Vector2i(-2, 4), Vector2i(0, 5), Vector2i(0, 3)],
	[Vector2i(0, 1), Vector2i(-2, 2), Vector2i(0, 5), Vector2i(2, 4), Vector2i(0, 3)],
]
const KINDS := ["key", "key", "key", "rare", SIGIL]


static func add_room(data: Dictionary, door: Vector2i, step: Vector2i, across: Vector2i,
		random: RandomNumberGenerator) -> void:
	var center := door + step * 4
	var spool := door + step
	data.walkable[door] = true
	for y in range(-3, 4):
		for x in range(-3, 4):
			var tile := center + Vector2i(x, y)
			data.walkable[tile] = true
			data.room_types[tile] = TERRAIN
	var layout: Array = LAYOUTS[random.randi_range(0, LAYOUTS.size() - 1)]
	var lateral := across if random.randf() < 0.5 else -across
	var items := {}
	for i in KINDS.size():
		var offset: Vector2i = layout[i]
		items[spool + lateral * offset.x + step * offset.y] = KINDS[i]
	data.get_or_add("gold_thread_rooms", {})[center] = {
		"center": center, "spool": spool, "door": door, "items": items, "path": [spool],
		"rare_index": random.randi_range(0, Catalog.RARE_CARDS.size() - 1),
	}


static func room_at(data: Dictionary, tile: Vector2i) -> Dictionary:
	if data.get("room_types", {}).get(tile) == TERRAIN:
		for center: Vector2i in data.gold_thread_rooms:
			if Rect2i(center - Vector2i(3, 3), Vector2i(SIDE, SIDE)).has_point(tile):
				return data.gold_thread_rooms[center]
	return {}


static func closed(room: Dictionary) -> bool:
	return not room.is_empty() and room.path.size() >= 5 and room.path.back() == room.spool


static func can_pull(data: Dictionary, tile: Vector2i) -> bool:
	var room := room_at(data, tile)
	return closed(room) and tile == room.spool


# The real path and a tentative straight mouse route use exactly the same step rules.
static func step_path(room: Dictionary, path: Array, tile: Vector2i) -> bool:
	var last: Vector2i = path.back()
	if (tile - last).length_squared() != 1 or room.items.has(tile):
		return false
	if path.size() > 1 and path[-2] == tile:
		path.pop_back()
		return true
	if tile == room.door:
		if last != room.spool:
			return false
		path.resize(1)
		return true
	if not Rect2i(room.center - Vector2i(3, 3), Vector2i(SIDE, SIDE)).has_point(tile):
		return false
	if last == room.spool:
		path.resize(1)
	if path.has(tile) and tile != room.spool:
		return false
	path.append(tile)
	return true


static func move(data: Dictionary, origin: Vector2i, tile: Vector2i) -> bool:
	var room := room_at(data, origin)
	if room.is_empty():
		room = room_at(data, tile)
		return room.is_empty() or (origin == room.door and tile == room.spool)
	return room.path.back() == origin and step_path(room, room.path, tile)


static func straight_route(room: Dictionary, target: Vector2i) -> Array[Vector2i]:
	var path: Array = room.path.duplicate()
	var delta: Vector2i = target - path.back()
	if delta.x != 0 and delta.y != 0:
		return []
	var route: Array[Vector2i] = [path.back()]
	for i in maxi(absi(delta.x), absi(delta.y)):
		var tile: Vector2i = route.back() + delta.sign()
		if not step_path(room, path, tile):
			return []
		route.append(tile)
	return route


static func inside(room: Dictionary, tile: Vector2i) -> bool:
	if not closed(room) or room.path.has(tile):
		return false
	# Count crossings of a rightward ray, counting only one end of each vertical edge.
	var odd := false
	for i in range(1, room.path.size()):
		var a: Vector2i = room.path[i - 1]
		var b: Vector2i = room.path[i]
		if a.x > tile.x and (a.y > tile.y) != (b.y > tile.y):
			odd = not odd
	return odd


static func cost(room: Dictionary) -> int:
	if room.is_empty():
		return 0
	var loss := maxi(0, room.path.size() - 1 - FREE_STEPS)
	if closed(room) and inside(room, room.items.find_key(SIGIL)):
		loss += SIGIL_COST
	return loss


static func reward_card(room: Dictionary, kind: String, id: int) -> Dictionary:
	if kind == "key":
		return Catalog.create_gate_key(id)
	return Catalog._make_card(Catalog.RARE_CARDS[room.rare_index % Catalog.RARE_CARDS.size()], id)


static func pull(state: Dictionary) -> bool:
	var tile: Vector2i = state.position
	var room := room_at(state.map, tile)
	if not closed(room) or tile != room.spool:
		return false
	var loss := cost(room)
	if loss >= state.player_hp:
		return false
	var rewards := []
	for pos: Vector2i in room.items:
		if room.items[pos] != SIGIL and inside(room, pos):
			rewards.append(room.items[pos])
	if rewards.is_empty():
		return false
	state.player_hp -= loss
	for kind in rewards:
		var card := reward_card(room, kind, state.next_card_id)
		state.floor_cards.append({"x": tile.x, "y": tile.y, "card": card})
		state.next_card_id += 1
	for y in range(-3, 4):
		for x in range(-3, 4):
			state.map.room_types.erase(room.center + Vector2i(x, y))
	state.map.gold_thread_rooms.erase(room.center)
	return true
