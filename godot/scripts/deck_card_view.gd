extends RefCounted
class_name PortDeckCardView

const CardUse = preload("res://scripts/card_use.gd")
const DeckEditorRules = preload("res://scripts/deck_editor_rules.gd")
const DeckEditions = preload("res://scripts/deck_editions.gd")
const EventCardArt = preload("res://scripts/event_card_art.gd")
const RARITY_ORDER := {
	"legendary": 0, "rare": 1, "event": 2, "permanent": 3,
	"special": 4, "basic": 5, "starter": 5, "status": 6,
}


static func create(deck: Dictionary, show_normal_empty_slots := true) -> Dictionary:
	var groups_by_key: Dictionary = {}
	var groups: Array[Dictionary] = []
	var cards: Array = deck.get("cards", [])
	var rare_count := 0
	var normal_count := 0
	for source_index in range(cards.size()):
		var card: Dictionary = cards[source_index]
		# Capacity counts physical cards, even when identical cards share a stack.
		if DeckEditorRules.is_high_rarity(card):
			rare_count += 1
		elif not card.get("slotless", false):
			normal_count += 1
		var key := _group_key(card)
		if groups_by_key.has(key):
			var existing: Dictionary = groups_by_key[key]
			var ids: Array = existing["card_ids"]
			ids.append(card.get("id", source_index))
			existing["card_ids"] = ids
			continue
		var card_ids: Array = [card.get("id", source_index)]
		var group := {"card": card, "card_ids": card_ids, "source_index": source_index}
		groups_by_key[key] = group
		groups.append(group)
	groups.sort_custom(_card_group_less)

	var royal: bool = deck.get("editions", []).has("royal")
	var rare_capacity := maxi(DeckEditions.rare_slot_capacity(deck), rare_count)
	var capacity := maxi(0, int(deck.get("capacity", 0)))
	var normal_capacity := maxi(0, capacity - rare_capacity)
	var rare_cards: Array[Dictionary] = []
	var normal_cards: Array[Dictionary] = []
	for group in groups:
		var card: Dictionary = group["card"]
		if royal or DeckEditorRules.is_high_rarity(card):
			rare_cards.append(group)
		else:
			normal_cards.append(group)
	var items: Array[Dictionary] = []
	for group in rare_cards:
		items.append({"kind": "card", "group": group,
			"width": 82 + mini(5, maxi(0, group["card_ids"].size() - 1)) * 7})
	var rare_empty := rare_capacity - (normal_count + rare_count if royal else rare_count)
	for slot_index in range(rare_empty):
		items.append({"kind": "rare-slot", "slot": slot_index, "width": 82})
	if rare_capacity > 0 and not royal and (not normal_cards.is_empty() or (show_normal_empty_slots and normal_capacity > normal_count)):
		items.append({"kind": "divider", "width": 7})
	for group in normal_cards:
		items.append({"kind": "card", "group": group,
			"width": 82 + mini(5, maxi(0, group["card_ids"].size() - 1)) * 7})
	if show_normal_empty_slots and not royal and normal_capacity > normal_count:
		items.append({"kind": "normal-slot", "count": normal_capacity - normal_count, "width": 82})
	return {
		"items": items,
		"rare_slot_count": rare_count,
		"rare_slot_capacity": rare_capacity,
		"normal_slot_capacity": normal_capacity,
		"normal_card_count": normal_count,
	}


static func _group_key(card: Dictionary) -> String:
	var completed_forges: Variant = card.get("forge_costs_completed", card.get("forgeCostsCompleted", []))
	return JSON.stringify([
		str(card.get("name", "")),
		str(card.get("effect", "")),
		str(card.get("damage_type", card.get("damageType", ""))),
		card.get("cost"),
		card.get("value"),
		card.get("kill_log"),
		card.get("facets"),
		str(card.get("rarity", "")),
		bool(card.get("forged", false)),
		bool(card.get("enemy_token", card.get("enemyToken", false))),
		completed_forges,
		bool(card.get("transformed_new", card.get("transformedNew", false))),
	])


static func sorted_cards(cards: Array, cost_for: Callable = Callable()) -> Array[Dictionary]:
	var wrapped: Array[Dictionary] = []
	for index in range(cards.size()):
		if not cards[index] is Dictionary:
			continue
		var card: Dictionary = cards[index]
		var group := {"card": card, "source_index": index}
		if cost_for.is_valid() and card.has("cost") and CardUse.is_playable(card):
			group["sort_cost"] = cost_for.call(card)
		wrapped.append(group)
	wrapped.sort_custom(_card_group_less)
	var sorted: Array[Dictionary] = []
	for item in wrapped:
		sorted.append(item["card"])
	return sorted


static func _display_rank(card: Dictionary) -> int:
	# Event cards keep their original rarity for slot and exhaust rules.
	if EventCardArt.applies_to(card):
		return RARITY_ORDER.event
	return int(RARITY_ORDER.get(card.get("rarity", ""), 7))


static func _card_group_less(left: Dictionary, right: Dictionary) -> bool:
	var left_card: Dictionary = left["card"]
	var right_card: Dictionary = right["card"]
	var left_rank := _display_rank(left_card)
	var right_rank := _display_rank(right_card)
	if left_rank != right_rank:
		return left_rank < right_rank
	if left_rank != RARITY_ORDER.rare:
		var left_role := CardUse.role(left_card)
		var right_role := CardUse.role(right_card)
		if left_role != right_role:
			return left_role < right_role
	var left_cost := int(left.sort_cost) if left.has("sort_cost") else _card_cost(left_card)
	var right_cost := int(right.sort_cost) if right.has("sort_cost") else _card_cost(right_card)
	if left_cost != right_cost:
		return left_cost < right_cost
	var left_name := str(left_card.get("name", ""))
	var right_name := str(right_card.get("name", ""))
	if left_name != right_name:
		return name_less(left_name, right_name)
	return int(left["source_index"]) < int(right["source_index"])


static func name_less(left_name: String, right_name: String) -> bool:
	return korean_name_key(left_name) < korean_name_key(right_name)


static func korean_name_key(name: String) -> String:
	var normalized := name.to_lower()
	var key := ""
	for index in range(normalized.length()):
		var codepoint := normalized.unicode_at(index)
		if codepoint >= 97 and codepoint <= 122:
			key += char(0xE000 + codepoint)
		else:
			key += normalized.substr(index, 1)
	return key


static func _card_cost(card: Dictionary) -> int:
	if not CardUse.is_playable(card):
		return -1
	return int(card.get("cost", -1))
