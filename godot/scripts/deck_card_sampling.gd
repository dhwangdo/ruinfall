extends RefCounted

const BAG_MULTIPLIER := 1.33
const FILLER_RATIOS := [5.0 / 12.0, 3.0 / 12.0, 4.0 / 12.0] # Basic, special, empty.


static func roll_filler_counts(slot_count: int, random: RandomNumberGenerator) -> Dictionary:
	assert(slot_count >= 0)
	if slot_count == 0:
		return {"basic": 0, "special": 0, "empty": 0}
	var bag_size := roundi(float(slot_count) * BAG_MULTIPLIER)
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
## At capacity 20, basic and special rolls each center on three kinds before their offsets.
static func roll_kind_count(capacity: int, minimum: int, maximum: int, random: RandomNumberGenerator, is_basic := false) -> int:
	if maximum <= 0:
		return 0
	var center := maxf(1.0, float(capacity) / 10.0 + (1.0 if is_basic else 0.0))
	var lower := floori(center)
	var fraction := center - float(lower)
	var kinds: int
	if is_basic:
		var rounded := lower + int(random.randf() < fraction)
		kinds = rounded - int(random.randf() < 0.5)
	else:
		kinds = _roll_special_kinds(lower, fraction, random)
	return clampi(kinds, mini(minimum, maximum), maximum)


static func _roll_special_kinds(lower: int, fraction: float, random: RandomNumberGenerator) -> int:
	# Blend the original offset weights. Move 10 percentage points from the
	# low tail to the high tail halfway between integer centers, tapering to zero at either end.
	var transfer := 0.2 * minf(fraction, 1.0 - fraction)
	var low_tail := 0.2 * (1.0 - fraction) - transfer
	var lower_center := lerpf(0.6, 0.2, fraction)
	var upper_center := lerpf(0.2, 0.6, fraction)
	var roll := float(random.randi()) / 4294967296.0
	var kinds_before_shift := lower + 2
	if roll < low_tail:
		kinds_before_shift = lower - 1
	elif roll < low_tail + lower_center:
		kinds_before_shift = lower
	elif roll < low_tail + lower_center + upper_center:
		kinds_before_shift = lower + 1
	return maxi(1, kinds_before_shift) + 1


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
	var selected_attacks := _pick_kinds(attacks, attack_kinds, random)
	var selected_defenses := _pick_kinds(defenses, defense_kinds, random)
	var bag_size := roundi(float(count) * BAG_MULTIPLIER)
	var attack_slots := bag_size / 2
	if bag_size % 2 == 1:
		attack_slots += random.randi_range(0, 1)
	var extra_copies: Array[Dictionary] = []
	_append_extra_copies(extra_copies, selected_attacks, attack_slots, random)
	_append_extra_copies(extra_copies, selected_defenses, bag_size - attack_slots, random)
	selected_attacks.append_array(selected_defenses)
	return _draw_card_copies(selected_attacks, extra_copies, count, random)


static func special_cards(pool: Array, count: int, capacity: int, random: RandomNumberGenerator) -> Array[Dictionary]:
	if count == 0:
		return []
	var kinds := roll_kind_count(capacity, 1, mini(count, pool.size()), random)
	var selected := _pick_kinds(pool, kinds, random)
	var bag_size := roundi(float(count) * BAG_MULTIPLIER)
	var extra_copies: Array[Dictionary] = []
	_append_extra_copies(extra_copies, selected, bag_size, random)
	return _draw_card_copies(selected, extra_copies, count, random)


static func weighted_card_index(pool: Array, random: RandomNumberGenerator) -> int:
	var weights := PackedFloat32Array()
	var uniform := true
	weights.resize(pool.size())
	for index in range(pool.size()):
		var weight := float(pool[index].get("spawn_weight", 1.0))
		assert(weight > 0.0, "Card spawn weights must be positive")
		weights[index] = weight
		uniform = uniform and weights[index] == weights[0]
	if uniform:
		return random.randi_range(0, pool.size() - 1)
	return random.rand_weighted(weights)


static func _pick_kinds(pool: Array, count: int, random: RandomNumberGenerator) -> Array[Dictionary]:
	var remaining := pool.duplicate()
	var result: Array[Dictionary] = []
	for _index in range(count):
		result.append(remaining.pop_at(weighted_card_index(remaining, random)))
	return result


## The full quota includes one guaranteed copy of each kind. Fill the rest
## evenly and give the leftover slots to distinct random kinds in the group.
static func _append_extra_copies(bag: Array[Dictionary], selected: Array[Dictionary], slots: int, random: RandomNumberGenerator) -> void:
	var kinds := selected.size()
	assert(kinds > 0 and slots >= kinds)
	var copies_per_kind := slots / kinds
	for card in selected:
		for _copy in range(copies_per_kind - 1):
			bag.append(card)
	var remainder := slots % kinds
	if remainder > 0:
		var remaining := selected.duplicate()
		for _copy in range(remainder):
			bag.append(remaining.pop_at(random.randi_range(0, remaining.size() - 1)))


static func _draw_card_copies(guaranteed: Array[Dictionary], bag: Array[Dictionary], count: int, random: RandomNumberGenerator) -> Array[Dictionary]:
	var result := guaranteed.duplicate()
	while result.size() < count:
		result.append(bag.pop_at(random.randi_range(0, bag.size() - 1)))
	# Selection order must not determine the position of a kind in generated decks.
	for index in range(result.size() - 1, 0, -1):
		var other := random.randi_range(0, index)
		var card: Dictionary = result[index]
		result[index] = result[other]
		result[other] = card
	return result
