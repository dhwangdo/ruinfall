extends SceneTree
const Rules = preload("res://scripts/map_rules.gd")
const EXPECTED = [
	"a9ce9b9a70a5ae426313f6b9987c99ea6c99cbe2a4813735957ebb2e0c04a814",
	"207b2f7a31db32a507dd8a68bfc2cc95695f9946de753e94ac9ec60eb05f68c4",
	"db8f6be1e6968be82939edf9b01d50b0d105fe3fccdfc1a12e9df98a48a38d47",
	"95ab7db1c12640748f778f06eb017985e641a9edc5eab62e41b1e9888160d702",
	"2acdc97d50ac6315dc6e0fd13dcd25d643797934ed32022995fd71a723603a97",
	"c762611651d0aeb5c9a8584c0c04c14667208e073e1c5d13f96ebb4f84941bad",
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
