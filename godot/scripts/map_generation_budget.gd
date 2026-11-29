extends RefCounted

# One private budget per cooperative job. No global RNG or mutable map is shared.
const SLICE_USEC := 3000
var tree: SceneTree
var cancelled := false
var slice_started := Time.get_ticks_usec()
var max_slice_usec := 0
var yields := 0
var stage_name := ""
var stage_started := 0
var stage_work_usec := 0
var stages: Dictionary = {}

func _init(scene_tree: SceneTree) -> void:
	tree = scene_tree

func should_yield() -> bool:
	if cancelled:
		return true
	return Time.get_ticks_usec() - slice_started >= SLICE_USEC

func next_frame() -> void:
	if cancelled:
		return
	var now := Time.get_ticks_usec()
	max_slice_usec = maxi(max_slice_usec, now - slice_started)
	if stage_started > 0:
		stage_work_usec += now - stage_started
	yields += 1
	await tree.process_frame
	slice_started = Time.get_ticks_usec()
	stage_started = slice_started

func begin_stage(label: String) -> void:
	finish_stage()
	stage_name = label
	stage_started = Time.get_ticks_usec()
	stage_work_usec = 0

func finish_stage() -> void:
	if stage_name.is_empty():
		return
	stage_work_usec += Time.get_ticks_usec() - stage_started
	stages[stage_name] = float(stages.get(stage_name, 0.0)) + stage_work_usec / 1000.0
	stage_name = ""
	stage_started = 0

func report(region: int) -> void:
	finish_stage()
	print("[Map generation] ", JSON.stringify({"region": region,
		"work_ms": stages, "max_slice_ms": max_slice_usec / 1000.0, "yields": yields}))
	stages.clear()
	max_slice_usec = 0
	yields = 0
