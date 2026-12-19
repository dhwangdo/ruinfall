extends SceneTree

const Sampling = preload("res://scripts/deck_card_sampling.gd")
const SAMPLES := 10000


func _initialize() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 2026120140
	assert(Sampling.roll_special_count(0, random) == 0)
	for slots in [1, 2, 3, 7, 10, 17, 20, 23, 25, 30, 40, 60]:
		var total := 0.0
		var squares := 0.0
		for sample in range(SAMPLES):
			var count := Sampling.roll_special_count(slots, random)
			assert(count >= 0 and count <= slots)
			total += count
			squares += count * count
		var bag_size := roundi(slots * 1.33)
		var p := 0.55
		var fraction := fposmod(bag_size * p, 1.0)
		var rounding_variance := fraction * (1.0 - fraction)
		var expected_variance := rounding_variance
		if bag_size > 1:
			expected_variance = slots * p * (1.0 - p) * (bag_size - slots) / (bag_size - 1) \
				+ float(slots * (slots - 1)) / (bag_size * (bag_size - 1)) * rounding_variance
		var mean := total / SAMPLES
		var variance := (squares - total * total / SAMPLES) / (SAMPLES - 1)
		assert(absf(mean - slots * p) < 6.0 * sqrt(expected_variance / SAMPLES) + 0.005)
		assert(absf(variance - expected_variance) < expected_variance * 0.1 + 0.005)
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 42
	b.seed = 42
	for slots in range(100):
		assert(Sampling.roll_special_count(slots, a) == Sampling.roll_special_count(slots, b))
	print("PASS: special cards have 55% mean, finite bag variance and seeded determinism")
	quit()
