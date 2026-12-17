extends RefCounted
class_name MapDebugEnemyCodex

const EnemyCatalog = preload("res://scripts/enemy_catalog.gd")


static func get_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	_append_region(entries, 1, EnemyCatalog.REGION_ONE_SINGLES, EnemyCatalog.REGION_ONE_PAIR_IDS)
	_append_region(entries, 2, EnemyCatalog.REGION_TWO_SINGLES, EnemyCatalog.REGION_TWO_PAIR_IDS)
	_append_region(entries, 3, EnemyCatalog.REGION_THREE_SINGLES, EnemyCatalog.REGION_THREE_PAIR_IDS)
	entries.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		var left_region := int(left["regions"][0])
		var right_region := int(right["regions"][0])
		return left_region < right_region if left_region != right_region \
			else int(left["encounter_index"]) < int(right["encounter_index"]))
	return entries


static func _append_region(entries: Array[Dictionary], region: int, singles: Array, pairs: Array) -> void:
	var indexes: Array[int] = []
	for encounter_index in singles:
		indexes.append(int(encounter_index))
	for encounter_index in pairs:
		indexes.append(int(encounter_index))
	for encounter_index in indexes:
		var blueprints := EnemyCatalog.encounter_blueprints(encounter_index)
		if blueprints.is_empty():
			continue
		entries.append(_make_entry(encounter_index, region, blueprints))


static func _make_entry(encounter_index: int, region: int, blueprints: Array[Dictionary]) -> Dictionary:
	var grouped: Dictionary = {}
	var signatures: Array[String] = []
	for blueprint in blueprints:
		var signature := JSON.stringify(blueprint)
		if not grouped.has(signature):
			grouped[signature] = {"enemy": blueprint.duplicate(true), "count": 0}
			signatures.append(signature)
		grouped[signature]["count"] = int(grouped[signature]["count"]) + 1

	var enemies: Array[Dictionary] = []
	var names: Array[String] = []
	for signature in signatures:
		var group: Dictionary = grouped[signature]
		var enemy: Dictionary = group["enemy"]
		var max_hp := int(enemy.get("hp", enemy.get("max_hp", 0)))
		var fixed_hp := bool(enemy.get("fixed_max_hp", false)) or bool(enemy.get("is_boss", false))
		enemies.append({
			"enemy": enemy,
			"count": int(group["count"]),
			"hp_min": max_hp if fixed_hp else maxi(1, roundi(float(max_hp) * 0.95)),
			"hp_max": max_hp if fixed_hp else maxi(1, roundi(float(max_hp) * 1.05)),
		})
		names.append(str(enemy.get("name", "적")))
	var label := "%s %d마리" % [names[0], blueprints.size()] \
		if names.size() == 1 and blueprints.size() > 1 else " + ".join(names)
	return {
		"encounter_index": encounter_index,
		"label": label,
		"regions": [region],
		"enemies": enemies,
	}
