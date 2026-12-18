extends RefCounted

const CardCatalog = preload("res://scripts/card_catalog.gd")
const RunEconomy = preload("res://scripts/run_economy.gd")
const MAX_SAFE_SERVICE_PRICE := 9007199254740991
const DEMOLITION_PRICE := 150


static func service_price(kind: String, uses: int) -> int:
	if not RunEconomy.GOLD_ENABLED:
		return 0
	if kind == "demolitionSite":
		return DEMOLITION_PRICE
	var base_price := 40
	var scaled_price := float(base_price) * pow(1.5, float(maxi(0, uses)))
	if scaled_price >= float(MAX_SAFE_SERVICE_PRICE):
		return MAX_SAFE_SERVICE_PRICE
	return int(ceil(scaled_price))


static func transmuter_candidates(card: Dictionary) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	if bool(card.get("edition_bound", false)):
		return candidates
	var rarity := str(card.get("rarity", ""))
	if rarity == "basic":
		rarity = "special"
	var permanent := rarity == "permanent"
	var source_tier := int(card.get("tier", 0))
	var closest_tier_distance := 3
	var pools := [CardCatalog.PERMANENT_CARDS] if permanent else [
		CardCatalog.SPECIAL_CARDS, CardCatalog.RARE_CARDS, CardCatalog.LEGENDARY_CARDS]
	for pool in pools:
		for blueprint in pool:
			if not permanent and str(blueprint.get("rarity", "")) != rarity:
				continue
			if str(blueprint.get("name", "")) == str(card.get("name", "")):
				continue
			if permanent and source_tier in [1, 2, 3]:
				var tier_distance := absi(int(blueprint["tier"]) - source_tier)
				if tier_distance > closest_tier_distance:
					continue
				if tier_distance < closest_tier_distance:
					candidates.clear()
					closest_tier_distance = tier_distance
			candidates.append(blueprint)
	return candidates


static func create_transmuter_preview(card: Dictionary, random: RandomNumberGenerator, previous_preview: Dictionary = {}) -> Dictionary:
	var candidates := transmuter_candidates(card)
	if candidates.is_empty():
		return {}
	var alternate_candidates: Array[Dictionary] = []
	if not previous_preview.is_empty() and candidates.size() > 1:
		for candidate in candidates:
			if str(candidate.get("name", "")) != str(previous_preview.get("name", "")):
				alternate_candidates.append(candidate)
	if alternate_candidates.is_empty():
		alternate_candidates = candidates
	var blueprint: Dictionary = alternate_candidates[random.randi_range(0, alternate_candidates.size() - 1)]
	var card_id := int(card.get("id", -1))
	var after := CardCatalog._make_permanent_card(blueprint, card_id) if card.get("rarity") == "permanent" \
		else CardCatalog._make_card(blueprint, card_id)
	after["revealed"] = bool(card.get("revealed", false))
	return after
