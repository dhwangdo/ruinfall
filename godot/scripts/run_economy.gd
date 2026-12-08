extends RefCounted

const GOLD_ENABLED := false


static func gold_piles(map_data: Dictionary) -> Dictionary:
	return map_data.get("gold_piles", {}) if GOLD_ENABLED else {}
