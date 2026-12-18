class_name PortDeckStorageService
extends RefCounted

const DeckEditions = preload("res://scripts/deck_editions.gd")
const DeckEditorRules = preload("res://scripts/deck_editor_rules.gd")
const DeckCardView = preload("res://scripts/deck_card_view.gd")
const MapRules = preload("res://scripts/map_rules.gd")


static func _floor_drop_count_at(drops: Array, position: Vector2i) -> int:
	var count := 0
	for drop in drops:
		if int(drop.get("x", -1)) == position.x and int(drop.get("y", -1)) == position.y:
			count += 1
	return count


static func floor_card_count_at(run_state: Dictionary, position: Vector2i) -> int:
	return _floor_drop_count_at(run_state.get("floor_cards", []), position)


static func drop_extracted_cards(run_state: Dictionary, card_ids: Dictionary, position: Vector2i) -> void:
	if card_ids.is_empty():
		return
	# Only move deck originals. Battle tokens and temporary upgrades stay in battle.
	var deck: Array = run_state["deck"]
	for index in range(deck.size() - 1, -1, -1):
		var card: Dictionary = deck[index]
		if card_ids.has(card.id) and not DeckEditorRules.is_bound(card):
			run_state.floor_cards.append({"x": position.x, "y": position.y, "card": deck.pop_at(index)})


static func floor_deck_drop_count_at(run_state: Dictionary, position: Vector2i) -> int:
	return _floor_drop_count_at(run_state.get("floor_deck_drops", []), position)


static func floor_consumable_drop_count_at(run_state: Dictionary, position: Vector2i) -> int:
	return _floor_drop_count_at(run_state.get("floor_consumable_drops", []), position)


static func inventory_item_count(run_state: Dictionary) -> int:
	return run_state.get("inventory_cards", []).size() + run_state.get("inventory_consumables", []).size()


static func inventory_limit(host: Node) -> int:
	return int(host.INVENTORY_CAPACITY) - (6 if host.run_state.get("blessings", []).has("compact") else 0)


static func inventory_space_available(host: Node) -> int:
	return maxi(0, inventory_limit(host) - inventory_item_count(host.run_state))


static func owned_deck_limit(host: Node) -> int:
	if host.map_debug_controller.session.active:
		return int(host.DEBUG_MAX_OWNED_DECKS)
	var ids: Array = host.run_state.get("blessings", [])
	return int(host.MAX_OWNED_DECKS) + int(ids.has("bag")) - int(ids.has("crown"))


static func is_rare_slot_card(card: Dictionary) -> bool:
	return DeckEditorRules.is_high_rarity(card)


static func _find_owned_deck(run_state: Dictionary, deck_id: String) -> Dictionary:
	for deck in run_state.get("owned_decks", []):
		if str(deck.get("id", "")) == deck_id:
			return deck
	return {}


static func _deck_cards(run_state: Dictionary, deck: Dictionary, deck_id: String) -> Array:
	if deck_id == str(run_state.get("active_deck_id", "starter")):
		return run_state.get("deck", [])
	return deck.get("cards", [])


static func _is_safe_area_for_deck(run_state: Dictionary, deck_id: String) -> bool:
	return MapRules.is_safe_area_tile(run_state["map"], run_state["position"]) \
		or run_state.get("blessings", []).has("forbiddenKnowledge") \
		or run_state.get("blessings", []).has("freedom") \
		or deck_allows_free_edit(run_state, deck_id)


static func quick_pick_up_floor_items(host: Node) -> void:
	var run_state: Dictionary = host.run_state
	var position: Vector2i = run_state["position"]
	var free_item_slots := inventory_space_available(host)
	var inventory_cards: Array = run_state.get("inventory_cards", []).duplicate(true)
	var inventory_consumables: Array = run_state.get("inventory_consumables", []).duplicate(true)
	var remaining_cards: Array = []
	var remaining_consumables: Array = []
	var remaining_deck_drops: Array = []
	var picked_card_count := 0
	var picked_consumable_count := 0
	var picked_deck_count := 0
	var consumed_choice_groups: Dictionary = {}
	for drop in run_state.get("floor_cards", []):
		if int(drop.get("x", -1)) == position.x and int(drop.get("y", -1)) == position.y and free_item_slots > 0:
			var group_id := str(drop.get("choice_group", ""))
			if not group_id.is_empty():
				if consumed_choice_groups.has(group_id):
					continue
				consumed_choice_groups[group_id] = true
			inventory_cards.append(drop.get("card", {}).duplicate(true))
			picked_card_count += 1
			free_item_slots -= 1
		else:
			remaining_cards.append(drop)
	if not consumed_choice_groups.is_empty():
		var filtered_cards: Array = []
		for drop in remaining_cards:
			var group_id := str(drop.get("choice_group", ""))
			if not group_id.is_empty() and consumed_choice_groups.has(group_id):
				continue
			filtered_cards.append(drop)
		remaining_cards = filtered_cards
		_mark_choice_altars_consumed(host, consumed_choice_groups)
	for drop in run_state.get("floor_consumable_drops", []):
		if int(drop.get("x", -1)) == position.x and int(drop.get("y", -1)) == position.y and free_item_slots > 0:
			var consumable: Dictionary = drop.get("consumable", {})
			if not consumable.is_empty():
				inventory_consumables.append(consumable.duplicate(true))
				picked_consumable_count += 1
				free_item_slots -= 1
			else:
				remaining_consumables.append(drop)
		else:
			remaining_consumables.append(drop)
	var owned_decks: Array = run_state.get("owned_decks", []).duplicate(true)
	var free_deck_slots := maxi(0, owned_deck_limit(host) - owned_decks.size())
	for drop in run_state.get("floor_deck_drops", []):
		if int(drop.get("x", -1)) == position.x and int(drop.get("y", -1)) == position.y and free_deck_slots > 0:
			var deck: Dictionary = drop.get("deck", {})
			if not deck.is_empty():
				owned_decks.append(deck.duplicate(true))
				register_acquired_deck_origins(host, deck)
				picked_deck_count += 1
				free_deck_slots -= 1
			else:
				remaining_deck_drops.append(drop)
		else:
			remaining_deck_drops.append(drop)
	var total_picked := picked_card_count + picked_consumable_count + picked_deck_count
	if picked_card_count > 0:
		run_state["inventory_cards"] = inventory_cards
	if picked_consumable_count > 0:
		run_state["inventory_consumables"] = inventory_consumables
	if picked_deck_count > 0:
		run_state["owned_decks"] = owned_decks
	run_state["floor_cards"] = remaining_cards
	run_state["floor_consumable_drops"] = remaining_consumables
	run_state["floor_deck_drops"] = remaining_deck_drops
	if total_picked > 0:
		host.game_audio.effect("pickup")
		host._save_run()
		host._show_map()
	elif floor_card_count_at(run_state, position) + floor_consumable_drop_count_at(run_state, position) \
			+ floor_deck_drop_count_at(run_state, position) > 0:
		host.game_audio.effect("denied")


static func collect_floor_cards(host: Node) -> void:
	var run_state: Dictionary = host.run_state
	var position: Vector2i = run_state["position"]
	var inventory: Array = run_state.get("inventory_cards", [])
	var remaining: Array = []
	var collected := 0
	var space := inventory_space_available(host)
	var consumed_choice_groups: Dictionary = {}
	for drop in run_state.get("floor_cards", []):
		if int(drop.get("x", -1)) == position.x and int(drop.get("y", -1)) == position.y:
			var group_id := str(drop.get("choice_group", ""))
			if not group_id.is_empty() and consumed_choice_groups.has(group_id):
				continue
			if space > 0:
				if not group_id.is_empty():
					consumed_choice_groups[group_id] = true
				inventory.append(drop.get("card", {}).duplicate(true))
				collected += 1
				space -= 1
			else:
				remaining.append(drop)
		else:
			remaining.append(drop)
	if not consumed_choice_groups.is_empty():
		var filtered: Array = []
		for drop in remaining:
			var group_id := str(drop.get("choice_group", ""))
			if not group_id.is_empty() and consumed_choice_groups.has(group_id):
				continue
			filtered.append(drop)
		remaining = filtered
		_mark_choice_altars_consumed(host, consumed_choice_groups)
	if collected == 0:
		if space == 0 and floor_card_count_at(run_state, position) > 0:
			host.game_audio.effect("denied")
		return
	run_state["inventory_cards"] = inventory
	run_state["floor_cards"] = remaining
	host.game_audio.effect("pickup")
	host._save_run()
	host._show_map()


static func collect_floor_deck_drops(host: Node) -> void:
	var run_state: Dictionary = host.run_state
	var position: Vector2i = run_state["position"]
	var remaining: Array = []
	var decks: Array = run_state.get("owned_decks", [])
	var collected := 0
	var deck_limit := owned_deck_limit(host)
	for drop in run_state.get("floor_deck_drops", []):
		if int(drop.get("x", -1)) == position.x and int(drop.get("y", -1)) == position.y and decks.size() < deck_limit:
			var deck: Dictionary = drop.get("deck", {})
			if not deck.is_empty():
				decks.append(deck.duplicate(true))
				register_acquired_deck_origins(host, deck)
				collected += 1
		else:
			remaining.append(drop)
	if collected == 0:
		if decks.size() >= deck_limit and floor_deck_drop_count_at(run_state, position) > 0:
			host.game_audio.effect("denied")
		return
	run_state["owned_decks"] = decks
	run_state["floor_deck_drops"] = remaining
	host.game_audio.effect("pickup")
	host._save_run()
	host._show_map()


static func collect_floor_consumable_drops(host: Node) -> void:
	var run_state: Dictionary = host.run_state
	var position: Vector2i = run_state["position"]
	var remaining: Array = []
	var inventory: Array = run_state.get("inventory_consumables", [])
	var collected := 0
	var space := inventory_space_available(host)
	for drop in run_state.get("floor_consumable_drops", []):
		if int(drop.get("x", -1)) == position.x and int(drop.get("y", -1)) == position.y:
			var consumable: Dictionary = drop.get("consumable", {})
			if not consumable.is_empty() and space > 0:
				inventory.append(consumable.duplicate(true))
				collected += 1
				space -= 1
			else:
				remaining.append(drop)
		else:
			remaining.append(drop)
	if collected == 0:
		if space == 0 and floor_consumable_drop_count_at(run_state, position) > 0:
			host.game_audio.effect("denied")
		return
	run_state["inventory_consumables"] = inventory
	run_state["floor_consumable_drops"] = remaining
	host.game_audio.effect("pickup")
	host._save_run()
	host._show_map()


static func register_acquired_deck_origins(host: Node, deck: Dictionary) -> void:
	preload("res://scripts/blessing_run.gd").apply_slots(host.run_state, deck)
	if not host.deck_editor_session_active:
		return
	var deck_id := str(deck.get("id", ""))
	for card in deck.get("cards", []):
		var card_id := int(card.get("id", -1))
		# Preserve recorded temporary additions when dropping and picking up a deck.
		if card_id >= 0 and not host.deck_editor_origins_by_card_id.has(card_id):
			host.deck_editor_origins_by_card_id[card_id] = deck_id


static func begin_session(host: Node) -> void:
	if host.deck_editor_session_active or host.run_state.is_empty():
		return
	host.deck_editor_session_active = true
	host.deck_editor_selected_deck_id = str(host.run_state.get("active_deck_id", "starter"))
	host.deck_editor_origins_by_card_id.clear()
	host.deck_editor_pending_removals.clear()
	for deck in host.run_state.get("owned_decks", []):
		var deck_id := str(deck.get("id", ""))
		for card in deck.get("cards", []):
			host.deck_editor_origins_by_card_id[int(card.get("id", -1))] = deck_id
	for card in host.run_state.get("inventory_cards", []):
		host.deck_editor_origins_by_card_id[int(card.get("id", -1))] = null
	for drop in host.run_state.get("floor_cards", []):
		var card: Dictionary = drop.get("card", {})
		host.deck_editor_origins_by_card_id[int(card.get("id", -1))] = null


static func finish_session(host: Node) -> void:
	if not host.deck_editor_session_active:
		return
	if not host.deck_editor_pending_removals.is_empty():
		for pending in host.deck_editor_pending_removals:
			var card: Dictionary = pending.get("card", {})
			host.deck_editor_high_rarity_return_area_by_card_id.erase(int(card.get("id", -1)))
	host.deck_editor_pending_removals.clear()
	host.deck_editor_high_rarity_return_area_by_card_id.clear()
	host.deck_editor_session_active = false
	host.deck_editor_selected_deck_id = ""
	host.deck_editor_origins_by_card_id.clear()
	host._sync_active_deck()
	host._save_run()


static func origin_deck_id_for_card(host: Node, card_id: int) -> String:
	var original = host.deck_editor_origins_by_card_id.get(card_id, null)
	return "" if original == null else str(original)


static func deck_add_error(run_state: Dictionary, card: Dictionary, deck_id: String) -> String:
	var deck := _find_owned_deck(run_state, deck_id)
	if deck.is_empty():
		return "deck-full"
	var cards := _deck_cards(run_state, deck, deck_id)
	return DeckEditorRules.add_card_error(cards, card,
		int(deck.get("capacity", 25)), DeckEditions.rare_slot_capacity(deck))


static func deck_allows_free_edit(run_state: Dictionary, deck_id: String) -> bool:
	var deck := _find_owned_deck(run_state, deck_id)
	return not deck.is_empty() and deck.get("editions", []).has("freeEdit")


static func can_remove_deck_card(host: Node, card: Dictionary, safe_area: bool, deck_id: String = "") -> bool:
	if DeckEditorRules.is_bound(card):
		return false
	var card_id := int(card.get("id", -1))
	var source_deck_id := deck_id if deck_id != "" else str(host.run_state.get("active_deck_id", "starter"))
	if host.extraction_ticket_mode:
		return host.deck_editor_origins_by_card_id.has(card_id) and origin_deck_id_for_card(host, card_id) == source_deck_id
	if safe_area or card.get("free_edit", false) or deck_allows_free_edit(host.run_state, source_deck_id):
		return true
	if str(host.deck_editor_high_rarity_return_area_by_card_id.get(card_id, "")) != "":
		return true
	var original_deck_id := origin_deck_id_for_card(host, card_id)
	return original_deck_id == "" or original_deck_id == source_deck_id


static func can_transfer_deck_card(host: Node, card: Dictionary, safe_area: bool, deck_id: String = "") -> bool:
	if DeckEditorRules.is_bound(card):
		return false
	if safe_area or card.get("free_edit", false) or deck_allows_free_edit(host.run_state, deck_id):
		return true
	return not is_rare_slot_card(card) and origin_deck_id_for_card(host, int(card.get("id", -1))) == ""


# Dragging to inventory explicitly requests recovery. Ordinary deletion never charges HP.
static func _can_excerpt(run: Dictionary, deck: Dictionary) -> bool:
	return run.get("blessings", []).has("excerpt") and not deck.get("excerpt_used", false) \
		and deck.get("id", "") != "starter"


static func _can_recover(run: Dictionary, deck: Dictionary) -> bool:
	return _can_excerpt(run, deck) or (run.get("blessings", []).has("ink") and run.player_hp > 3)


static func can_card_move_to_target_by_safe_rules(target: Dictionary, data: Dictionary, host: Node) -> bool:
	if typeof(data) != TYPE_DICTIONARY or str(data.get("kind", "")) != "run-card":
		return true
	var source_area := str(data.get("source_area", ""))
	var source_deck_id := str(data.get("source_deck_id", ""))
	var target_area := str(target.get("area", ""))
	var target_deck_id := str(target.get("deck_id", ""))
	# 1. Keep the source row itself unfiltered.
	if source_area == "inventory" and target_area == "inventory":
		return true
	if source_area in ["floor", "pendingRemoval"] and target_area == "floor":
		return true
	if source_area == "deck" and target_area == "deck" and source_deck_id == target_deck_id:
		return true
	# 2. Pending removal cards on the floor can only return to their original deck.
	if source_area == "pendingRemoval":
		return target_area == "deck" and target_deck_id == source_deck_id
	# 3. Cards from inventory or floor are not restricted by safe-area rules.
	if source_area in ["inventory", "floor"]:
		return true
	# 4. Cards dragged from an owned deck: evaluate safe-area / free-edit rules only.
	if source_area == "deck":
		var run_state: Dictionary = host.run_state
		var card_id := int(data.get("card_id", -1))
		var source_deck := _find_owned_deck(run_state, source_deck_id)
		var source_cards := _deck_cards(run_state, source_deck, source_deck_id) if not source_deck.is_empty() else []
		var card: Dictionary = {}
		for c in source_cards:
			if int(c.get("id", -1)) == card_id:
				card = c
				break
		if card.is_empty() or DeckEditorRules.is_bound(card):
			return false
		var safe_area := _is_safe_area_for_deck(run_state, source_deck_id)
		if safe_area or card.get("free_edit", false):
			return true
		var original_deck_id := origin_deck_id_for_card(host, card_id)
		var rare_card := is_rare_slot_card(card)
		var return_area := str(host.deck_editor_high_rarity_return_area_by_card_id.get(card_id, ""))
		if target_area == "deck":
			return can_transfer_deck_card(host, card, false, source_deck_id)
		if target_area == "inventory":
			if not can_remove_deck_card(host, card, false, source_deck_id):
				return false
			if original_deck_id == source_deck_id and _can_recover(run_state, source_deck):
				return true
			if rare_card:
				return return_area == "inventory"
			return original_deck_id == ""
		if target_area == "floor":
			if rare_card:
				if return_area == "inventory":
					return false
				return return_area == "floor" or original_deck_id == source_deck_id
			return original_deck_id == "" or original_deck_id == source_deck_id
	return true


static func will_schedule_removal_on_floor_drop(target: Dictionary, data: Dictionary, host: Node) -> bool:
	if typeof(data) != TYPE_DICTIONARY or str(data.get("kind", "")) != "run-card":
		return false
	if str(target.get("area", "")) != "floor" or str(data.get("source_area", "")) != "deck":
		return false
	var source_deck_id := str(data.get("source_deck_id", ""))
	var run_state: Dictionary = host.run_state
	if _is_safe_area_for_deck(run_state, source_deck_id):
		return false
	var card_id := int(data.get("card_id", -1))
	var source_deck := _find_owned_deck(run_state, source_deck_id)
	var source_cards := _deck_cards(run_state, source_deck, source_deck_id) if not source_deck.is_empty() else []
	var card: Dictionary = {}
	for c in source_cards:
		if int(c.get("id", -1)) == card_id:
			card = c
			break
	if card.is_empty() or DeckEditorRules.is_bound(card) or card.get("free_edit", false):
		return false
	var return_area := str(host.deck_editor_high_rarity_return_area_by_card_id.get(card_id, ""))
	if is_rare_slot_card(card) and return_area != "":
		return false
	return origin_deck_id_for_card(host, card_id) == source_deck_id


static func deck_card_remove_label(host: Node, card: Dictionary, safe_area: bool, deck_id: String = "") -> String:
	var source_deck_id := deck_id if deck_id != "" else str(host.run_state.get("active_deck_id", "starter"))
	safe_area = safe_area or card.get("free_edit", false) or deck_allows_free_edit(host.run_state, source_deck_id)
	if host.extraction_ticket_mode:
		return "추출 티켓 사용"
	if not safe_area and host.deck_editor_high_rarity_return_area_by_card_id.has(int(card.get("id", -1))):
		return "원래 위치로"
	if not safe_area and origin_deck_id_for_card(host, int(card.get("id", -1))) == source_deck_id:
		return "제거 예약"
	return "인벤토리로" if inventory_space_available(host) > 0 else "바닥으로"


static func set_owned_deck_cards(host: Node, deck_id: String, cards: Array) -> void:
	var run_state: Dictionary = host.run_state
	var decks: Array = run_state.get("owned_decks", []).duplicate(true)
	for index in range(decks.size()):
		if str(decks[index].get("id", "")) != deck_id:
			continue
		var updated: Dictionary = decks[index].duplicate(true)
		updated["cards"] = cards.duplicate(true)
		decks[index] = updated
		run_state["owned_decks"] = decks
		if deck_id == str(run_state.get("active_deck_id", "starter")):
			run_state["deck"] = cards.duplicate(true)
		host._sync_active_deck()
		return


static func put_card_on_current_tile(run_state: Dictionary, card: Dictionary) -> void:
	var floor_cards: Array = run_state.get("floor_cards", [])
	var position: Vector2i = run_state["position"]
	floor_cards.append({"x": position.x, "y": position.y, "card": card.duplicate(true)})
	run_state["floor_cards"] = floor_cards


static func move_external_card_to_deck(host: Node, card_id: int, source_area: String, requested_deck_id: String) -> void:
	begin_session(host)
	var run_state: Dictionary = host.run_state
	var target_deck_id := requested_deck_id if requested_deck_id != "" else str(run_state.get("active_deck_id", "starter"))
	var target_deck := _find_owned_deck(run_state, target_deck_id)
	if target_deck.is_empty():
		return
	var deck_cards := _deck_cards(run_state, target_deck, target_deck_id)
	var card: Dictionary = {}
	var source_index := -1
	var inventory: Array = run_state.get("inventory_cards", [])
	var floor_cards: Array = run_state.get("floor_cards", [])
	if source_area == "inventory":
		for index in range(inventory.size()):
			if int(inventory[index].get("id", -1)) == card_id:
				card = inventory[index]
				source_index = index
				break
	else:
		var position: Vector2i = run_state["position"]
		for index in range(floor_cards.size()):
			var drop: Dictionary = floor_cards[index]
			if int(drop.get("x", -1)) != position.x or int(drop.get("y", -1)) != position.y:
				continue
			var dropped_card: Dictionary = drop.get("card", {})
			if int(dropped_card.get("id", -1)) == card_id:
				card = dropped_card
				source_index = index
				break
	if source_index < 0 or card.is_empty():
		return
	var error := deck_add_error(run_state, card, target_deck_id)
	if error != "":
		return
	deck_cards = deck_cards.duplicate(true)
	deck_cards.append(card.duplicate(true))
	if source_area == "inventory":
		inventory.remove_at(source_index)
		run_state["inventory_cards"] = inventory
	else:
		var removed_drop: Dictionary = floor_cards[source_index]
		floor_cards.remove_at(source_index)
		run_state["floor_cards"] = floor_cards
		_consume_choice_group(host, str(removed_drop.get("choice_group", "")))
	host.game_audio.effect("insert")
	set_owned_deck_cards(host, target_deck_id, deck_cards)
	host.deck_editor_selected_deck_id = target_deck_id
	if is_rare_slot_card(card):
		host.deck_editor_high_rarity_return_area_by_card_id[card_id] = source_area
	host._show_deck()


static func move_inventory_card_to_floor(host: Node, card_id: int) -> void:
	begin_session(host)
	var run_state: Dictionary = host.run_state
	var inventory: Array = run_state.get("inventory_cards", [])
	for index in range(inventory.size()):
		var card: Dictionary = inventory[index]
		if int(card.get("id", -1)) != card_id:
			continue
		inventory.remove_at(index)
		run_state["inventory_cards"] = inventory
		put_card_on_current_tile(run_state, card)
		host.game_audio.effect("drop")
		host.deck_editor_high_rarity_return_area_by_card_id.erase(card_id)
		host._sync_active_deck()
		host._show_deck()
		return


static func move_floor_card_to_inventory(host: Node, card_id: int) -> void:
	begin_session(host)
	if inventory_space_available(host) <= 0:
		host.game_audio.effect("denied")
		return
	var run_state: Dictionary = host.run_state
	var position: Vector2i = run_state["position"]
	var floor_cards: Array = run_state.get("floor_cards", [])
	for index in range(floor_cards.size()):
		var drop: Dictionary = floor_cards[index]
		if int(drop.get("x", -1)) != position.x or int(drop.get("y", -1)) != position.y:
			continue
		var card: Dictionary = drop.get("card", {})
		if int(card.get("id", -1)) != card_id:
			continue
		var removed_drop: Dictionary = floor_cards[index]
		floor_cards.remove_at(index)
		var inventory: Array = run_state.get("inventory_cards", [])
		inventory.append(card.duplicate(true))
		run_state["floor_cards"] = floor_cards
		run_state["inventory_cards"] = inventory
		_consume_choice_group(host, str(removed_drop.get("choice_group", "")))
		host.game_audio.effect("pickup")
		if is_rare_slot_card(card):
			host.deck_editor_high_rarity_return_area_by_card_id[card_id] = "inventory"
		host._sync_active_deck()
		host._show_deck()
		return


static func _mark_choice_altars_consumed(host: Node, groups: Dictionary) -> void:
	var map_data: Dictionary = host.run_state.get("map", {})
	if map_data.is_empty():
		return
	var consumed: Dictionary = map_data.get("consumed_choice_altars", {})
	for group_id in groups.keys():
		if not str(group_id).is_empty():
			consumed[str(group_id)] = true
	for pos in map_data.get("choice_altar_tiles", {}):
		if groups.has(map_data.choice_altar_tiles[pos].group_id) and map_data.room_types.get(pos) == "heal":
			map_data.room_types[pos] = "empty"
	map_data["consumed_choice_altars"] = consumed


static func _consume_choice_group(host: Node, group_id: String) -> int:
	if group_id.is_empty():
		return 0
	var run_state: Dictionary = host.run_state
	var remaining: Array = []
	var vanished := 0
	for drop in run_state.get("floor_cards", []):
		if str(drop.get("choice_group", "")) == group_id:
			vanished += 1
		else:
			remaining.append(drop)
	run_state["floor_cards"] = remaining
	_mark_choice_altars_consumed(host, {group_id: true})
	return vanished


static func move_deck_card_to_floor(host: Node, card_id: int, source_deck_id: String) -> void:
	begin_session(host)
	var run_state: Dictionary = host.run_state
	var source_deck := _find_owned_deck(run_state, source_deck_id)
	if source_deck.is_empty():
		return
	var cards := _deck_cards(run_state, source_deck, source_deck_id)
	for index in range(cards.size()):
		var card: Dictionary = cards[index]
		if int(card.get("id", -1)) != card_id:
			continue
		if DeckEditorRules.is_bound(card):
			return
		var safe_area: bool = _is_safe_area_for_deck(run_state, source_deck_id) or card.get("free_edit", false)
		var original_deck_id := origin_deck_id_for_card(host, card_id)
		var rare_card := is_rare_slot_card(card)
		var return_area := str(host.deck_editor_high_rarity_return_area_by_card_id.get(card_id, "")) if rare_card else ""
		var schedule_removal := false
		if not safe_area and return_area == "":
			if rare_card:
				if original_deck_id != source_deck_id:
					return
			else:
				if original_deck_id != "" and original_deck_id != source_deck_id:
					return
			schedule_removal = original_deck_id == source_deck_id
		cards.remove_at(index)
		set_owned_deck_cards(host, source_deck_id, cards)
		if schedule_removal:
			host.deck_editor_pending_removals.append({"deck_id": source_deck_id, "card": card.duplicate(true)})
		elif return_area == "inventory" and inventory_space_available(host) > 0 and not safe_area:
			var inventory: Array = run_state.get("inventory_cards", [])
			inventory.append(card.duplicate(true))
			run_state["inventory_cards"] = inventory
		else:
			put_card_on_current_tile(run_state, card)
		host.game_audio.effect("remove")
		host.deck_editor_high_rarity_return_area_by_card_id.erase(card_id)
		host._show_deck()
		return


static func move_inventory_consumable_to_floor(host: Node, consumable_id: String) -> void:
	var run_state: Dictionary = host.run_state
	var inventory: Array = run_state.get("inventory_consumables", [])
	for index in range(inventory.size()):
		var consumable: Dictionary = inventory[index]
		if str(consumable.get("id", "")) != consumable_id:
			continue
		inventory.remove_at(index)
		var position: Vector2i = run_state["position"]
		var drops: Array = run_state.get("floor_consumable_drops", [])
		drops.append({"x": position.x, "y": position.y, "consumable": consumable.duplicate(true)})
		run_state["inventory_consumables"] = inventory
		run_state["floor_consumable_drops"] = drops
		host.game_audio.effect("drop")
		if host.extraction_ticket_mode and host.extraction_ticket_source == "inventory" and host.extraction_ticket_id == consumable_id:
			host.extraction_ticket_mode = false
			host.extraction_ticket_id = ""
		host._show_deck()
		return


static func move_floor_consumable_to_inventory(host: Node, consumable_id: String) -> void:
	if inventory_space_available(host) <= 0:
		host.game_audio.effect("denied")
		return
	var run_state: Dictionary = host.run_state
	var position: Vector2i = run_state["position"]
	var drops: Array = run_state.get("floor_consumable_drops", [])
	for index in range(drops.size()):
		var drop: Dictionary = drops[index]
		if int(drop.get("x", -1)) != position.x or int(drop.get("y", -1)) != position.y:
			continue
		var consumable: Dictionary = drop.get("consumable", {})
		if str(consumable.get("id", "")) != consumable_id:
			continue
		drops.remove_at(index)
		var inventory: Array = run_state.get("inventory_consumables", [])
		inventory.append(consumable.duplicate(true))
		run_state["floor_consumable_drops"] = drops
		run_state["inventory_consumables"] = inventory
		host.game_audio.effect("pickup")
		if host.extraction_ticket_mode and host.extraction_ticket_source == "floor" and host.extraction_ticket_id == consumable_id:
			host.extraction_ticket_mode = false
			host.extraction_ticket_id = ""
		host._show_deck()
		return


static func restore_pending_deck_card(host: Node, card_id: int) -> void:
	var run_state: Dictionary = host.run_state
	for index in range(host.deck_editor_pending_removals.size()):
		var pending: Dictionary = host.deck_editor_pending_removals[index]
		var card: Dictionary = pending.get("card", {})
		if int(card.get("id", -1)) != card_id:
			continue
		var deck_id := str(pending.get("deck_id", ""))
		var target_deck := _find_owned_deck(run_state, deck_id)
		var deck_cards: Array = target_deck.get("cards", [])
		var capacity := int(target_deck.get("capacity", 0))
		var rare_capacity := DeckEditions.rare_slot_capacity(target_deck)
		if not DeckEditorRules.add_card_error(deck_cards, card, capacity, rare_capacity).is_empty():
			return
		host.deck_editor_pending_removals.remove_at(index)
		host.game_audio.effect("insert")
		if deck_id == str(run_state.get("active_deck_id", "starter")):
			run_state["deck"].append(card.duplicate(true))
			host._sync_active_deck()
		else:
			var decks: Array = run_state.get("owned_decks", [])
			for deck_index in range(decks.size()):
				if str(decks[deck_index].get("id", "")) != deck_id:
					continue
				var updated: Dictionary = decks[deck_index].duplicate(true)
				var cards: Array = updated.get("cards", [])
				cards.append(card.duplicate(true))
				updated["cards"] = cards
				decks[deck_index] = updated
				run_state["owned_decks"] = decks
				break
		host._show_deck()
		return


static func move_deck_card_to_inventory(host: Node, card_id: int, requested_deck_id: String = "") -> void:
	begin_session(host)
	var run_state: Dictionary = host.run_state
	var source_deck_id := requested_deck_id if requested_deck_id != "" else str(run_state.get("active_deck_id", "starter"))
	var safe_area := _is_safe_area_for_deck(run_state, source_deck_id)
	var source_deck := _find_owned_deck(run_state, source_deck_id)
	if source_deck.is_empty():
		return
	var cards := _deck_cards(run_state, source_deck, source_deck_id)
	for index in range(cards.size()):
		var card: Dictionary = cards[index]
		if int(card.get("id", -1)) != card_id:
			continue
		if not can_remove_deck_card(host, card, safe_area, source_deck_id):
			return
		var return_area := str(host.deck_editor_high_rarity_return_area_by_card_id.get(card_id, ""))
		var original_deck_id := origin_deck_id_for_card(host, card_id)
		var recover: bool = not safe_area and not card.get("free_edit", false) and ((is_rare_slot_card(card) and return_area != "inventory") \
				or (not is_rare_slot_card(card) and original_deck_id != ""))
		if recover and (original_deck_id != source_deck_id or not _can_recover(run_state, source_deck)):
			return
		if inventory_space_available(host) <= 0:
			host.game_audio.effect("denied")
			return
		if recover:
			if _can_excerpt(run_state, source_deck):
				source_deck.excerpt_used = true
			else:
				run_state.player_hp -= 3
		cards.remove_at(index)
		set_owned_deck_cards(host, source_deck_id, cards)
		var inventory: Array = run_state.get("inventory_cards", [])
		inventory.append(card.duplicate(true))
		run_state["inventory_cards"] = inventory
		host.game_audio.effect("remove")
		host.deck_editor_high_rarity_return_area_by_card_id.erase(card_id)
		host._show_deck()
		return


static func move_card_between_decks(host: Node, card_id: int, source_deck_id: String, target_selector: OptionButton) -> void:
	var target_index := target_selector.selected
	if target_index < 0:
		return
	move_card_between_decks_by_id(host, card_id, source_deck_id, str(target_selector.get_item_metadata(target_index)))


static func move_card_between_decks_by_id(host: Node, card_id: int, source_deck_id: String, target_deck_id: String) -> void:
	_transfer_cards(host, source_deck_id, target_deck_id, card_id)


static func _transfer_cards(host: Node, source_id: String, target_id: String, only_id: Variant = null) -> void:
	if source_id.is_empty() or target_id.is_empty() or source_id == target_id:
		return
	var state: Dictionary = host.run_state
	var source := _find_owned_deck(state, source_id)
	var target := _find_owned_deck(state, target_id)
	if source.is_empty() or target.is_empty():
		return
	var can_edit := _is_safe_area_for_deck(state, source_id)
	var source_cards := _deck_cards(state, source, source_id)
	var kept := []
	var moved := []
	var incoming := _deck_cards(state, target, target_id).duplicate()
	var capacity := int(target.get("capacity", 25))
	var rare_slots := DeckEditions.rare_slot_capacity(target)
	for card in source_cards:
		if (only_id != null and card.get("id") != only_id) \
				or not can_transfer_deck_card(host, card, can_edit, source_id) \
				or not DeckEditorRules.add_card_error(incoming, card, capacity, rare_slots).is_empty():
			kept.append(card)
		else:
			incoming.append(card)
			moved.append(card)
	if kept.size() == source_cards.size():
		return
	if host.deck_editor_session_active and deck_allows_free_edit(state, source_id) \
			and not _is_safe_area_for_deck(state, target_id):
		for moved_card in moved:
			var moved_id := int(moved_card.get("id", -1))
			host.deck_editor_origins_by_card_id[moved_id] = null
			if is_rare_slot_card(moved_card):
				host.deck_editor_high_rarity_return_area_by_card_id[moved_id] = "floor"
	set_owned_deck_cards(host, source_id, kept)
	set_owned_deck_cards(host, target_id, incoming)
	host.game_audio.effect("insert")
	host.deck_editor_selected_deck_id = target_id
	host._show_deck()


static func on_run_card_dropped(target: Dictionary, data: Dictionary, host: Node) -> void:
	var card_id := int(data.get("card_id", -1))
	var source_area := str(data.get("source_area", ""))
	var target_area := str(target.get("area", ""))
	if str(data.get("kind", "")) == "run-ticket":
		var ticket_id := str(data.get("ticket_id", ""))
		if source_area == "floor" and target_area == "inventory":
			move_floor_consumable_to_inventory(host, ticket_id)
		elif source_area == "inventory" and target_area == "floor":
			move_inventory_consumable_to_floor(host, ticket_id)
		return
	if target_area == "deck":
		var target_deck_id := str(target.get("deck_id", ""))
		if source_area == "pendingRemoval" and str(data.get("source_deck_id", "")) == target_deck_id:
			restore_pending_deck_card(host, card_id)
		elif source_area == "deck":
			move_card_between_decks_by_id(host, card_id, str(data.get("source_deck_id", "")), target_deck_id)
		elif source_area in ["inventory", "floor"]:
			move_external_card_to_deck(host, card_id, source_area, target_deck_id)
		return
	if target_area == "inventory":
		if source_area == "deck":
			move_deck_card_to_inventory(host, card_id, str(data.get("source_deck_id", "")))
		elif source_area == "floor":
			move_floor_card_to_inventory(host, card_id)
		return
	if target_area == "floor" and source_area == "inventory":
		move_inventory_card_to_floor(host, card_id)
	elif target_area == "floor" and source_area == "deck":
		move_deck_card_to_floor(host, card_id, str(data.get("source_deck_id", "")))


static func on_deck_case_dropped(target: Dictionary, data: Dictionary, host: Node) -> void:
	if str(data.get("kind", "")) != "deck-case":
		return
	var deck_id := str(data.get("deck_id", ""))
	match str(target.get("area", "")):
		"owned":
			if target.get("transfer_cards", false):
				_transfer_cards(host, deck_id, str(target.get("deck_id", "")))
			else:
				swap_owned_decks(host, deck_id, str(target.get("deck_id", "")))
		"emptyOwned":
			pick_up_floor_deck(host, deck_id)
		"floor":
			drop_owned_deck(host, deck_id)


static func swap_owned_decks(host: Node, source_id: String, target_id: String) -> void:
	if source_id.is_empty() or target_id.is_empty() or source_id == target_id:
		return
	var run_state: Dictionary = host.run_state
	var decks: Array = run_state.get("owned_decks", []).duplicate(true)
	var source_index := -1
	var target_index := -1
	for index in range(decks.size()):
		var deck_id := str(decks[index].get("id", ""))
		if deck_id == source_id:
			source_index = index
		elif deck_id == target_id:
			target_index = index
	if source_index < 0 or target_index < 0:
		return
	var source_deck: Dictionary = decks[source_index]
	decks[source_index] = decks[target_index]
	decks[target_index] = source_deck
	run_state["owned_decks"] = decks
	host.game_audio.effect("place")
	host._sync_active_deck()
	host._save_run()
	host._show_deck()


static func pick_up_floor_deck(host: Node, deck_id: String) -> void:
	var run_state: Dictionary = host.run_state
	var decks: Array = run_state.get("owned_decks", []).duplicate(true)
	var limit := owned_deck_limit(host)
	if decks.size() >= limit:
		host.game_audio.effect("denied")
		return
	var position: Vector2i = run_state.get("position", Vector2i.ZERO)
	var floor_drops: Array = run_state.get("floor_deck_drops", []).duplicate(true)
	for index in range(floor_drops.size()):
		var drop: Dictionary = floor_drops[index]
		if int(drop.get("x", -1)) != position.x or int(drop.get("y", -1)) != position.y:
			continue
		var floor_deck: Dictionary = drop.get("deck", {})
		if str(floor_deck.get("id", "")) != deck_id:
			continue
		decks.append(floor_deck.duplicate(true))
		register_acquired_deck_origins(host, floor_deck)
		floor_drops.remove_at(index)
		run_state["owned_decks"] = decks
		run_state["floor_deck_drops"] = floor_drops
		host.game_audio.effect("pickup")
		host._save_run()
		host._show_deck()
		return


static func drop_owned_deck(host: Node, deck_id: String) -> void:
	var run_state: Dictionary = host.run_state
	var decks: Array = run_state.get("owned_decks", []).duplicate(true)
	var deck_index := -1
	for index in range(decks.size()):
		if str(decks[index].get("id", "")) == deck_id:
			deck_index = index
			break
	if deck_index < 0:
		return
	var dropped_deck: Dictionary = decks[deck_index]
	decks.remove_at(deck_index)
	run_state["owned_decks"] = decks
	if str(run_state.get("active_deck_id", "")) == deck_id:
		if decks.is_empty():
			run_state["active_deck_id"] = ""
			run_state["deck"] = []
		else:
			run_state["active_deck_id"] = str(decks[0].get("id", ""))
			run_state["deck"] = decks[0].get("cards", []).duplicate(true)
	var position: Vector2i = run_state.get("position", Vector2i.ZERO)
	var floor_drops: Array = run_state.get("floor_deck_drops", []).duplicate(true)
	floor_drops.append({"x": position.x, "y": position.y, "deck": dropped_deck, "player_dropped": true})
	run_state["floor_deck_drops"] = floor_drops
	host.game_audio.effect("drop")
	host._sync_active_deck()
	host._save_run()
	host._show_deck()


static func can_drop_extract_ticket(target: Dictionary, data: Dictionary, host: Node) -> bool:
	if str(data.get("kind", "")) != "run-ticket" or str(data.get("ticket_type", "")) != "extractTicket":
		return false
	var ticket_id := str(data.get("ticket_id", ""))
	var source_area := str(data.get("source_area", ""))
	if ticket_id.is_empty() or source_area not in ["inventory", "floor"]:
		return false
	var run_state: Dictionary = host.run_state
	var ticket_exists := _find_extract_ticket_index(run_state, source_area, ticket_id) >= 0
	if not ticket_exists:
		return false
	var card_id := int(target.get("card_id", -1))
	var deck_id := str(target.get("deck_id", ""))
	if card_id < 0 or deck_id.is_empty() or not host.deck_editor_origins_by_card_id.has(card_id):
		return false
	if origin_deck_id_for_card(host, card_id) != deck_id:
		return false
	var deck := _find_owned_deck(run_state, deck_id)
	if deck.is_empty():
		return false
	for card in _deck_cards(run_state, deck, deck_id):
		if int(card.get("id", -1)) == card_id:
			return not DeckEditorRules.is_bound(card)
	return false


static func _find_extract_ticket_index(run_state: Dictionary, source_area: String, ticket_id: String) -> int:
	if source_area == "inventory":
		var tickets: Array = run_state.get("inventory_consumables", [])
		for index in range(tickets.size()):
			if str(tickets[index].get("type", "")) == "extractTicket" \
					and (ticket_id == "" or str(tickets[index].get("id", "")) == ticket_id):
				return index
		return -1
	var ticket_position: Vector2i = run_state.get("position", Vector2i.ZERO)
	var drops: Array = run_state.get("floor_consumable_drops", [])
	for index in range(drops.size()):
		var drop: Dictionary = drops[index]
		if int(drop.get("x", -1)) != ticket_position.x or int(drop.get("y", -1)) != ticket_position.y:
			continue
		var ticket: Dictionary = drop.get("consumable", {})
		if str(ticket.get("type", "")) == "extractTicket" \
				and (ticket_id == "" or str(ticket.get("id", "")) == ticket_id):
			return index
	return -1


static func on_run_ticket_dropped(target: Dictionary, data: Dictionary, host: Node) -> void:
	if not can_drop_extract_ticket(target, data, host):
		return
	host.extraction_ticket_mode = true
	host.extraction_ticket_source = str(data.get("source_area", ""))
	host.extraction_ticket_id = str(data.get("ticket_id", ""))
	extract_owned_deck_card(host, str(target.get("deck_id", "")), int(target.get("card_id", -1)))


static func extract_owned_deck_card(host: Node, deck_id: String, card_id: int) -> void:
	if not host.extraction_ticket_mode:
		return
	if not host.deck_editor_origins_by_card_id.has(card_id) or origin_deck_id_for_card(host, card_id) != deck_id:
		return
	var run_state: Dictionary = host.run_state
	var ticket_index := _find_extract_ticket_index(run_state, host.extraction_ticket_source, host.extraction_ticket_id)
	if ticket_index < 0:
		host.extraction_ticket_mode = false
		host.extraction_ticket_id = ""
		host._show_deck()
		return
	var decks: Array = run_state.get("owned_decks", [])
	for deck_index in range(decks.size()):
		var deck: Dictionary = decks[deck_index].duplicate(true)
		if str(deck.get("id", "")) != deck_id:
			continue
		var cards: Array = deck.get("cards", [])
		for card_index in range(cards.size()):
			var card: Dictionary = cards[card_index]
			if int(card.get("id", -1)) != card_id:
				continue
			if DeckEditorRules.is_bound(card):
				return
			cards.remove_at(card_index)
			deck["cards"] = cards
			decks[deck_index] = deck
			run_state["owned_decks"] = decks
			if deck_id == str(run_state.get("active_deck_id", "starter")):
				run_state["deck"] = cards.duplicate(true)
				host._sync_active_deck()
			var ticket_frees_slot: bool = host.extraction_ticket_source == "inventory"
			var projected_inventory_count := inventory_item_count(run_state) - (1 if ticket_frees_slot else 0)
			var dropped_to_floor := projected_inventory_count >= inventory_limit(host)
			if dropped_to_floor:
				put_card_on_current_tile(run_state, card)
			else:
				var inventory: Array = run_state.get("inventory_cards", [])
				inventory.append(card.duplicate(true))
				run_state["inventory_cards"] = inventory
			host.deck_editor_origins_by_card_id[card_id] = null
			host.game_audio.effect("remove")
			host.deck_editor_high_rarity_return_area_by_card_id.erase(card_id)
			if host.extraction_ticket_source == "inventory":
				var tickets: Array = run_state.get("inventory_consumables", [])
				tickets.remove_at(ticket_index)
				run_state["inventory_consumables"] = tickets
			else:
				var floor_ticket_drops: Array = run_state.get("floor_consumable_drops", [])
				floor_ticket_drops.remove_at(ticket_index)
				run_state["floor_consumable_drops"] = floor_ticket_drops
			host.extraction_ticket_mode = false
			host.extraction_ticket_id = ""
			host._show_deck()
			return
	host.extraction_ticket_mode = false
	host.extraction_ticket_id = ""
	host._show_deck()


static func group_cards(cards: Array) -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	var group_index_by_key: Dictionary = {}
	for source_index in range(cards.size()):
		var card = cards[source_index]
		if not card is Dictionary:
			continue
		var key_parts := [
			str(card.get("name", "")),
			str(card.get("effect", "")),
			str(card.get("damageType", card.get("damage_type", ""))),
			str(card.get("cost", "")),
			str(card.get("value", "")),
			card.get("kill_log"),
			card.get("facets"),
			str(card.get("rarity", "")),
			"forged" if bool(card.get("forged", false)) else "normal",
			"bound" if DeckEditorRules.is_bound(card) else "unbound",
			"token" if bool(card.get("enemyToken", card.get("enemy_token", false))) else "card",
			JSON.stringify(card.get("forgeCostsCompleted", card.get("forge_costs_completed", []))),
		]
		var group_key := JSON.stringify(key_parts)
		if group_index_by_key.has(group_key):
			var existing: Dictionary = groups[int(group_index_by_key[group_key])]
			var ids: Array = existing["ids"]
			ids.append(int(card.get("id", -1)))
			existing["ids"] = ids
		else:
			group_index_by_key[group_key] = groups.size()
			groups.append({"card": card, "ids": [int(card.get("id", -1))], "source_index": source_index})
	groups.sort_custom(DeckCardView._card_group_less)
	return groups


static func group_consumables(consumables: Array) -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	var group_index_by_key: Dictionary = {}
	for consumable in consumables:
		if not consumable is Dictionary:
			continue
		var key := JSON.stringify([
			str(consumable.get("name", "")),
			str(consumable.get("type", "")),
			str(consumable.get("description", "")),
		])
		if group_index_by_key.has(key):
			var existing: Dictionary = groups[int(group_index_by_key[key])]
			var ids: Array = existing["ids"]
			ids.append(str(consumable.get("id", "")))
			existing["ids"] = ids
		else:
			group_index_by_key[key] = groups.size()
			groups.append({"card": consumable, "ids": [str(consumable.get("id", ""))]})
	return groups


static func group_representative(group: Dictionary) -> Dictionary:
	var representative: Dictionary = group.get("card", {}).duplicate(true)
	var ids: Array = group.get("ids", [])
	if not ids.is_empty():
		representative["id"] = ids.back()
	return representative
