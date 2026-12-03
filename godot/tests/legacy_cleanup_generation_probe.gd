extends SceneTree
const Rules = preload("res://scripts/map_rules.gd")
const EXPECTED = [
	"095b298caf195b338ae467c203a7ccafe12e7f2339eff559977abf2d52d44920",
	"3f77336e73c54b92230c69f341716aacaddbba094083ad3c6fa20cdf406185d0",
	"b1004bfde9c716d87520a9dcf3acdbd0f9adf2864f3a31fea402e898e57d7a51",
	"8e507d7bc2c68421e67e66410770dec485eddf6e564cc27b093dc7595a5e2326",
	"8c1774647ead31024802f9fd98947919e7b8697e77b381349d4f91925b82dced",
	"9df49fc39eaa887d03861b1205ae73ae1b04cf2fc95f632f93778f7d3a485f1a",
]
func _initialize() -> void:
	var hashes := []
	for seed_value in [123456, 20261118]:
		for region in [1, 4, 7]:
			var map := Rules.create_empty_map(seed_value)
			Rules.generate_region(map, region, seed_value)
			var result := {}
			for key in ["walkable", "room_types", "enemy_positions", "gates", "gold_piles", "floor_deck_spawn_positions"]:
				result[key] = map.get(key)
			hashes.append(JSON.stringify(result, "", true).sha256_text())
	assert(hashes == EXPECTED, "Seeded terrain, enemy placement, gates and loot must match the current baseline")
	print("PASS: six seeded regions match the current generation baseline")
	quit()
