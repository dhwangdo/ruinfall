extends SceneTree

const MapRules = preload("res://scripts/map_rules.gd")
const Generation = preload("res://scripts/map_generation_rules.gd")
const Appearance = preload("res://scripts/map_tile_appearance.gd")

func _initialize() -> void:
 for kind in ["safeEntry", "safeArea"]:
  assert(Appearance.minimap_color(kind) == Appearance.MINIMAP_FLOOR)
 for seed_value in [20261117, 20261118]:
  var map := MapRules.create_empty_map(seed_value)
  for region in [1, 2]:
   var counts := Generation.roll_region_location_counts(seed_value, region - 1)
   assert(counts.has("floorDeckSpawn") and not counts.has("deckVault"))
   var target := int(counts["floorDeckSpawn"])
   assert(target >= 15 and target <= 20, "Ordinary regions target 15–20 floor decks")
   MapRules.generate_region(map, region, seed_value)
   var found := 0
   for tile in map.get("floor_deck_spawn_positions", []):
    if MapRules.region_index_at(tile) == region:
     found += 1
     assert(MapRules.is_walkable(map, tile))
     assert(not map.room_types.has(tile))
   assert(found == target, "Floor deck placement must reach the seeded count")
   for kind in map.room_types.values():
    assert(kind != "floorDeckSpawn" and kind != "deckVault")
 print("PASS: ordinary regions generate floor deck spawns, erase temporary tags, retain plain minimap floor colors")
 quit()
