extends RefCounted

const BASIC_ROLE_STDDEV := 0.15
const FILLER_BAG_MULTIPLIER := 1.33
const FILLER_RATIOS := [0.50, 0.30, 0.20] # Basic, special, empty.


static func roll_filler_counts(slot_count: int, random: RandomNumberGenerator) -> Dictionary:
	assert(slot_count >= 0)
	if slot_count == 0:
		return {"basic": 0, "special": 0, "empty": 0}
	var bag_size := maxi(slot_count, roundi(float(slot_count) * FILLER_BAG_MULTIPLIER))
	# Shared-offset rounding preserves each expected proportion and the exact
	# total. randi gives a half-open [0,1) offset, including at integer boundaries.
	var offset := float(random.randi()) / 4294967296.0
	var basic := floori(bag_size * float(FILLER_RATIOS[0]) + offset)
	var filled := floori(bag_size * float(FILLER_RATIOS[0] + FILLER_RATIOS[1]) + offset)
	var bag: Array[int] = [basic, filled - basic, bag_size - filled]
	var counts: Array[int] = [0, 0, 0]
	var remaining := bag_size
	for _slot in range(slot_count):
		var ticket := random.randi_range(0, remaining - 1)
		var kind := 0 if ticket < bag[0] else (1 if ticket < bag[0] + bag[1] else 2)
		bag[kind] -= 1
		counts[kind] += 1
		remaining -= 1
	return {"basic": counts[0], "special": counts[1], "empty": counts[2]}

## Capacity controls the distribution of kinds, not a hard per-deck cap.
## Centers at capacity 20: 3 basic / 2 special, gaining .5 per +5 capacity.
## Basics offset -1/0 equally; specials offset -1/0/+1 at .2/.6/.2.
static func roll_kind_count(capacity: int, minimum: int, maximum: int, random: RandomNumberGenerator, is_basic := false) -> int:
	if maximum <= 0:
		return 0
	var center := maxf(1.0, 2.0 + (float(capacity) - 20.0) / 10.0 + (1.0 if is_basic else 0.0))
	var lower := floori(center)
	var rounded := lower + int(random.randf() < center - float(lower))
	var roll := random.randf()
	var offset := (-1 if roll < 0.5 else 0) if is_basic else (-1 if roll < 0.2 else (0 if roll < 0.8 else 1))
	return clampi(rounded + offset, mini(minimum, maximum), maximum)


static func basic_cards(pool: Array, count: int, capacity: int, random: RandomNumberGenerator, fixed_kinds := 0) -> Array[Dictionary]:
	assert(count >= 2, "Ordinary decks need at least two basic cards")
	var attacks: Array[Dictionary] = []
	var defenses: Array[Dictionary] = []
	for card in pool:
		if str(card.get("basic_role", "")) == "attack":
			attacks.append(card)
		elif str(card.get("basic_role", "")) == "defense":
			defenses.append(card)
	assert(not attacks.is_empty() and not defenses.is_empty())
	var maximum := mini(count, mini(attacks.size() + defenses.size(), 2 * mini(attacks.size(), defenses.size()) + 1))
	# Only the starter bypasses the capacity distribution, with four kinds.
	assert(fixed_kinds == 0 or (fixed_kinds >= 2 and fixed_kinds <= maximum))
	var kinds := fixed_kinds if fixed_kinds > 0 else roll_kind_count(capacity, 2, maximum, random, true)
	var attack_kinds := kinds / 2
	var defense_kinds := kinds / 2
	if kinds % 2 == 1:
		var can_add_attack := attacks.size() > attack_kinds
		var can_add_defense := defenses.size() > defense_kinds
		if can_add_attack and (not can_add_defense or random.randf() < 0.5):
			attack_kinds += 1
		else:
			defense_kinds += 1
	var selected := _pick_kinds(attacks, attack_kinds, random)
	selected.append_array(_pick_kinds(defenses, defense_kinds, random))
	# Center role totals near 1:1 while allowing each deck its own attack bias.
	return distribute(selected, count, random, true)


static func special_cards(pool: Array, count: int, capacity: int, random: RandomNumberGenerator) -> Array[Dictionary]:
	if count == 0:
		return []
	var kinds := roll_kind_count(capacity, 1, mini(count, pool.size()), random)
	return distribute(_pick_kinds(pool, kinds, random), count, random)


static func _pick_kinds(pool: Array, count: int, random: RandomNumberGenerator) -> Array[Dictionary]:
	var remaining := pool.duplicate()
	var result: Array[Dictionary] = []
	for index in range(count):
		result.append(remaining.pop_at(random.randi_range(0, remaining.size() - 1)))
	return result


static func _roll_basic_attack_share(random: RandomNumberGenerator) -> float:
	# Redraw invalid probabilities instead of clamping them into endpoint spikes.
	var share := random.randfn(0.5, BASIC_ROLE_STDDEV)
	while share < 0.0 or share > 1.0:
		share = random.randfn(0.5, BASIC_ROLE_STDDEV)
	return share


## Each selected kind appears once. Further copies use inverse-count weights:
## a card present once is twice as likely as a card already present twice.
static func distribute(selected: Array, count: int, random: RandomNumberGenerator, balance_basic_roles := false) -> Array[Dictionary]:
	assert(not selected.is_empty() and count >= selected.size())
	# One shared probability per deck adds variation beyond independent coin flips.
	var attack_share := _roll_basic_attack_share(random) if balance_basic_roles else 0.5
	var result: Array[Dictionary] = []
	var copies: Array[int] = []
	for card in selected:
		result.append(card)
		copies.append(1)
	while result.size() < count:
		var role := ("attack" if random.randf() < attack_share else "defense") if balance_basic_roles else ""
		var total_weight := 0.0
		for index in range(copies.size()):
			if role.is_empty() or str(selected[index].get("basic_role", "")) == role:
				total_weight += 1.0 / float(copies[index])
		assert(total_weight > 0.0)
		var roll := random.randf() * total_weight
		var picked := selected.size() - 1
		for index in range(selected.size()):
			if not role.is_empty() and str(selected[index].get("basic_role", "")) != role:
				continue
			picked = index
			roll -= 1.0 / float(copies[index])
			if roll < 0.0:
				picked = index
				break
		result.append(selected[picked])
		copies[picked] += 1
	# Selection order must not determine the position of a kind in generated decks.
	for index in range(result.size() - 1, 0, -1):
		var other := random.randi_range(0, index)
		var card: Dictionary = result[index]
		result[index] = result[other]
		result[other] = card
	return result
