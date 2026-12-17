extends RefCounted
class_name PortDeckEditorRules


static func is_high_rarity(card: Dictionary) -> bool:
	return str(card.get("rarity", "")) in ["rare", "legendary"]


static func used_slots(cards: Array) -> int:
	var count := 0
	for card in cards:
		if not card.get("slotless", false):
			count += 1
	return count


static func add_card_error(cards: Array, card: Dictionary, capacity: int, rare_slot_capacity: int) -> String:
	if not card.get("slotless", false) and used_slots(cards) >= capacity:
		return "deck-full"
	if is_high_rarity(card):
		var rare_count := 0
		for existing in cards:
			if is_high_rarity(existing):
				rare_count += 1
		if rare_count >= rare_slot_capacity:
			return "rare-slots-full"
	return ""


static func is_bound(card: Dictionary) -> bool:
	return bool(card.get("edition_bound", false))
