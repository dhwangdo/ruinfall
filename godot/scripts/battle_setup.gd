extends RefCounted


static func prepare_encounter(encounter: Dictionary, lament_charges: int, bonus_enemy_strength: int = 0) -> Dictionary:
	# Catalog entries may contain one enemy directly or an array of enemies.
	var source: Array = encounter.get("enemies", [encounter])
	var enemies: Array = []
	for enemy in source:
		var prepared: Dictionary = enemy.duplicate(true)
		if lament_charges > 0:
			prepared["hp"] = floori(float(prepared.get("hp", 0)) * 0.5)
			prepared["summon_hp_multiplier"] = 0.5
		if bonus_enemy_strength > 0:
			prepared["strength"] = int(prepared.get("strength", 0)) + bonus_enemy_strength
		enemies.append(prepared)
	return {
		"encounter": {"name": encounter.get("name", "적"), "enemies": enemies},
		"remaining_lament_charges": maxi(0, lament_charges - (1 if lament_charges > 0 else 0)),
	}
