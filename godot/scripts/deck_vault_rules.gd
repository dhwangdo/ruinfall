extends RefCounted

const MapRules = preload("res://scripts/map_rules.gd")
const Catalog = preload("res://scripts/card_catalog.gd")


static func generate(map_data: Dictionary, position: Vector2i, first_id: int) -> Dictionary:
	var region_index := MapRules.region_index_at(position)
	var random := RandomNumberGenerator.new()
	random.seed = int(map_data.get("seed", 0)) ^ ((position.x + 17) * 73856093) ^ ((position.y + 31) * 19349663)
	if region_index == 0:
		var key := "%d,%d" % [position.x, position.y]
		var presets: Dictionary = map_data.get("region_zero_vault_presets", {})
		var preset := int(presets.get(key, posmod(position.y, 3)))
		return Catalog.create_region_zero_deck(preset, first_id, random)
	return Catalog.create_region_deck(region_index, first_id, random)
