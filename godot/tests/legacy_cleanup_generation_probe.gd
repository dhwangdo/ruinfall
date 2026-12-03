extends SceneTree
const Rules = preload("res://scripts/map_rules.gd")
const EXPECTED = ["e9b88a4cf3256e53a4a87b8064ba6cf3c39920013f4b72854a48580bb9b0d3c3", "9b8f608d7dc9ccc1687e4981a6d87056d4443e8c3011d18d8320467240d48cdc", "050cf598d7c2a276799c1289bf6b01587d8bf06db410832eaf0a9251133e71b9", "ad86f609387d6d80968a436d9d1ac9da0dcc6a0f9d4343b5775be61d61488453", "bedc5ef948e75204c2333719702f40d0ba99e7a42fe1c5d03048e61b16eec414", "69dabe2202c453497a3b47154c5548d5fe63473f13902e76273d0cb5243df97f"]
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
	assert(hashes == EXPECTED, "Cleanup must preserve seeded terrain, enemy placement, gates and loot")
	print("PASS: six seeded regions preserve terrain, enemies, gates and loot after legacy removal")
	quit()
