extends SceneTree

const MapRules = preload("res://scripts/map_rules.gd")


class AuditedView extends "res://scripts/map_view.gd":
	var world_draws := 0
	var overlay_draws := 0
	var terrain_sprite_draws := 0
	var fog_mask_checks := 0
	var tracked_cell := Vector2i(-999, -999)
	var tracked_mask := -1
	var drawn_terrain_prices: Dictionary = {}

	func _draw() -> void:
		world_draws += 1
		super._draw()

	func _draw_terrain_sprites() -> void:
		terrain_sprite_draws += 1
		super._draw_terrain_sprites()

	func _draw_overlay_markers() -> void:
		overlay_draws += 1
		drawn_terrain_prices.clear()
		super._draw_overlay_markers()

	func _draw_terrain_price_badge(canvas: CanvasItem, terrain_position: Vector2i, rect: Rect2, price: int) -> void:
		drawn_terrain_prices[terrain_position] = price
		super._draw_terrain_price_badge(canvas, terrain_position, rect, price)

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

	var world_draws := map_view.world_draws
	var overlay_draws := map_view.overlay_draws
	map_view.play_wayfinder_reveal(player, [player + Vector2i(4, 0), player + Vector2i(24, 0)])
	await process_frame
	await process_frame
	map_view._process(0.21)
	await process_frame
	await process_frame
	map_view._process(0.14)
	await process_frame
	await process_frame
	assert(map_view.overlay_draws > overlay_draws and map_view.world_draws == world_draws,
		"Wayfinder glyphs must fly and dissolve on the overlay without rebuilding terrain")
	assert(map_view._wayfinder_burst.shots.size() == 2)
	map_view._process(1.0)
	assert(map_view._wayfinder_burst.is_empty())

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

	var sprites_before := map_view.terrain_sprite_draws
	map_view.play_gate_opening(player)
	map_view.set_process(false)
	await process_frame
	await process_frame
	if DisplayServer.accessibility_should_reduce_animation() != 1:
		assert(map_view.terrain_sprite_draws > sprites_before)
	assert(map_view.world_draws == world_before)
	map_view._process(map_view.GATE_OPENING_DURATION)
	await process_frame
	assert(map_view._gate_openings.is_empty() and map_view.world_draws == world_before)

	var strike_tile := player + Vector2i.DOWN
	var transmuter_tile := player + Vector2i.RIGHT
	var card_tile := transmuter_tile + Vector2i.DOWN
	var resting_position := map_view.position
	overlay_before = map_view.overlay_draws
	map_view.start_destruction_strike({"position": strike_tile, "card": {"name": "제물", "rarity": "basic"}})
	map_view.start_destruction_strike({"position": card_tile, "terrain_pos": transmuter_tile, "terrain_kind": "cardTransmuter"})
	assert(map_view._destruction_strikes[card_tile].target_layer == map_view._terrain_sprite_layer)
	assert(not map_view._destruction_strikes.has(transmuter_tile))
	map_view.set_process(false)
	await process_frame
	await process_frame
	assert(map_view.overlay_draws > overlay_before and map_view.world_draws == world_before)
	map_view._process(map_view.DESTRUCTION_IMPACT_TIME * 0.5)
	assert(map_view.position == resting_position)
	map_view._process(0.5)
	assert(map_view._destruction_strikes.has(strike_tile))
	assert(map_view._destruction_strikes[strike_tile].elapsed == map_view.DESTRUCTION_IMPACT_TIME)
	assert(map_view._destruction_strikes[card_tile].elapsed == map_view.DESTRUCTION_IMPACT_TIME)
	var shake_distance := map_view.position.distance_to(resting_position)
	assert(shake_distance > 0.0 and shake_distance <= 3.0)
	map_view._process(map_view.DESTRUCTION_SHAKE_DURATION)
	assert(map_view.position == resting_position and map_view._destruction_strikes.has(strike_tile))
	map_view._process(map_view.DESTRUCTION_STRIKE_DURATION)
	await process_frame
	assert(map_view._destruction_strikes.is_empty() and map_view.world_draws == world_before)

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

	var altar := player + Vector2i(2, 0)
	var preview_slot := altar + Vector2i.DOWN
	var input_slot := preview_slot + Vector2i.LEFT
	# Use active one-slot facilities for the preview and the empty groove.
	map_data["room_types"] = {altar: "cardTransmuter", transmuter_tile: "cardTransmuter", player: "timeRoomGate"}
	map_data["service_slot_tiles"] = {
		input_slot: {"terrain_pos": transmuter_tile, "kind": "cardTransmuter"},
		preview_slot: {"terrain_pos": altar, "kind": "cardTransmuter"},
	}
	map_view.time_room_entry_price = 500
	map_view.set_nonmodal_evals({altar: {"slots_ok": true, "price": 150,
		"slot_preview_cards": {preview_slot: {"name": "테스트", "rarity": "rare"}},
	}})
	await process_frame
	await process_frame
	assert(map_view.drawn_terrain_prices == {altar: 150, player: 500})
	assert(map_view._preview_card_group.visible and map_view._preview_card_layer.get_parent() == map_view._preview_card_group)
	assert(map_view._preview_card_draws.size() == 1 and map_view._preview_card_draws[0].groove.pos == preview_slot)
	assert(map_view._service_groove_draws.size() == 1 and map_view._service_groove_draws[0].pos == input_slot)
	var previous_alpha: float = map_view._preview_card_group.self_modulate.a
	world_before = map_view.world_draws
	map_view.show_misfire_question_popup()
	map_view.show_terrain_price_failure(altar)
	assert(map_view.misfire_popup_remaining == 0.0 and map_view._terrain_price_failure_remaining > 0.0)
	map_view._process(0.2)
	assert(map_view._terrain_price_failure_remaining > 0.0 and map_view.world_draws == world_before)
	assert(not is_equal_approx(map_view._preview_card_group.self_modulate.a, previous_alpha))
	assert(is_equal_approx(map_view._preview_card_layer.modulate.a, 1.0), "Apply opacity after compositing the card and groove")
	map_view._process(0.4)
	assert(map_view._terrain_price_failure_remaining == 0.0)
	map_view.time_room_entry_price = 0
	map_view.set_nonmodal_evals({altar: {"slots_ok": false, "price": 150}})
	await process_frame
	await process_frame
	assert(not map_view._preview_card_group.visible and map_view.drawn_terrain_prices.is_empty())
	var tile_art = map_view.TileAppearance
	var face_region := Rect2i(0, 0, 32, 24)
	var pedestal: Rect2i = tile_art.LEAP_OF_FAITH_PEDESTAL
	var gray_base: PackedByteArray = tile_art.LEAP_OF_FAITH_FACES[0].get_image().get_region(pedestal).get_data()
	for index in range(tile_art.LEAP_OF_FAITH_FACES.size()):
		var original: Image = tile_art.LEAP_OF_FAITH_FACES[index].get_image()
		var displayed: Image = tile_art.room_art_texture("leapOfFaith", index).get_image()
		assert(displayed.get_region(face_region).get_data() == original.get_region(face_region).get_data())
		assert(displayed.get_region(pedestal).get_data() == gray_base)
	var left_altar := player + Vector2i(-4, 0)
	var right_altar := player + Vector2i(4, 0)
	map_data["room_types"] = {left_altar: "leapOfFaith", right_altar: "leapOfFaith"}
	var center := Vector2(player) + Vector2(0.5, 0.5)
	map_view.configure(map_data, player, [], center, 85.0)
	await process_frame
	await process_frame
	var first_left: int = map_view.leap_altar_appearances[left_altar].face
	var first_right: int = map_view.leap_altar_appearances[right_altar].face
	map_view.queue_redraw()
	await process_frame
	await process_frame
	assert(map_view.leap_altar_appearances[left_altar].face == first_left)
	assert(map_view.leap_altar_appearances[right_altar].face == first_right)
	map_view.camera_center.x += 5.0
	map_view.queue_redraw()
	await process_frame
	await process_frame
	assert(not map_view.leap_altar_appearances[left_altar].on_screen)
	assert(map_view.leap_altar_appearances[right_altar].on_screen)
	map_view.camera_center = center
	map_view.queue_redraw()
	await process_frame
	await process_frame
	assert(map_view.leap_altar_appearances[left_altar].on_screen and map_view.leap_altar_appearances[left_altar].face != first_left)
	assert(map_view.leap_altar_appearances[right_altar].face == first_right)
	var closed_gate := player + Vector2i.UP * 4
	var undiscovered_gate := player + Vector2i.DOWN * 4
	var opened_gate := player + Vector2i.RIGHT * 3
	map_data["gates"] = {closed_gate: {"opened": false}, undiscovered_gate: {"opened": false}, opened_gate: {"opened": true}}
	var remembered_enemy := player + Vector2i(3, 2)
	map_data["enemy_positions"] = [remembered_enemy]
	map_data["enemy_states"] = [{"encounter_index": 1}]
	map_data["enemy_memory"] = {0: remembered_enemy}
	seen.erase(undiscovered_gate)
	map_view.queue_redraw()
	await process_frame
	await process_frame
	assert(map_view._gate_icon_draws.size() == 1)
	assert(map_view._open_gate_draws.size() == 1 and map_view._open_gate_draws[0].cell == opened_gate)
	assert(map_view._open_gate_draws[0].rect == map_view._snapped_cell_rect(opened_gate))
	assert(map_view._gate_icon_draws[0].rect == map_view._snapped_cell_rect(closed_gate))
	assert(not map_view._gate_icon_draws[0].visible and not map_view._terrain_icon_draws[0].visible)
	var deck_tile := player + Vector2i(-2, 3)
	var decks := [{"x": deck_tile.x, "y": deck_tile.y}, {"x": undiscovered_gate.x, "y": undiscovered_gate.y}]
	map_view.configure(map_data, player, [], center, map_view.MAP_TILE_SIZE_MIN, [], decks)
	await process_frame
	await process_frame
	assert(map_view._gate_icon_draws.size() == 1 and map_view._gate_icon_draws[0].visible)
	assert(map_view._open_gate_draws[0].rect == map_view._snapped_cell_rect(opened_gate))
	var gate_rect: Rect2 = map_view._gate_icon_draws[0].rect
	assert(gate_rect.size == Vector2.ONE * 32.0 and gate_rect.get_center() == map_view._snapped_cell_rect(closed_gate).get_center())
	assert(map_view._terrain_icon_draws.size() == 2)
	for item in map_view._terrain_icon_draws:
		assert(item.visible, "An enlarged landmark uses its in-sight colors")
	assert(map_view._deck_icon_draws.size() == 1 and map_view._deck_icon_layer.get_index() > map_view._fog_shroud_layer.get_index())
	assert(map_view._enemy_sprite_layer.get_index() < map_view._fog_shroud_layer.get_index())
	assert(not map_view._enemy_sprite_draws.is_empty())
	for enemy in map_view._enemy_sprite_draws:
		assert(enemy.color != Color.WHITE, "Remembered enemies remain dimmed at minimum zoom")
	assert(map_view._enemy_floor_draws.any(func(item): return item.pos == remembered_enemy and item.kind == "enemy_tile"))
	map_data["room_types"][remembered_enemy] = "boss"
	map_data["enemy_states"][0] = {"encounter_index": 14, "is_boss": true}
	map_view.queue_redraw()
	await process_frame
	await process_frame
	assert(map_view._enemy_floor_draws.any(func(item): return item.pos == remembered_enemy and item.kind == "boss_tile"))
	var slab := Rect2i(map_view.VoidTileArt.get_special_atlas_rect(0, "boss_tile"))
	var slab_image: Image = map_view.VoidTileArt._get_or_create_atlas(0)["image"]
	var slab_color := slab_image.get_pixelv(slab.get_center())
	assert(slab_color.b > slab_color.r and slab_color.r > slab_color.g)
	map_view.debug_mode = true
	map_view.configure(map_data, player, [], center, map_view.MAP_TILE_SIZE_DEBUG_MIN)
	await process_frame
	await process_frame
	assert(map_view._debug_fast_draw_active and map_view._gate_icon_draws.size() == 2)
	for gate_icon in map_view._gate_icon_draws:
		assert(gate_icon.visible and gate_icon.rect.size == Vector2.ONE * 32.0)
	await _check_gateway_views(map_view)
	print("PASS: fog reveal checked %d of %d seen cells; verified map switch, touch zoom, overlays, altar faces, and gateway isolation."
		% [reveal_checks, seen.size()])
	quit()


func _check_gateway_views(map_view: AuditedView) -> void:
	var map := MapRules.create_empty_map(718)
	MapRules.generate_region(map, 1, 718)
	var center: Vector2i = map.gateway_centers[1]
	var entry: Vector2i = map.safe_area_entries[1]
	var heal := entry + Vector2i(2, -2)
	var outside: Vector2i = map.portal_positions[0]
	var near_chasm := entry + Vector2i.LEFT
	var far_chasm := entry + Vector2i.LEFT * (MapRules.PLAYER_VISION_RADIUS + 1)
	MapRules.reveal_visible(map, outside)
	assert(not map.seen.has(near_chasm) and not map.seen.has(entry))
	MapRules.reveal_visible(map, entry)
	assert(map.seen.has(near_chasm) and not map.seen.has(far_chasm))
	assert(MapRules.is_chasm(map, far_chasm))
	var seen_before: Dictionary = map.seen.duplicate()
	var camera := Vector2(center).lerp(Vector2(outside), 0.5) + Vector2(0.5, 0.5)
	for debug_mode in [false, true]:
		map_view.debug_mode = debug_mode
		var zoom := map_view.MAP_TILE_SIZE_DEBUG_MIN if debug_mode else map_view.MAP_TILE_SIZE_MIN
		map_view.configure(map, outside, [], camera, zoom)
		await process_frame
		await process_frame
		var dungeon_topology: Dictionary = map_view._ensure_region_topology(1)
		assert(dungeon_topology.chasms.all(func(cell): return cell[0] != near_chasm and cell[0] != far_chasm))
		assert(not map_view._tile_in_view_scope(near_chasm))
		assert(map_view._terrain_icon_draws.any(func(icon): return icon.position == outside))
		assert(map_view._terrain_icon_draws.all(func(icon): return icon.room_type != "safePortal"))

		map_view.configure(map, entry, [], camera, zoom)
		await process_frame
		await process_frame
		var gateway_topology: Dictionary = map_view._ensure_region_topology(1)
		assert(gateway_topology.walkable.size() == 29 and gateway_topology.chasms.size() > 32)
		for direction in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var neighbor: Vector2i = center + direction * 2
			assert(gateway_topology.walkable.any(func(cell): return cell[0] == neighbor and cell[2] == 0),
				"Unexpected shadow or threshold next to the edit area at %s" % neighbor)
		assert(gateway_topology.chasms.any(func(cell): return cell[0] == far_chasm))
		assert(map_view._tile_in_view_scope(far_chasm))
		assert(map_view._can_draw_tile(near_chasm, map.seen))
		assert(map_view._can_draw_tile(far_chasm, map.seen) == debug_mode)
		assert(map_view._terrain_icon_draws.any(func(icon): return icon.position == heal))
		assert(map_view._terrain_icon_draws.all(func(icon): return MapRules.is_gateway_tile(map, icon.position)))
		assert(map_view._gate_icon_draws.is_empty())
		assert(map_view._open_gate_draws.is_empty())
		assert(map_view._fog_shroud_layer.visible == (not debug_mode))

	map_view.debug_mode = false
	map_view.configure(map, outside, [], camera, map_view.MAP_TILE_SIZE_MIN)
	await process_frame
	await process_frame
	assert(map_view._terrain_icon_draws.any(func(icon): return icon.position == outside))
	assert(map.seen == seen_before)

	var boss_map := MapRules.create_empty_map(718)
	MapRules.generate_region(boss_map, 2, 718)
	var bridge: Vector2i = boss_map.safe_area_entries[2] + Vector2i(6, 0)
	var arrival: Vector2i = boss_map.safe_area_entries[2]
	var camera_at_bridge := Vector2(bridge) + Vector2(0.5, 0.5)
	MapRules.reveal_visible(boss_map, arrival, 4)
	map_view.configure(boss_map, arrival, [], camera_at_bridge, 32.0)
	await process_frame
	await process_frame
	assert(map_view._enemy_hover_targets.any(func(target): return target.position == bridge))
	var tiles := map_view._enemy_tiles(MapRules.gateway_boss_encounter(boss_map, bridge))
	assert(not tiles.is_empty() and tiles.size() == map_view._enemy_sprite_draws.size())
	for i in tiles.size():
		assert(map_view._enemy_sprite_draws[i].texture == tiles[i])
	MapRules.reveal_visible(boss_map, bridge + Vector2i.LEFT)
	map_view.configure(boss_map, bridge + Vector2i.LEFT, [], camera_at_bridge, 32.0)
	await process_frame
	await process_frame
	assert(map_view._terrain_icon_draws.any(func(icon): return icon.room_type == "bossWell"))
	assert(map_view._terrain_icon_draws.all(func(icon): return MapRules.is_gateway_tile(boss_map, icon.position)))
	map_view.configure(boss_map, boss_map.portal_positions[0], [], camera_at_bridge, 32.0)
	await process_frame
	await process_frame
	assert(map_view._enemy_hover_targets.all(func(target): return target.position != bridge))
