extends SceneTree

const Sampling = preload("res://scripts/deck_card_sampling.gd")
const KEYS := ["basic", "special", "empty"]
const SAMPLES := 10000


func _initialize() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 2026120140
	assert(Sampling.roll_filler_counts(0, random) == {"basic": 0, "special": 0, "empty": 0})
	for slots in [1, 2, 3, 7, 10, 17, 20, 23, 25, 30, 40, 60]:
		var sums := [0.0, 0.0, 0.0]
		var squares := [0.0, 0.0, 0.0]
		var seen := {}
		for sample in range(SAMPLES):
			var counts := Sampling.roll_filler_counts(slots, random)
			assert(counts.basic + counts.special + counts.empty == slots)
			seen[str(counts)] = true
			for index in range(KEYS.size()):
				var value := int(counts[KEYS[index]])
				assert(value >= 0 and value <= slots)
				sums[index] += value
				squares[index] += value * value
		assert(seen.size() > 1)
		var bag_size := maxi(slots, roundi(slots * 1.33))
		var report := []
		for index in range(KEYS.size()):
			var p := float([5.0 / 12.0, 3.0 / 12.0, 4.0 / 12.0][index])
			var bag_target := bag_size * p
			var fraction := bag_target - floorf(bag_target)
			var rounding_variance := fraction * (1.0 - fraction)
			var expected_variance := rounding_variance
			if bag_size > 1:
				# Total variance = finite-population variance + stochastic rounding.
				expected_variance = slots * p * (1.0 - p) * (bag_size - slots) / float(bag_size - 1) \
					+ float(slots * (slots - 1)) / float(bag_size * (bag_size - 1)) * rounding_variance
			var mean := float(sums[index]) / SAMPLES
			var variance := (float(squares[index]) - float(sums[index]) * float(sums[index]) / SAMPLES) / (SAMPLES - 1)
			assert(absf(mean - slots * p) < 6.0 * sqrt(expected_variance / SAMPLES) + 0.005)
			assert(absf(variance - expected_variance) < expected_variance * 0.1 + 0.005)
			if slots >= 10:
				assert(variance < 0.4 * slots * p * (1.0 - p))
			report.append("%s %.3f +/- %.3f" % [KEYS[index], mean, sqrt(variance)])
		if slots in [20, 30, 40]:
			print("slots %d / bag %d: %s" % [slots, bag_size, "; ".join(report)])
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 42
	b.seed = 42
	for slots in range(100):
		assert(Sampling.roll_filler_counts(slots, a) == Sampling.roll_filler_counts(slots, b))
	print("PASS: 120000 bag draws, unbiased 5:3:4 means, hypergeometric variance with rounding, small/zero slots, stochastic outcomes and seeded determinism")
	quit()
