extends RefCounted

const Editions = preload("res://scripts/deck_editions.gd")
const CardStickers = preload("res://scripts/stickers.gd")
# Keep w in the saved shape, fixed at zero while stickers are disabled.
const VALUES := [12, 8, 5, 15, 5 if CardStickers.ENABLED else 0]
# The last stage groups rare pairs by point cost. Earlier stages can be drawn with a fixed pair.
const SCORE_GROUPS := [0, 3, 4, 1] if CardStickers.ENABLED else [0, 3, 1]
const TABLE_PATH := "res://assets/data/deck_maxent.json"
const PERMANENT_TABLE_PATH := "res://assets/data/permanent_deck_counts.json"
const PERMANENT_POINTS := [6, 9, 15]
static var _permanent_rows: Array = []
static var _fits: Dictionary = {}
static var _samplers: Dictionary = {}
static var _prepared := false
static var _patterns: Dictionary = {}


static func _prepare() -> void:
	if _prepared:
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TABLE_PATH))
	assert(data.get("model", "") == "maxent-v2", "Missing maximum entropy deck coefficients")
	assert(data.get("sampler", "") == "score-dp-rare-pair", "Rebuild deck_maxent.json for rare slot constraints")
	assert(int(data.get("minimum_basic_cards", -1)) == 2, "Rebuild deck_maxent.json for minimum slot constraints")
	for i in range(5):
		assert(int(data.weights[i]) == VALUES[i], "Deck values changed: rebuild deck_maxent.json")
	assert(data.edition_ids.size() == Editions.IDS.size(), "Edition catalogue changed: rebuild deck_maxent.json")
	for i in range(Editions.IDS.size()):
		var id: String = Editions.IDS[i]
		assert(str(data.edition_ids[i]) == id and int(data.edition_scores.get(id, -1)) == int(Editions.SCORES[id]),
			"Edition catalogue changed: rebuild deck_maxent.json")
	for row in data.regions:
		_fits[int(row.region)] = row
	_prepared = true
	# Track reachable (gambit, fantastic, bound_count) tuples per score via DP instead of 2^N bitmask enumeration.
	var reachable: Dictionary = {0: {0: true}}
	for id in Editions.IDS:
		var pts := int(Editions.SCORES[id])
		var add_gambit := 1 if id == "gambit" else 0
		var add_fantastic := 1 if id == "fantastic" else 0
		var add_bound := 1 if id in ["legendLeo", "legendHorologium"] else 0
		var next_reachable: Dictionary = {}
		for score_key in reachable:
			next_reachable[score_key] = reachable[score_key].duplicate()
		for score_key in reachable:
			var next_score := int(score_key) + pts
			if not next_reachable.has(next_score):
				next_reachable[next_score] = {}
			var dest: Dictionary = next_reachable[next_score]
			for packed in reachable[score_key]:
				var p := int(packed)
				var g := (p >> 4) & 1
				var f := (p >> 3) & 1
				var b := p & 7
				var np := ((g | add_gambit) << 4) | ((f | add_fantastic) << 3) | (b + add_bound)
				dest[np] = true
		reachable = next_reachable
	_patterns.clear()
	for score_key in reachable:
		var list: Array = []
		for packed in reachable[score_key]:
			var p := int(packed)
			list.append([(p >> 4) & 1, (p >> 3) & 1, p & 7])
		_patterns[int(score_key)] = list


static func score(v: Array) -> int:
	var result := 0
	for i in range(5):
		result += int(v[i]) * VALUES[i]
	return result


static func final_capacity(v: Array, editions: Array) -> int:
	var capacity := 20 + 5 * int(v[0]) - (20 if editions.has("gambit") else 0)
	return floori(capacity * 0.8) if editions.has("fantastic") else capacity


static func compatible(v: Array, editions: Array, permanent_count := 0) -> bool:
	var capacity := final_capacity(v, editions)
	var bound_count := int(editions.has("legendLeo")) + int(editions.has("legendHorologium"))
	return capacity > 0 and int(v[1]) + int(v[2]) + bound_count + 2 + permanent_count <= capacity \
		and int(v[4]) <= (capacity - int(v[2]) - 2 - permanent_count if CardStickers.ENABLED else 0)


static func _pattern_compatible(v: Array, pattern: Array, permanent_count := 0) -> bool:
	var capacity := 20 + 5 * int(v[0]) - 20 * int(pattern[0])
	if int(pattern[1]) > 0:
		capacity = floori(capacity * 0.8)
	var bound_count := int(pattern[2])
	return capacity > 0 and int(v[1]) + int(v[2]) + bound_count + 2 + permanent_count <= capacity \
		and int(v[4]) <= (capacity - int(v[2]) - 2 - permanent_count if CardStickers.ENABLED else 0)


static func valid(v: Array, permanent_count := 0) -> bool:
	for n in v:
		if n < 0:
			return false
	for pattern in _patterns.get(int(v[3]), []):
		if _pattern_compatible(v, pattern, permanent_count):
			return true
	return false


static func _integer_sample(mean: float, variance: float, random: RandomNumberGenerator, maximum := 100000) -> int:
	if mean <= 0.0:
		return 0
	var low := floori(mean)
	var fraction := mean - low
	var minimum_variance := fraction * (1.0 - fraction)
	var high := mini(maximum, ceili(mean + variance / mean) + 1)
	var high_variance := mean * (high - mean)
	var mix := clampf((variance - minimum_variance) / maxf(0.000001, high_variance - minimum_variance), 0.0, 1.0)
	if random.randf() < mix:
		return high if random.randf() < mean / high else 0
	return low + (1 if random.randf() < fraction else 0)


static func _fallback_roll(region: int, random: RandomNumberGenerator) -> Dictionary:
	_prepare()
	var r := maxi(1, region)
	var squared_weights := 0.0
	for weight in VALUES:
		squared_weights += weight * weight
	var variance := pow(6.0 + 2.0 * (r - 1), 2) / squared_weights
	var edition_total := 0
	for id in Editions.IDS:
		edition_total += int(Editions.SCORES[id])
	var means := [0.7 + r / 2.0, 0.5625 + 0.375 * r, 0.1875 + 0.125 * r,
		minf(float(edition_total - 1), 0.3 * r), 0.25 + r / 4.0 if CardStickers.ENABLED else 0.0]
	var v: Array = []
	while true:
		v = []
		for i in range(5):
			v.append(_integer_sample(means[i], variance, random, edition_total if i == 3 else 100000))
		if valid(v):
			break
	return {"k": r, "x": v[0], "y1": v[1], "y2": v[2], "z": v[3], "w": v[4],
		"spent": score(v), "model": "moments-fallback"}


static func _sample_cdf(cdf: Array, random: RandomNumberGenerator) -> int:
	var u := random.randf()
	var low := 0
	var high := cdf.size() - 1
	while low < high:
		var middle := (low + high) / 2
		if u < float(cdf[middle]):
			high = middle
		else:
			low = middle + 1
	return low


static func _rare_score_options(fit: Dictionary) -> Dictionary:
	var score_cap := int(fit.score_cap)
	var total_mean := float(fit.mean[1]) + float(fit.mean[2])
	var total_beta := float(fit.total_rare_beta)
	var buckets: Array = []
	buckets.resize(score_cap + 1)
	var max_log_weight := -INF
	for filled in range(int(fit.upper[1]) + 1):
		var filled_score := int(VALUES[1]) * filled
		var filled_log := float(fit.linear[1]) * filled
		for empty in range(int(fit.upper[2]) + 1):
			var rare_score := filled_score + int(VALUES[2]) * empty
			if rare_score > score_cap:
				break
			var total_delta := float(filled + empty) - total_mean
			var log_weight := filled_log + float(fit.linear[2]) * empty - total_beta * total_delta * total_delta
			if buckets[rare_score] == null:
				buckets[rare_score] = []
			buckets[rare_score].append([filled, empty, log_weight])
			max_log_weight = maxf(max_log_weight, log_weight)
	var weights := PackedFloat64Array()
	weights.resize(buckets.size())
	for i in range(buckets.size()):
		if buckets[i] == null:
			continue
		for choice in buckets[i]:
			var weight := exp(float(choice[2]) - max_log_weight)
			weights[i] += weight
			choice[2] = weights[i]
	return {"weights": weights, "splits": buckets}


static func _get_score_dp_sampler(region: int) -> Dictionary:
	if _samplers.has(region):
		return _samplers[region]
	var fit: Dictionary = _fits[region]
	var s_cap := int(fit.score_cap)
	var s_mean := float(fit.score_mean)
	var gamma := float(fit.gamma)
	var cap_beta := float(fit.cap_beta)
	var mean_x := float(fit.mean[0])
	var upper: Array = fit.upper
	var linear: Array = fit.linear
	var rare := _rare_score_options(fit)

	# The rare stage sums all filled/empty combinations that have the same point cost.
	var wts: Array = []
	var dp: Array = []
	var dp0 := PackedFloat64Array()
	dp0.resize(s_cap + 1)
	dp0[0] = 1.0
	dp.append(dp0)
	for stage in range(SCORE_GROUPS.size()):
		var i: int = SCORE_GROUPS[stage]
		var ai: int = 1 if i == 1 else VALUES[i]
		var wi := PackedFloat64Array()
		if i == 1:
			wi = rare.weights
		else:
			wi.resize(int(upper[i]) + 1)
			var max_log_weight := -INF
			for val in range(wi.size()):
				wi[val] = float(linear[i]) * val
				if i == 0:
					var delta := float(val) - mean_x
					wi[val] -= cap_beta * delta * delta
				max_log_weight = maxf(max_log_weight, wi[val])
			for val in range(wi.size()):
				wi[val] = exp(wi[val] - max_log_weight)
		wts.append(wi)
		var prev: PackedFloat64Array = dp[stage]
		var next_dp := PackedFloat64Array()
		next_dp.resize(s_cap + 1)
		for s in range(s_cap + 1):
			var pv := prev[s]
			if pv == 0.0:
				continue
			for val in range(wi.size()):
				var ns := s + ai * val
				if ns > s_cap:
					break
				next_dp[ns] += pv * wi[val]
		dp.append(next_dp)

	var total_dp: PackedFloat64Array = dp.back()
	var log_w := PackedFloat64Array()
	log_w.resize(s_cap + 1)
	var max_log := -1e30
	for s in range(s_cap + 1):
		var cnt := total_dp[s]
		if cnt > 0.0:
			var diff := float(s) - s_mean
			var lw := log(cnt) - gamma * diff * diff
			log_w[s] = lw
			if lw > max_log:
				max_log = lw
		else:
			log_w[s] = -1e30

	var score_cdf: Array = []
	score_cdf.resize(s_cap + 1)
	var acc := 0.0
	for s in range(s_cap + 1):
		if log_w[s] > -1e29:
			acc += exp(log_w[s] - max_log)
		score_cdf[s] = acc
	for s in range(s_cap + 1):
		score_cdf[s] = float(score_cdf[s]) / acc
	score_cdf[s_cap] = 1.0

	var sampler := {"dp": dp, "wts": wts, "rare_splits": rare.splits, "score_cdf": score_cdf}
	_samplers[region] = sampler
	return sampler


static func _draw_shape_at_score(total_score: int, sampler: Dictionary, random: RandomNumberGenerator,
		fixed_rare := Vector2i(-1, -1)) -> Array:
	var dp: Array = sampler["dp"]
	var wts: Array = sampler["wts"]
	var rem_s := total_score
	var v := [0, 0, 0, 0, 0]
	var last_stage := SCORE_GROUPS.size() - 1
	if fixed_rare.x >= 0:
		v[1] = fixed_rare.x
		v[2] = fixed_rare.y
		rem_s -= VALUES[1] * fixed_rare.x + VALUES[2] * fixed_rare.y
		last_stage -= 1
	var available: PackedFloat64Array = dp[last_stage + 1]
	if rem_s < 0 or rem_s >= available.size() or available[rem_s] <= 0.0:
		return []
	for stage in range(last_stage, -1, -1):
		var i: int = SCORE_GROUPS[stage]
		var ai: int = 1 if i == 1 else VALUES[i]
		var prev: PackedFloat64Array = dp[stage]
		var wi: PackedFloat64Array = wts[stage]
		var target := random.randf() * float((dp[stage + 1] as PackedFloat64Array)[rem_s])
		var acc := 0.0
		var chosen := 0
		for val in range(wi.size()):
			var ps := rem_s - ai * val
			if ps < 0:
				break
			var term := prev[ps] * wi[val]
			if term > 0.0:
				chosen = val
				acc += term
				if acc >= target:
					break
		rem_s -= ai * chosen
		if i == 1:
			var split_target := random.randf() * wi[chosen]
			var choices: Array = sampler.rare_splits[chosen]
			var split: Array = choices.back()
			for choice in choices:
				if split_target < float(choice[2]):
					split = choice
					break
			v[1] = split[0]
			v[2] = split[1]
		else:
			v[i] = chosen
	return v


static func _shape_dict(region: int, v: Array) -> Dictionary:
	return {"k": region, "x": v[0], "y1": v[1], "y2": v[2], "z": v[3], "w": v[4],
		"spent": score(v), "model": "maxent-v2"}


static func roll(region: int, random: RandomNumberGenerator) -> Dictionary:
	_prepare()
	var r := maxi(1, region)
	if not _fits.has(r):
		return _fallback_roll(r, random)
	var sampler := _get_score_dp_sampler(r)
	while true:
		var v := _draw_shape_at_score(_sample_cdf(sampler.score_cdf, random), sampler, random)
		if not v.is_empty() and valid(v):
			return _shape_dict(r, v)
	return {}


static func roll_with_permanents(region: int, random: RandomNumberGenerator) -> Dictionary:
	var base := roll(region, random)
	var r := int(base.k)
	if not _fits.has(r):
		return base
	if _permanent_rows.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PERMANENT_TABLE_PATH))
		for i in range(PERMANENT_POINTS.size()):
			assert(int(data.points[i]) == PERMANENT_POINTS[i], "Rebuild permanent_deck_counts.json")
		_permanent_rows = data["rows"]
	var rows: Array = _permanent_rows[mini(r, _permanent_rows.size()) - 1]
	var sample := float(random.randi()) / 4294967296.0
	var low := 0
	var high := rows.size() - 1
	while low < high:
		var middle := (low + high) / 2
		if sample < float(rows[middle][3]):
			high = middle
		else:
			low = middle + 1
	var row: Array = rows[low]
	var counts := [int(row[0]), int(row[1]), int(row[2])]
	var count: int = counts[0] + counts[1] + counts[2]
	if count == 0:
		return base
	var points := 0
	for i in range(PERMANENT_POINTS.size()):
		points += counts[i] * PERMANENT_POINTS[i]
	var sampler := _get_score_dp_sampler(r)
	var rare_slots := Vector2i(int(base.y1), int(base.y2))
	var minimum_x := maxi(0, ceili((rare_slots.x + rare_slots.y + count + 2 - 20) / 5.0))
	var fallback_values := [minimum_x, rare_slots.x, rare_slots.y, 0, 0]
	# Keep the original slots unless even the cheapest deck with them is over the cap.
	if score(fallback_values) + points > int(_fits[r].score_cap):
		rare_slots = Vector2i(-1, -1)
		fallback_values = [0, 0, 0, 0, 0]
	var shape := {}
	for _budget_attempt in range(48):
		var ordinary_budget := int(base.spent) - points
		for _shape_attempt in range(16):
			var v := _draw_shape_at_score(ordinary_budget, sampler, random, rare_slots)
			if v.is_empty():
				break
			if valid(v, count):
				shape = _shape_dict(r, v)
				break
		if not shape.is_empty():
			break
		base = roll(r, random)
	if shape.is_empty():
		shape = _shape_dict(r, fallback_values)
	shape["permanent_counts"] = counts
	shape["spent"] = int(shape.spent) + points
	return shape


static func editions_for(shape: Dictionary, random: RandomNumberGenerator) -> Array[String]:
	_prepare()
	var v := [shape.x, shape.y1, shape.y2, shape.z, shape.w]
	var permanent_count := 0
	for count in shape.get("permanent_counts", []):
		permanent_count += int(count)
	# Preserve tier-weighted selection when it produces a valid exact pack.
	for _attempt in range(64):
		var ids := Editions.roll(int(shape.z), random)
		var points := 0
		for id in ids:
			points += int(Editions.SCORES[id])
		if points == int(shape.z) and compatible(v, ids, permanent_count):
			return ids
	var shuffled: Array[String] = Editions.IDS.duplicate()
	for i in range(shuffled.size() - 1, 0, -1):
		var j := random.randi_range(0, i)
		var tmp := shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = tmp
	var found: Array[String] = []
	if _find_compatible_pack(shuffled, 0, int(shape.z), v, [], found, permanent_count):
		return found
	return []


static func _find_compatible_pack(ids: Array[String], index: int, remaining: int, v: Array, current: Array[String], result: Array[String], permanent_count: int) -> bool:
	if remaining == 0:
		if compatible(v, current, permanent_count):
			result.assign(current)
			return true
		return false
	if remaining < 0 or index >= ids.size():
		return false
	var id := ids[index]
	var pts := int(Editions.SCORES[id])
	if pts <= remaining:
		current.append(id)
		if _find_compatible_pack(ids, index + 1, remaining - pts, v, current, result, permanent_count):
			return true
		current.pop_back()
	return _find_compatible_pack(ids, index + 1, remaining, v, current, result, permanent_count)
