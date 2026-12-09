extends SceneTree

const Model = preload("res://scripts/deck_generation_model.gd")
const N := 10000


func _initialize() -> void:
	var report := []
	var reference: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Model.TABLE_PATH))
	assert(reference.regions.size() == 10)
	assert(Model.score([0, 1, 1, 0, 0]) == 13)
	for region in range(1, 11):
		var random := RandomNumberGenerator.new()
		random.seed = 2026111800 + region
		var means := [0.5 + region / 2.0, 0.5625 + 0.375 * region, 0.1875 + 0.125 * region, 0.3 * region, 0.25 + region / 4.0]
		var sigma := 6.0 + 2.0 * (region - 1)
		var cap_sigma_target := 3.5 + 0.35 * (region - 1)
		var total_rare_sigma_target := 0.55 + 0.05 * (region - 1)
		var fit: Dictionary = reference.regions[region - 1]
		assert(is_equal_approx(float(fit.total_rare_sigma), total_rare_sigma_target))
		var sums := [0.0,0.0,0.0,0.0,0.0]
		var outer := []
		for i in range(5):
			outer.append([0.0,0.0,0.0,0.0,0.0])
		for sample in range(N):
			var shape := Model.roll(region, random)
			assert(shape.model == "maxent-v2")
			var v := [shape.x,shape.y1,shape.y2,shape.z,shape.w]
			assert(Model.valid(v))
			assert(Model.score(v) == shape.spent and shape.spent <= fit.score_cap)
			for i in range(5):
				sums[i] += float(v[i])
				for j in range(5):
					outer[i][j] += float(v[i]) * float(v[j])
		var covariance := []
		var average := []
		var score_mean := 0.0
		var score_variance := 0.0
		for i in range(5):
			average.append(sums[i] / N)
			score_mean += average[i] * Model.VALUES[i]
			var row := []
			for j in range(5):
				var value: float = (outer[i][j] - sums[i] * sums[j] / N) / (N - 1)
				row.append(value)
				score_variance += Model.VALUES[i] * Model.VALUES[j] * value
			covariance.append(row)
			var diag_var: float = maxf(0.01, float(covariance[i][i]))
			assert(absf(average[i] - means[i]) < 6.5 * sqrt(diag_var / N))
		var score_sigma := sqrt(score_variance)
		var cap_sigma := 5.0 * sqrt(float(covariance[0][0]))
		assert(absf(score_sigma - sigma) < 0.05 * sigma)
		assert(absf(cap_sigma - cap_sigma_target) < 0.06 * cap_sigma_target)
		var total_rare_mean: float = average[1] + average[2]
		var total_rare_sigma := sqrt(float(covariance[1][1]) + 2.0 * float(covariance[1][2]) + float(covariance[2][2]))
		assert(absf(total_rare_mean - (0.75 + 0.5 * region)) < 6.5 * total_rare_sigma_target / sqrt(N))
		assert(absf(total_rare_sigma - total_rare_sigma_target) < 0.06 * total_rare_sigma_target)
		report.append({"region": region, "samples": N, "mean": average, "covariance": covariance,
			"score_mean": score_mean, "score_stddev": score_sigma,
			"capacity_mean": 20.0 + 5.0 * float(average[0]), "capacity_stddev": cap_sigma,
			"total_rare_mean": total_rare_mean, "total_rare_stddev": total_rare_sigma})
		print("region %d: rare filled %.4f, empty %.4f, total %.4f +/- %.4f | score %.3f +/- %.3f | cap %.2f +/- %.2f" % [
			region, average[1], average[2], total_rare_mean, total_rare_sigma,
			score_mean, score_sigma, 20.0 + 5.0 * float(average[0]), cap_sigma])
	var save := FileAccess.open(ProjectSettings.globalize_path("res://../work/deck_maxent_runtime_stats.json"), FileAccess.WRITE)
	if save:
		save.store_string(JSON.stringify(report))
	print("PASS: 100000 samples, means, score, capacity, total rare slot dispersion, feasibility")
	quit()
