extends RefCounted

const Catalog = preload("res://scripts/blessing_catalog.gd")
const Cards = preload("res://scripts/card_catalog.gd")
const Map = preload("res://scripts/map_rules.gd")


# Materialize only on arrival, once the previous gateway's choices are known.
static func enter_gateway(run: Dictionary) -> void:
	var region := Map.region_index_at(run.position)
	var world: Dictionary = run.map
	if not world.get("safe_portals", {}).has(region) or region not in range(1, 7):
		return
	if int(run.get("blessing_gateway", -1)) == region:
		return
	var center: Vector2i = world.safe_portals[region] + Vector2i.LEFT * 2
	var choices := Catalog.offers(run, region)
	var altars := {}
	for i in choices.size():
		var cell := center + Vector2i.DOWN * (i - (choices.size() >> 1))
		altars[cell] = choices[i]
		world.room_types[cell] = "blessingAltar"
	# Leave a cardinal route below the three pedestals, including on boss islands.
	for dx in [-1, 1]:
		var cell := center + Vector2i(dx, 2)
		world.chasms.erase(cell)
		world.walkable[cell] = true
	run.blessing_gateway = region
	world.blessing_altars = altars
	run.blessing_seen = run.get("blessing_seen", []) + choices


static func clear_altars(run: Dictionary) -> void:
	for pos in run.map.get("blessing_altars", {}):
		run.map.room_types.erase(pos)
	run.map.erase("blessing_altars")


static func promised(run: Dictionary) -> bool:
	return int(run.get("promise_region", -1)) == Map.region_index_at(run.position)


static func take(run: Dictionary, tile: Vector2i) -> bool:
	var altars: Dictionary = run.map.get("blessing_altars", {})
	if not altars.has(tile) or (tile - Vector2i(run.position)).length_squared() > 2:
		return false
	var all := promised(run)
	clear_altars(run)
	if all:
		run.erase("promise_region")
	for pos in altars:
		if all or pos == tile:
			grant(run, altars[pos], pos)
	return true


static func _max_hp(run: Dictionary, delta: int) -> void:
	var old := int(run.max_hp)
	run.max_hp = maxi(1, old + delta)
	run.blessing_hp = int(run.get("blessing_hp", 0)) + run.max_hp - old
	run.player_hp = mini(run.player_hp, run.max_hp)


static func _reward(run: Dictionary, tile: Vector2i, id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.get("map_seed", 0), id, "gift"])
	var next := int(run.next_card_id)
	if id == "future":
		var generated := Cards.create_region_deck(Map.region_index_at(tile) + 2, next, rng)
		var deck: Dictionary = generated.deck
		deck.id = "blessing-future-%d" % next
		deck.is_future_gift = true
		if not deck.editions.has("giftFromFuture"):
			deck.editions.append("giftFromFuture")
		apply_slots(run, deck)
		run.floor_deck_drops.append({"x": tile.x, "y": tile.y, "deck": deck})
		run.next_card_id = generated.next_card_id
		return
	var pool: Array = Cards.RARE_CARDS.duplicate() if id == "legacy" else Cards.LEGENDARY_CARDS.duplicate()
	for i in (4 if id == "legacy" else 3 if id == "keys" else 1):
		var card := Cards.create_gate_key(next) if id == "keys" else Cards._make_card(pool.pop_at(rng.randi_range(0, pool.size() - 1)), next)
		run.floor_cards.append({"x": tile.x, "y": tile.y, "card": card})
		next += 1
	run.next_card_id = next


static func apply_slots(run: Dictionary, deck: Dictionary) -> void:
	var bonus := int(Catalog.has(run, "smuggle")) + 2 * int(Catalog.has(run, "ascend"))
	if bonus > 0:
		deck.blessing_slots = bonus


static func grant(run: Dictionary, id: String, tile: Vector2i) -> void:
	if Catalog.has(run, id):
		return
	run.blessings = run.get("blessings", []) + [id]
	var region := Map.region_index_at(tile)
	match id:
		"vigor": _max_hp(run, 20)
		"icarus", "defy": _max_hp(run, int(run.max_hp) / 2 - int(run.max_hp))
		"contract": _max_hp(run, -floori(run.max_hp * 0.3))
		"promise": run.promise_region = region + 1
		"mature": run.mature_region = region + 3
		"smuggle", "ascend":
			for deck in run.owned_decks:
				apply_slots(run, deck)
			for key in ["floor_deck_drops", "time_room_floor_deck_drops"]:
				for drop in run.get(key, []):
					apply_slots(run, drop.deck)
		"sight": run.map.blessing_sight = true
	if id in ["defy", "keys", "legacy", "revelation", "fate", "future"]:
		_reward(run, tile, id)


static func enter_region(run: Dictionary) -> void:
	clear_altars(run)
	var region := Map.region_index_at(run.position)
	if region <= int(run.get("blessing_region", 0)):
		return
	run.blessing_region = region
	if region > int(run.get("promise_region", -1)):
		run.erase("promise_region")
	if region == int(run.get("mature_region", -1)):
		_reward(run, run.position, "mature")
		run.erase("mature_region")
	if Catalog.has(run, "growth"):
		_max_hp(run, 7)
	if Catalog.has(run, "crown"):
		run.crown_level = int(run.get("crown_level", 0)) + 1
	var world: Dictionary = run.map
	if Catalog.has(run, "pilgrim"):
		for pos: Vector2i in world.room_types:
			if Map.region_index_at(pos) == region and not Map.is_gateway_tile(world, pos) \
					and world.room_types[pos] not in ["empty", "rock", "chasm", "enemy", "safeArea"]:
				world.seen[pos] = true
	if Catalog.has(run, "flight") or Catalog.has(run, "icarus") or Catalog.has(run, "wax"):
		# Never allow flight into the isolated gateway or another region.
		var gateway := Map.gateway_tile_regions(world)
		var flyable := {}
		for pos: Vector2i in world.chasms:
			if Map.region_index_at(pos) == region and not gateway.has(pos):
				flyable[pos] = true
		world.flyable = flyable
		world.wax_flight = Catalog.has(run, "wax") and not Catalog.has(run, "flight") and not Catalog.has(run, "icarus")


static func radius(run: Dictionary) -> int:
	var r := Map.PLAYER_VISION_RADIUS - int(run.get("gate_vision_penalty", 0))
	return maxi(1, r + 3 * int(Catalog.has(run, "sight")) - 2 * int(Catalog.has(run, "eye")) - 2 * int(Catalog.has(run, "myopia")))
