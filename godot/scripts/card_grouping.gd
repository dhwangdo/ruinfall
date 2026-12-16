extends RefCounted
class_name PortCardGrouping

const CardStickers = preload("res://scripts/stickers.gd")
const DeckCardView = preload("res://scripts/deck_card_view.gd")

static func group_cards(raw_cards: Array) -> Array[Dictionary]:
	var groups: Dictionary = {}
	for raw_card in raw_cards:
		if not (raw_card is Dictionary):
			continue
		var card: Dictionary = raw_card
		var group_key := _card_group_key(card)
		if not groups.has(group_key):
			groups[group_key] = {"card": card, "count": 0, "source_index": groups.size()}
		groups[group_key]["count"] += 1
	var result: Array[Dictionary] = []
	for group in groups.values():
		result.append(group)
	result.sort_custom(DeckCardView._card_group_less)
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
