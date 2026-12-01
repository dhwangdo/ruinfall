extends SceneTree

const Rules = preload("res://scripts/map_rules.gd")
const Search = preload("res://scripts/map_search_rules.gd")
const SearchPanel = preload("res://scripts/map_search_panel.gd")
const Preview = preload("res://scripts/map_deck_preview_data.gd")
const Terrain = preload("res://scripts/special_terrain_controller.gd")

class Host extends Node:
	var run_state := {}


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var player := Vector2i(30, 10)
	var target := player + Vector2i(18, 0)
	var map := {"walkable": {}, "room_types": {player: "wayfinder"},
		"seen": {}, "visible_now": {}, "enemy_positions": [], "enemy_states": []}
	for x in range(player.x, target.x + 1):
		map.walkable[Vector2i(x, player.y)] = true
	var card := {"id": 1, "name": "sight test card", "rarity": "basic", "cost": 1}
	var deck := {"id": "sight-test", "name": "sight test deck", "cards": [card], "capacity": 20}
	var state := {"map": map, "map_seed": 123, "position": player, "next_card_id": 500,
		"floor_deck_drops": [{"x": target.x, "y": target.y, "deck": deck}]}
	Rules.reveal_visible(map, player)
	var host := Host.new()
	host.run_state = state
	Terrain.new().use_wayfinder(host, player)
	assert(map.seen.has(target) and not Rules.has_direct_sight_history(map, target))
	assert(Preview.resolve(state, target).is_empty() and Preview.resolve(state, target, true).is_empty())
	assert(Search.filter_entries(Search.build_entries(state), "deck", 1, "").is_empty())
	assert(Search.filter_entries(Search.build_entries(state), "item", 1, "sight test card").is_empty())
	Rules.reveal_visible(map, target - Vector2i(2, 0))
	assert(Preview.resolve(state, target).id == "sight-test")
	Rules.reveal_visible(map, player)
	assert(not map.visible_now.has(target) and Rules.has_direct_sight_history(map, target))
	var entries := Search.build_entries(state)
	var decks := Search.filter_entries(entries, "deck", Search.ALL_REGIONS, "")
	assert(decks.size() == 1 and not decks[0].in_vault)
	assert(Search.filter_entries(entries, "item", Search.ALL_REGIONS, "sight test card").size() == 1)
	var restored: Dictionary = bytes_to_var(var_to_bytes(state))
	assert(Preview.resolve(restored, target).id == "sight-test")
	assert(Search.filter_entries(Search.build_entries(restored), "deck", Search.ALL_REGIONS, "").size() == 1)
	# Old seen records may contain wayfinder reveals, so cannot imply direct sight.
	map.erase("directly_seen")
	assert(Preview.resolve(state, target).is_empty())
	host.free()
	var floors := []
	for i in range(500):
		var position := Vector2i(i % 50, i / 50)
		map.seen[position] = true
		floors.append({"x": position.x, "y": position.y, "card": {"id": i,
			"name": "성능%04d" % i, "rarity": "basic", "kind": "attack", "cost": 1,
			"effect": "strike", "value": 6, "description": "피해를 6 줍니다."}})
	map.room_types.clear()
	state.floor_cards = floors
	var panel := SearchPanel.new()
	panel.selected_kind = "item"
	var started := Time.get_ticks_usec()
	panel.configure(state, Search.ALL_REGIONS)
	root.add_child(panel)
	await process_frame
	await process_frame
	assert(panel.result_panel.size.x <= 372.0, "Search list children must not force the panel wider")
	assert(panel.filtered_results.size() == 500)
	assert(panel.result_list.get_child_count() == panel.RESULT_PAGE_SIZE)
	print("500-result search initial widgets: %d; setup %.2fms" % [panel.result_list.get_child_count(), (Time.get_ticks_usec() - started) / 1000.0])
	var visited := {}
	while true:
		for index in range(panel.result_page * panel.RESULT_PAGE_SIZE,
			mini((panel.result_page + 1) * panel.RESULT_PAGE_SIZE, 500)):
			visited[panel.filtered_results[index].search_entry_key] = true
		if panel.next_page_button.disabled:
			break
		panel._change_result_page(1)
		assert(panel.result_list.get_child_count() <= panel.RESULT_PAGE_SIZE)
		await process_frame
	assert(visited.size() == 500 and panel.result_list.get_child_count() == 20)
	panel.search_input.text = "성능0499"
	panel._refresh_results()
	assert(panel.filtered_results.size() == 1 and panel.result_page == 0)
	assert(panel.result_list.get_child_count() == 1)
	panel.search_input.text = "일치없음"
	panel._refresh_results()
	assert(panel.filtered_results.is_empty())
	assert(panel.previous_page_button.disabled and panel.next_page_button.disabled)
	panel.queue_free()
	await process_frame
	print("PASS: wayfinder locations hide deck/card contents until real FOV; sight memory survives leaving and save roundtrip; bounded search UI")
	quit()
