extends RefCounted
class_name PortCardGrouping

const CardStickers = preload("res://scripts/stickers.gd")
const DeckCardView = preload("res://scripts/deck_card_view.gd")
const CARD_RARITY_ORDER := {"legendary": 0, "rare": 1, "special": 2, "basic": 3, "starter": 4, "status": 5}

static func group_cards(raw_cards: Array) -> Array[Dictionary]:
	var groups: Dictionary = {}
	for raw_card in raw_cards:
		if not (raw_card is Dictionary):
			continue
		var card: Dictionary = raw_card
		var group_key := _card_group_key(card)
		if not groups.has(group_key):
			groups[group_key] = {"card": card, "count": 0}
		groups[group_key]["count"] += 1
	var result: Array[Dictionary] = []
	for group in groups.values():
		result.append(group)
	result.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		var left_card: Dictionary = left["card"]
		var right_card: Dictionary = right["card"]
		var left_rare := str(left_card.get("rarity", "")) in ["rare", "legendary"]
		var right_rare := str(right_card.get("rarity", "")) in ["rare", "legendary"]
		if left_rare != right_rare:
			return left_rare
		var left_rarity := int(CARD_RARITY_ORDER.get(str(left_card.get("rarity", "")), 99))
		var right_rarity := int(CARD_RARITY_ORDER.get(str(right_card.get("rarity", "")), 99))
		if left_rarity != right_rarity:
			return left_rarity < right_rarity
		var left_cost := CardStickers.card_energy_cost(left_card) if left_card.has("cost") else -1
		var right_cost := CardStickers.card_energy_cost(right_card) if right_card.has("cost") else -1
		if left_cost != right_cost:
			return left_cost < right_cost
		return DeckCardView.name_less(str(left_card.get("name", "")), str(right_card.get("name", "")))
	)
	return result


static func _card_group_key(card: Dictionary) -> String:
	var fields := PackedStringArray([
		str(card.get("name", "")), str(card.get("effect", "")), str(card.get("damage_type", card.get("damageType", ""))),
		str(card.get("cost", "")), str(card.get("value", "")), str(card.get("rarity", "")),
		",".join(PackedStringArray(CardStickers.card_sticker_ids(card))), str(card.get("forged", false)),
		str(card.get("enemy_token", card.get("enemyToken", false))),
		str(card.get("forge_costs_completed", card.get("forgeCostsCompleted", []))),
	])
	return ":".join(fields)
