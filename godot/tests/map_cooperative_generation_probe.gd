extends SceneTree

const Rules = preload("res://scripts/map_rules.gd")
const Job = preload("res://scripts/run_map_generation_job.gd")
var job: RefCounted
var results: Array[Dictionary] = []
var finished := false

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	job = Job.new()
	job.start(123456, 1, true)
	var frames := 0
	while not job.is_finished():
		job.advance()
		results.append_array(job.poll_ready_chunks())
		frames += 1
		await process_frame
	assert(results.size() == 7)
	assert(frames > 7, "Cooperative generation must yield inside each region")
	for item in results:
		var expected := Rules.create_empty_map(123456)
		Rules.generate_region(expected, int(item.region), 123456)
		var actual: Dictionary = item.chunk.duplicate(true)
		actual["pregenerated_floor_decks"] = {}
		assert(JSON.stringify(actual, "", true) == JSON.stringify(expected, "", true),
			"Slicing must preserve the seeded terrain, enemies, features and drops")
	# Cancellation must not publish a partial region or corrupt a restarted job.
	job.start(987654, 1, true)
	job.advance()
	job.cancel_and_wait()
	await process_frame
	assert(job.poll_ready_chunks().is_empty())
	assert(job.is_finished())
	job.start(987654, 7, true)
	while not job.is_finished():
		job.advance()
		var chunks: Array = job.poll_ready_chunks()
		for item in chunks:
			assert(int(item.region) == 7)
		await process_frame
	print("PASS cooperative generation: seven seeded regions match synchronous output; cancellation and restart")
	quit()
