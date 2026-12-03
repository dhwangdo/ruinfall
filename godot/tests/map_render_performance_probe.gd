extends SceneTree

const MapRules = preload("res://scripts/map_rules.gd")


class AuditedView extends "res://scripts/map_view.gd":
	var world_draws := 0
	var overlay_draws := 0
	var fog_mask_checks := 0
	var tracked_cell := Vector2i(-999, -999)
	var tracked_mask := -1

	func _draw() -> void:
		world_draws += 1
		super._draw()

	func _draw_overlay_markers() -> void:
		overlay_draws += 1
		super._draw_overlay_markers()

	func _compute_unseen_fog_mask(position: Vector2i, is_rock: bool, walkable_cells: Dictionary,
		chasm_cells: Dictionary, seen_cells: Dictionary) -> int:
		fog_mask_checks += 1
		var mask := super._compute_unseen_fog_mask(position, is_rock, walkable_cells, chasm_cells, seen_cells)
		if position == tracked_cell:
			tracked_mask = mask
		return mask


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 800)
	var map_view := AuditedView.new()
	map_view.size = Vector2(1280, 800)
	root.add_child(map_view)
	var player := Vector2i(70, 20)
	var walkable := {}
	for y in range(110):
		for x in range(180):
			walkable[Vector2i(x, y)] = true
	var hidden := player + Vector2i(2, 0)
	var seen := walkable.duplicate()
	seen.erase(hidden)
	var map_data := {"seed": 717, "walkable": walkable, "seen": seen, "visible_now": {player: true}}
	map_view.tracked_cell = hidden + Vector2i.LEFT
	map_view.configure(map_data, player, [], Vector2(player) + Vector2(0.5, 0.5), 85.0)
	await process_frame
	await process_frame
	var initial_checks := map_view.fog_mask_checks
	assert(initial_checks > 0 and initial_checks < seen.size() / 10)
	assert(map_view.tracked_mask == 2, "Fog must mark the unseen tile to the east")

	map_view.camera_center.x += 1.0
	map_view.queue_redraw()
	await process_frame
	await process_frame
	assert(map_view.fog_mask_checks == initial_checks, "Small camera moves should reuse fog")

	seen[hidden] = true
	map_view.queue_redraw()
	await process_frame
	await process_frame
	var reveal_checks := map_view.fog_mask_checks - initial_checks
	assert(reveal_checks > 0 and reveal_checks < seen.size() / 10)
	assert(map_view.tracked_mask == 0, "Revealing the tile should clear its neighboring fog")

	var replacement_seen := seen.duplicate()
	replacement_seen.erase(hidden)
	replacement_seen[Vector2i(180, 100)] = true
	var replacement := map_data.duplicate()
	replacement["seen"] = replacement_seen
	map_view.configure(replacement, player, [], map_view.camera_center, 85.0)
	await process_frame
	await process_frame
	assert(map_view.tracked_mask == 2, "Replacing a map invalidates fog even when its seen count matches")

	var prior_bounds: Rect2i = map_view._fog_tile_bounds
	var prior_checks := map_view.fog_mask_checks
	map_view.camera_center.x += 50.0
	map_view.queue_redraw()
	await process_frame
	await process_frame
	assert(map_view._fog_tile_bounds != prior_bounds)
	assert(map_view._fog_tile_bounds.has_point(Vector2i(map_view.camera_center)))
	assert(map_view.fog_mask_checks > prior_checks)
	prior_bounds = map_view._fog_tile_bounds

	for index in range(2):
		var touch := InputEventScreenTouch.new()
		touch.index = index
		touch.position = Vector2(560.0 + index * 160.0, 400.0)
		touch.pressed = true
		map_view._gui_input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(640.0, 400.0)
	map_view._gui_input(drag)
	await process_frame
	await process_frame
	assert(is_equal_approx(map_view.tile_size, 42.5) and map_view._fog_tile_bounds.get_area() > prior_bounds.get_area())
	assert(map_view._fog_tile_bounds.has_point(map_view._world_position(Vector2.ZERO)))
	assert(map_view._fog_tile_bounds.has_point(map_view._world_position(map_view.size - Vector2.ONE)))

	var world_before := map_view.world_draws
	var overlay_before := map_view.overlay_draws
	map_view.show_gold_popup(10)
	map_view.show_misfire_question_popup()
	map_view.trigger_nonmodal_flash([player])
	map_view.set_ping(player, "check")
	for _frame in range(5):
		await process_frame
	assert(map_view.overlay_draws > overlay_before + 1)
	assert(map_view.world_draws == world_before, "Overlay animation must not redraw the map")
	map_view.set_ping(Vector2i(-1, -1), "")
	map_view._process(2.0)
	await process_frame
	await process_frame
	assert(map_view.gold_popup_remaining == 0.0 and map_view.misfire_popup_remaining == 0.0)
	assert(map_view.world_draws == world_before)

	prior_checks = map_view.fog_mask_checks
	var time_room := MapRules.create_time_room_map(717)
	var time_tile := MapRules.time_room_tile_at(0)
	map_view.configure(time_room, time_tile, [], Vector2(time_tile) + Vector2(0.5, 0.5), 85.0)
	await process_frame
	await process_frame
	assert(not map_view._fog_shroud_layer.visible and map_view.fog_mask_checks == prior_checks)
	map_view.configure(map_data, player, [], Vector2(player) + Vector2(0.5, 0.5), 85.0)
	await process_frame
	await process_frame
	assert(map_view._fog_shroud_layer.visible and map_view.tracked_mask == 0)
	print("PASS: fog reveal checked %d of %d seen cells; verified map switch, touch zoom, and overlay-only redraws."
		% [reveal_checks, seen.size()])
	quit()
