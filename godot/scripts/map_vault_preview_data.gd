extends RefCounted

const MapRules = preload("res://scripts/map_rules.gd")


static func resolve(state: Dictionary, position: Vector2i, debug_mode: bool = false) -> Dictionary:
	var map_data: Dictionary = state.get("map", {})
	var is_seen := MapRules.is_cell_seen_for_display(map_data, position, debug_mode)
	if not is_seen:
		return {}
	for drop in state.get("floor_deck_drops", []):
		if Vector2i(int(drop.get("x", -1)), int(drop.get("y", -1))) == position:
			var dropped_deck: Dictionary = drop.get("deck", {})
			if not dropped_deck.is_empty():
				return dropped_deck.duplicate(true)
	return {}
