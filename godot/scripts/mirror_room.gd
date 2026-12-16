extends RefCounted

const Storage = preload("res://scripts/deck_storage_service.gd")
const ITEMS := {"floor_cards": "card", "floor_deck_drops": "deck", "floor_consumable_drops": "consumable"}


static func reflection(center: Vector2i, pos: Vector2i) -> Vector2i:
	return Vector2i(2 * center.x - pos.x, pos.y)


# Reflections never enter floor storage. The renderer and the pickup action read the same sources.
static func sources(center: Vector2i, state: Dictionary) -> Dictionary:
	var result := {}
	for key in ITEMS:
		for drop in state.get(key, []):
			var pos := Vector2i(drop.x, drop.y)
			var delta := (pos - center).abs()
			if delta.x == 0 or delta.x > 2 or delta.y > 2:
				continue
			var kind: String = ITEMS[key]
			if not drop.get(kind, {}).is_empty():
				if not result.has(pos):
					result[pos] = []
				result[pos].append({"kind": kind, "value": drop[kind]})
	return result


static func try_pickup(host: Node) -> bool:
	var state: Dictionary = host.run_state
	var pos: Vector2i = state.position
	var rooms: Dictionary = state.map.get("mirror_rooms", {})
	for center: Vector2i in rooms:
		if rooms[center] or not Rect2i(center - Vector2i(2, 2), Vector2i(5, 5)).has_point(pos):
			continue
		var items := sources(center, state)
		var images: Array = items.get(reflection(center, pos), [])
		if images.is_empty() or items.has(pos):
			return false
		if images.size() != 1 or not _take(host, images[0]):
			if is_instance_valid(host.active_map_view):
				host.active_map_view.show_misfire_question_popup()
			return true
		rooms[center] = true
		host.game_audio.effect("pickup")
		host._save_run()
		host._show_map()
		return true
	return false


static func _take(host: Node, item: Dictionary) -> bool:
	var state: Dictionary = host.run_state
	var copy: Dictionary = item.value.duplicate(true)
	if item.kind == "deck":
		if state.owned_decks.size() >= Storage.owned_deck_limit(host):
			return false
		copy.id = "mirror-%d-%s" % [state.next_card_id, str(copy.id)]
		for card in copy.cards:
			_assign_id(state, card)
		state.owned_decks.append(copy)
		Storage.register_acquired_deck_origins(host, copy)
	elif Storage.inventory_space_available(host) <= 0:
		return false
	elif item.kind == "card":
		_assign_id(state, copy)
		state.inventory_cards.append(copy)
	else:
		copy.id = "consumable-%d" % state.next_consumable_id
		state.next_consumable_id += 1
		state.inventory_consumables.append(copy)
	return true


static func _assign_id(state: Dictionary, card: Dictionary) -> void:
	card.id = state.next_card_id
	state.next_card_id += 1
	if card.get("rarity") == "permanent" or card.has("permanent_origin_id"):
		card.permanent_origin_id = card.id
