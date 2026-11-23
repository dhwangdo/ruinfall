extends Control
class_name PortMapView

const MapRules = preload("res://scripts/map_rules.gd")
const TileAppearance = preload("res://scripts/map_tile_appearance.gd")
const EnemyCatalog = preload("res://scripts/enemy_catalog.gd")
const EnemyTileArt = preload("res://scripts/enemy_tile_art.gd")
const PlayerTileArt = preload("res://scripts/player_tile_art.gd")
const DeckIconArt = preload("res://scripts/deck_icon_art.gd")
const VaultRules = preload("res://scripts/deck_vault_rules.gd")
const CompactCardView = preload("res://scripts/compact_card_view.gd")
const ConsumableTicketVisual = preload("res://scripts/consumable_ticket_visual.gd")
const TIME_ROOM_COSMOS_SHADER = preload("res://shaders/time_room_cosmos.gdshader")
const WEB_MAP_FONT: FontFile = preload("res://assets/fonts/PretendardVariable.woff2")
const ROOM_BADGES := TileAppearance.ROOM_BADGES
const MAP_TILE_SIZE_DEFAULT := 85.0
const MAP_TILE_SIZE_MIN := 8.0
const MAP_TILE_SIZE_DEBUG_MIN := 5.5 # Allows inspecting an entire 212x47 region at 60 FPS in debug mode.
const DEBUG_FAST_TILE_SIZE_THRESHOLD := 14.0
const MAP_TILE_SIZE_MAX := 170.0
const MAP_TILE_SIZE_STEP := 5.44 # 136px web tile × 0.04 zoom step (also referenced by map_minimap.gd)
const MAP_ZOOM_FACTOR_PER_STEP := 1.10
const MAP_WHEEL_ZOOM_SENSITIVITY := 1.5
const ICON_MIN_TERRAIN_SIZE := 32.0
const ICON_MIN_TINKERER_STICKER_SIZE := 40.0
const TINKERER_BACKING_MIN_TILE_SIZE := 46.0
const ICON_MIN_VAULT_TILE := 36.0
const ICON_MIN_DECK_SIZE := 30.0
const ICON_MIN_ENEMY_SIZE := 28.0
const ICON_MIN_ENEMY_GROUP_SIZE := 24.0
const ICON_MIN_PLAYER_SIZE := 36.0
const ENEMY_BADGE_MIN_TILE_SIZE := 34.0
const ICON_OVERFLOW_BACKDROP_ENABLED := false
const TIME_ROOM_RED_PARADOX_ENABLED := false

signal tile_pressed(position: Vector2i)
signal floor_items_pressed
signal camera_changed(center: Vector2, zoom: float)
signal ping_clear_requested
signal deck_vault_preview_requested(position: Vector2i, anchor_global_rect: Rect2)
signal deck_vault_preview_clear_requested

const VAULT_COLOR := DeckIconArt.DECK_COLOR

var map_data: Dictionary = {}
var debug_mode := false
var floor_card_positions: Dictionary = {}
var floor_deck_positions: Dictionary = {}
var floor_consumable_positions: Dictionary = {}
var player_position := Vector2i.ZERO
var player_avatar := "human"
var time_paradox_active := false
var _cosmos_time := 0.0
var _cosmos_paradox_blend := 0.0
var _cosmos_initialized := false
var defeated_enemies: Array = []
var ping_position := Vector2i(-1, -1)
var ping_label := ""
var camera_center := Vector2(106.5, 0.5)
var tile_size := MAP_TILE_SIZE_DEFAULT
var gold_popup_text := ""
var gold_popup_remaining := 0.0
var ping_flash_time := 0.0
var _mouse_down := false
var _dragged := false
var _press_position := Vector2.ZERO
var _screen_touches: Dictionary = {}
var _ignore_touch_mouse_release := false
var _last_ping_arrow_click_msec := 0
var _hovered_deck_vault_position := Vector2i(-1, -1)
var _enemy_name_cache: Dictionary = {}
var _enemy_tile_cache: Dictionary = {}
var _enemy_sprite_draws: Array[Dictionary] = []
var _enemy_backdrop_draws: Array[Dictionary] = []
var _enemy_badge_draws: Array[Dictionary] = []
var _vault_icon_draws: Array[Dictionary] = []
var _terrain_icon_draws: Array[Dictionary] = []
var _tinkerer_icon_draws: Array[Dictionary] = []
var _deck_backdrop_draws: Array[Dictionary] = []
var _deck_hover_targets: Array[Dictionary] = []
var _player_sprite_draw: Dictionary = {}
var _terrain_sprite_layer: Node2D
var _enemy_sprite_layer: Node2D
var _future_vault_layer: Node2D
var _deck_icon_draws: Array[Rect2] = []
var _blue_deck_icon_draws: Array[Rect2] = []
var _deck_icon_layer: Node2D
var _overlay_layer: Node2D
var _time_room_cosmos_layer: ColorRect
var _time_room_cosmos_material: ShaderMaterial
var _enemy_state_font: Font
var _enemy_name_font: Font
var _motion: RefCounted
var _camera_duration_ms := 0.0
var _debug_terrain_layer: Node2D
var _debug_terrain_image: Image
var _debug_terrain_texture: ImageTexture
var _debug_terrain_seed := -1
var _debug_terrain_regions_mask := 0
var _debug_terrain_vault_count := -1
var _debug_fast_draw_active := false
var _debug_fast_viewport := Rect2i()
var _debug_fast_enemy_positions: Array[Vector2i] = []


func _ready() -> void:
	mouse_exited.connect(_clear_deck_vault_hover)
	_enemy_state_font = _web_map_font(900)
	_enemy_name_font = _web_map_font(700)
	_time_room_cosmos_material = ShaderMaterial.new()
	_time_room_cosmos_material.shader = TIME_ROOM_COSMOS_SHADER
	_time_room_cosmos_layer = ColorRect.new()
	_time_room_cosmos_layer.name = "TimeRoomCosmosBackground"
	_time_room_cosmos_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_time_room_cosmos_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time_room_cosmos_layer.show_behind_parent = true
	_time_room_cosmos_layer.material = _time_room_cosmos_material
	_time_room_cosmos_layer.visible = false
	add_child(_time_room_cosmos_layer)
	_debug_terrain_layer = Node2D.new()
	_debug_terrain_layer.name = "DebugTerrainLayer"
	_debug_terrain_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_debug_terrain_layer.draw.connect(_draw_debug_terrain_fast)
	add_child(_debug_terrain_layer)
	_future_vault_layer = Node2D.new()
	_future_vault_layer.name = "FutureVaultBackgrounds"
	_future_vault_layer.material = DeckIconArt.future_material()
	_future_vault_layer.draw.connect(_draw_future_vault_backgrounds)
	add_child(_future_vault_layer)
	_enemy_sprite_layer = Node2D.new()
	_enemy_sprite_layer.name = "EnemyTiles"
	_enemy_sprite_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_enemy_sprite_layer.draw.connect(_draw_enemy_sprites)
	add_child(_enemy_sprite_layer)
	_deck_icon_layer = Node2D.new()
	_deck_icon_layer.name = "FloorDeckIcons"
	_deck_icon_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_deck_icon_layer.material = DeckIconArt.palette_material()
	_deck_icon_layer.draw.connect(_draw_deck_icons)
	add_child(_deck_icon_layer)
	_terrain_sprite_layer = Node2D.new()
	_terrain_sprite_layer.name = "TerrainAndPlayerIcons"
	_terrain_sprite_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_terrain_sprite_layer.draw.connect(_draw_terrain_sprites)
	add_child(_terrain_sprite_layer)
	_overlay_layer = Node2D.new()
	_overlay_layer.name = "MapOverlayMarkers"
	_overlay_layer.draw.connect(_draw_overlay_markers)
	add_child(_overlay_layer)


func _web_map_font(weight: int) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = WEB_MAP_FONT
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): float(weight)}
	return font


func configure(data: Dictionary, player: Vector2i, defeated: Array, center: Vector2, zoom: float,
	floor_cards: Array = [], floor_deck_drops: Array = [], floor_consumable_drops: Array = [],
	ping: Vector2i = Vector2i(-1, -1), ping_text: String = "",
	motion: RefCounted = null, camera_duration_ms: float = 0.0) -> void:
	_clear_deck_vault_hover()
	_motion = motion
	_camera_duration_ms = maxf(camera_duration_ms, 0.0)
	map_data = data
	player_position = player
	defeated_enemies = defeated.duplicate()
	ping_position = ping
	ping_label = ping_text
	floor_card_positions.clear()
	floor_deck_positions.clear()
	floor_consumable_positions.clear()
	for drop in floor_cards:
		var drop_position := Vector2i(int(drop.get("x", -1)), int(drop.get("y", -1)))
		if not floor_card_positions.has(drop_position):
			floor_card_positions[drop_position] = drop.get("card", {})
	for drop in floor_deck_drops:
		var deck_pos := Vector2i(int(drop.get("x", -1)), int(drop.get("y", -1)))
		var dropped_deck: Dictionary = drop.get("deck", {})
		var is_blue: bool = dropped_deck.get("editions", []).has("giftFromFuture") or bool(dropped_deck.get("is_future_gift", false))
		floor_deck_positions[deck_pos] = is_blue or bool(floor_deck_positions.get(deck_pos, false))
	for drop in floor_consumable_drops:
		var drop_position := Vector2i(int(drop.get("x", -1)), int(drop.get("y", -1)))
		if not floor_consumable_positions.has(drop_position):
			floor_consumable_positions[drop_position] = drop.get("consumable", {}).duplicate(true)
	if _motion != null:
		_motion.call("retarget_camera", center, _camera_duration_ms)
		camera_center = _motion.call("camera_position")
	else:
		camera_center = center
	tile_size = clampf(zoom, MAP_TILE_SIZE_DEBUG_MIN if debug_mode else MAP_TILE_SIZE_MIN, MAP_TILE_SIZE_MAX)
	if _motion != null:
		_update_motion_visible_enemies()
	if not _cosmos_initialized:
		_cosmos_paradox_blend = 1.0 if (time_paradox_active and TIME_ROOM_RED_PARADOX_ENABLED) else 0.0
		_cosmos_initialized = true
	var in_time_room := not map_data.is_empty() and MapRules.is_time_room_map(map_data)
	set_process(in_time_room or gold_popup_remaining > 0.0 or _has_ping() or _motion_is_animating())
	queue_redraw()
	call_deferred("_focus_player_if_needed")


func show_gold_popup(amount: int) -> void:
	if amount <= 0:
		return
	gold_popup_text = "+$%d" % amount
	gold_popup_remaining = 1.25
	set_process(true)
	queue_redraw()


func set_ping(position: Vector2i, label: String) -> void:
	ping_position = position
	ping_label = label
	ping_flash_time = 0.0
	_last_ping_arrow_click_msec = 0
	set_process(gold_popup_remaining > 0.0 or _has_ping() or _motion_is_animating())
	queue_redraw()


func _draw() -> void:
	_vault_icon_draws.clear()
	if is_instance_valid(_future_vault_layer):
		_future_vault_layer.queue_redraw()
	_terrain_icon_draws.clear()
	_tinkerer_icon_draws.clear()
	_deck_backdrop_draws.clear()
	_deck_hover_targets.clear()
	if is_instance_valid(_terrain_sprite_layer):
		_terrain_sprite_layer.queue_redraw()
	_deck_icon_draws.clear()
	_blue_deck_icon_draws.clear()
	if is_instance_valid(_deck_icon_layer):
		_deck_icon_layer.queue_redraw()
	_enemy_sprite_draws.clear()
	_enemy_backdrop_draws.clear()
	_enemy_badge_draws.clear()
	_player_sprite_draw.clear()
	if is_instance_valid(_enemy_sprite_layer):
		_enemy_sprite_layer.queue_redraw()
	if is_instance_valid(_overlay_layer):
		_overlay_layer.queue_redraw()
	_debug_fast_draw_active = false
	_debug_fast_enemy_positions.clear()
	if is_instance_valid(_debug_terrain_layer):
		_debug_terrain_layer.queue_redraw()
	var in_time_room := not map_data.is_empty() and MapRules.is_time_room_map(map_data)
	if is_instance_valid(_time_room_cosmos_layer):
		_time_room_cosmos_layer.visible = in_time_room
		if in_time_room and _time_room_cosmos_material != null:
			_time_room_cosmos_material.set_shader_parameter("camera_center", camera_center)
			_time_room_cosmos_material.set_shader_parameter("tile_size", tile_size)
			_time_room_cosmos_material.set_shader_parameter("viewport_size", size)
			_time_room_cosmos_material.set_shader_parameter("room_origin", Vector2(MapRules.TIME_ROOM_ORIGIN))
			_time_room_cosmos_material.set_shader_parameter("cosmos_time", _cosmos_time)
			_time_room_cosmos_material.set_shader_parameter("paradox_blend", _cosmos_paradox_blend)
	if not in_time_room:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0e1210"))
	if map_data.is_empty() or tile_size <= 0.0:
		return
	var half_tiles := size / (2.0 * tile_size)
	var icon_pad := maxi(1, ceili(24.0 / tile_size))
	var first_x := floori(camera_center.x - half_tiles.x) - icon_pad
	var last_x := ceili(camera_center.x + half_tiles.x) + icon_pad
	var first_y := floori(camera_center.y - half_tiles.y) - icon_pad
	var last_y := ceili(camera_center.y + half_tiles.y) + icon_pad
	if in_time_room:
		_draw_time_room_void_grid(first_x, last_x, first_y, last_y)
	if debug_mode and not in_time_room and tile_size < DEBUG_FAST_TILE_SIZE_THRESHOLD:
		_ensure_debug_terrain_texture()
		_debug_fast_draw_active = true
		_debug_fast_viewport = Rect2i(first_x, first_y, last_x - first_x + 1, last_y - first_y + 1)
		_populate_debug_fast_icons(first_x, last_x, first_y, last_y)
		return
	var seen: Dictionary = map_data.get("seen", {})
	var visible_now: Dictionary = map_data.get("visible_now", {})
	var visible_enemy_cells: Dictionary = {}
	var remembered_enemy_cells: Dictionary = {}
	var visible_floor_card_cells: Dictionary = {}
	var visible_floor_deck_cells: Dictionary = {}
	var visible_floor_consumable_cells: Dictionary = {}
	for drop_position in floor_card_positions.keys():
		if debug_mode or seen.has(drop_position):
			visible_floor_card_cells[drop_position] = true
	for drop_position in floor_deck_positions.keys():
		if debug_mode or seen.has(drop_position):
			visible_floor_deck_cells[drop_position] = true
	for drop_position in floor_consumable_positions.keys():
		if debug_mode or seen.has(drop_position):
			visible_floor_consumable_cells[drop_position] = true
	var enemy_positions: Array = map_data.get("enemy_positions", [])
	var enemy_states: Array = map_data.get("enemy_states", [])
	for enemy_index in range(enemy_positions.size()):
		var enemy_position: Vector2i = enemy_positions[enemy_index]
		if enemy_position.x < first_x or enemy_position.x > last_x or enemy_position.y < first_y or enemy_position.y > last_y:
			continue
		var is_defeated := defeated_enemies.has(enemy_position)
		if enemy_index < enemy_states.size():
			is_defeated = is_defeated or bool(enemy_states[enemy_index].get("defeated", false))
		if not is_defeated and (debug_mode or visible_now.has(enemy_position)):
			var visible_state: Dictionary = enemy_states[enemy_index].duplicate(true) if enemy_index < enemy_states.size() else {}
			visible_state["_visual_enemy_id"] = enemy_index
			visible_enemy_cells[enemy_position] = visible_state
	var enemy_memory: Dictionary = map_data.get("enemy_memory", {})
	var enemy_memory_states: Dictionary = map_data.get("enemy_memory_states", {})
	if not debug_mode:
		for enemy_id in enemy_memory.keys():
			var remembered_position: Vector2i = enemy_memory[enemy_id]
			var position: Vector2i = remembered_position
			if position.x < first_x or position.x > last_x or position.y < first_y or position.y > last_y:
				continue
			if seen.has(position) and not visible_now.has(position) and not defeated_enemies.has(position):
				var enemy_index := int(enemy_id)
				var enemy_state: Dictionary = enemy_memory_states.get(enemy_id, {})
				if enemy_index >= 0 and enemy_index < enemy_states.size():
					enemy_state = enemy_state.duplicate(true)
					enemy_state["encounter_index"] = int(enemy_states[enemy_index].get("encounter_index", 0))
					remembered_enemy_cells[position] = enemy_state
	var player_in_safe_area := MapRules.is_safe_area_tile(map_data, player_position)
	var player_region := MapRules.region_index_at(player_position)
	var gold_piles: Dictionary = map_data.get("gold_piles", {})
	var viewport_cell_count := (last_x - first_x + 1) * (last_y - first_y + 1)
	if not debug_mode and seen.size() < viewport_cell_count:
		for raw_pos in seen.keys():
			var position: Vector2i = raw_pos
			if position.x < first_x or position.x > last_x or position.y < first_y or position.y > last_y:
				continue
			_draw_map_cell(position, visible_now, visible_enemy_cells, remembered_enemy_cells,
				visible_floor_card_cells, visible_floor_deck_cells, visible_floor_consumable_cells,
				gold_piles, player_in_safe_area, player_region)
	else:
		for y in range(first_y, last_y + 1):
			for x in range(first_x, last_x + 1):
				var position := Vector2i(x, y)
				if not debug_mode and not seen.has(position):
					continue
				if debug_mode and not MapRules.is_in_map_bounds_for(map_data, position):
					continue
				_draw_map_cell(position, visible_now, visible_enemy_cells, remembered_enemy_cells,
					visible_floor_card_cells, visible_floor_deck_cells, visible_floor_consumable_cells,
					gold_piles, player_in_safe_area, player_region)
	_draw_enemy_overlays(visible_enemy_cells, remembered_enemy_cells)


func _draw_time_room_void_grid(first_x: int, last_x: int, first_y: int, last_y: int) -> void:
	var x_start := size.x * 0.5 + (float(first_x) - camera_center.x) * tile_size
	var x_end := size.x * 0.5 + (float(last_x + 1) - camera_center.x) * tile_size
	var y_start := size.y * 0.5 + (float(first_y) - camera_center.y) * tile_size
	var y_end := size.y * 0.5 + (float(last_y + 1) - camera_center.y) * tile_size
	var grid_tint := Color("#88b4f2").lerp(Color("#f27e88"), _cosmos_paradox_blend)
	if tile_size >= 16.0:
		var line_col := Color(grid_tint, 0.08)
		var dash := maxf(2.0, tile_size / 12.0)
		for gx in range(first_x, last_x + 2):
			var x_px := size.x * 0.5 + (float(gx) - camera_center.x) * tile_size
			draw_dashed_line(Vector2(x_px, y_start), Vector2(x_px, y_end), line_col, 1.0, dash, false)
		for gy in range(first_y, last_y + 2):
			var y_px := size.y * 0.5 + (float(gy) - camera_center.y) * tile_size
			draw_dashed_line(Vector2(x_start, y_px), Vector2(x_end, y_px), line_col, 1.0, dash, false)
	else:
		var faint_col := Color(grid_tint, 0.045)
		for gx in range(first_x, last_x + 2):
			var x_px := size.x * 0.5 + (float(gx) - camera_center.x) * tile_size
			draw_line(Vector2(x_px, y_start), Vector2(x_px, y_end), faint_col, 1.0)
		for gy in range(first_y, last_y + 2):
			var y_px := size.y * 0.5 + (float(gy) - camera_center.y) * tile_size
			draw_line(Vector2(x_start, y_px), Vector2(x_end, y_px), faint_col, 1.0)


func _populate_debug_fast_icons(first_x: int, last_x: int, first_y: int, last_y: int) -> void:
	var room_types: Dictionary = map_data.get("room_types", {})
	for raw_pos in room_types.keys():
		if not (raw_pos is Vector2i):
			continue
		var pos: Vector2i = raw_pos
		if pos.x < first_x or pos.x > last_x or pos.y < first_y or pos.y > last_y:
			continue
		var rt := MapRules.room_type_at(map_data, pos)
		if rt == "void":
			continue
		var rect := _cell_rect(pos)
		if TileAppearance.ROOM_TEXTURES.has(rt):
			_terrain_icon_draws.append({
				"rect": _terrain_visual_rect(rect),
				"room_type": rt,
				"visible": true,
			})
		elif rt == "tinkerer":
			_tinkerer_icon_draws.append({
				"rect": rect,
				"position": pos,
				"visible": true,
			})
		elif rt == "deckVault":
			_draw_vault_symbol(rect, pos, VaultRules.region_offset(map_data, pos) > 0)
	for raw_pos in floor_deck_positions.keys():
		var pos: Vector2i = raw_pos
		if pos.x < first_x or pos.x > last_x or pos.y < first_y or pos.y > last_y:
			continue
		_draw_deck_drop_symbol(_cell_rect(pos), pos, bool(floor_deck_positions.get(pos, false)))
	var enemy_positions_fast: Array = map_data.get("enemy_positions", [])
	var enemy_states_fast: Array = map_data.get("enemy_states", [])
	var visible_enemy_cells: Dictionary = {}
	for enemy_index in range(enemy_positions_fast.size()):
		var ep: Vector2i = enemy_positions_fast[enemy_index]
		if ep.x < first_x or ep.x > last_x or ep.y < first_y or ep.y > last_y:
			continue
		var is_defeated := defeated_enemies.has(ep)
		if enemy_index < enemy_states_fast.size():
			is_defeated = is_defeated or bool(enemy_states_fast[enemy_index].get("defeated", false))
		if not is_defeated:
			_debug_fast_enemy_positions.append(ep)
			var visible_state: Dictionary = enemy_states_fast[enemy_index].duplicate(true) if enemy_index < enemy_states_fast.size() else {}
			visible_state["_visual_enemy_id"] = enemy_index
			visible_enemy_cells[ep] = visible_state
	_draw_enemy_overlays(visible_enemy_cells, {})
	if player_position.x >= first_x and player_position.x <= last_x \
		and player_position.y >= first_y and player_position.y <= last_y:
		_player_sprite_draw = {
			"rect": _player_visual_rect(_cell_rect(player_position)),
			"texture": PlayerTileArt.texture_for(player_avatar),
		}


func _draw_map_cell(position: Vector2i, visible_now: Dictionary, visible_enemy_cells: Dictionary,
	remembered_enemy_cells: Dictionary, visible_floor_card_cells: Dictionary,
	visible_floor_deck_cells: Dictionary, visible_floor_consumable_cells: Dictionary,
	gold_piles: Dictionary, player_in_safe_area: bool, player_region: int) -> void:
	var room_type := MapRules.room_type_at(map_data, position)
	if room_type == "void":
		return
	var in_time_room_map := MapRules.is_time_room_map(map_data)
	var is_time_room_cell := in_time_room_map and MapRules.is_time_room_tile(position)
	if in_time_room_map and not is_time_room_cell:
		return
	var rect := _cell_rect(position)
	var cell_visible := true if debug_mode else visible_now.has(position)
	var has_enemy := visible_enemy_cells.has(position) or remembered_enemy_cells.has(position)
	var tile_color_type := "boss" if has_enemy else room_type
	var fill := TileAppearance.full_map_fill(position, tile_color_type, MapRules.region_index_at(position))
	var edge := TileAppearance.full_map_edge(tile_color_type)
	if is_time_room_cell:
		var tr_idx := MapRules.time_room_tile_index(position)
		fill = TileAppearance.full_map_fill(position, "empty", tr_idx)
		edge = Color("#2e3c4a") if tr_idx == 7 else TileAppearance.full_map_edge("empty")
	elif room_type == "deckVault" and VaultRules.region_offset(map_data, position) > 0:
		fill = Color("#101a32")
		edge = Color("#eed079")
	var is_player_tile := position == player_position
	if not is_player_tile and not cell_visible:
		fill = TileAppearance.out_of_vision_color(fill, tile_color_type)
		edge = TileAppearance.out_of_vision_color(edge, tile_color_type)
	var is_safe_tile := MapRules.is_safe_area_tile(map_data, position)
	draw_rect(rect, fill)
	if tile_size >= 9.0 and not is_safe_tile:
		draw_rect(rect, edge, false, 1.0)
	var safe_area_active := player_in_safe_area and MapRules.region_index_at(position) == player_region
	var safe_lock_color := Color("#dba534") if safe_area_active \
		else fill.lerp(Color("#8c877c"), 0.50) if cell_visible \
		else fill.lerp(Color("#6b675f"), 0.30)
	if is_safe_tile and tile_size >= 14.0 and not TileAppearance.ROOM_TEXTURES.has(room_type):
		TileAppearance.draw_safe_area_padlock(self, rect, safe_lock_color)
	if is_player_tile:
		if tile_size >= 14.0:
			draw_rect(rect, Color(1.0, 1.0, 1.0, 0.14))
			draw_rect(rect.grow(-1.5), Color(1.0, 1.0, 1.0, 0.85), false, maxf(1.5, tile_size * 0.025))
		_player_sprite_draw = {
			"rect": _player_visual_rect(rect),
			"texture": PlayerTileArt.texture_for(player_avatar),
		}
	if TileAppearance.ROOM_TEXTURES.has(room_type):
		_terrain_icon_draws.append({
			"rect": _terrain_visual_rect(rect),
			"room_type": room_type,
			"visible": cell_visible,
		})
	elif room_type == "tinkerer":
		_tinkerer_icon_draws.append({
			"rect": rect,
			"position": position,
			"visible": cell_visible,
		})
	elif tile_size >= 38.0 and ROOM_BADGES.has(room_type):
		_draw_room_badge(rect, str(ROOM_BADGES[room_type]))
	if position == player_position:
		if visible_floor_card_cells.has(position):
			_draw_card_drop(rect, floor_card_positions[position])
	elif visible_enemy_cells.has(position) or remembered_enemy_cells.has(position):
		pass
	elif visible_floor_card_cells.has(position):
		_draw_card_drop(rect, floor_card_positions[position])
	if room_type == "deckVault":
		_draw_vault_symbol(rect, position, VaultRules.region_offset(map_data, position) > 0)
	if visible_floor_deck_cells.has(position):
		_draw_deck_drop_symbol(rect, position, bool(floor_deck_positions.get(position, false)))
	if visible_floor_consumable_cells.has(position):
		_draw_consumable_drop(rect, floor_consumable_positions.get(position, {}))
	var gold_amount := int(gold_piles.get(position, 0))
	if gold_amount > 0:
		var has_primary_item := visible_floor_card_cells.has(position) \
			or visible_floor_deck_cells.has(position) or visible_floor_consumable_cells.has(position)
		var gold_art_rect: Rect2
		if has_primary_item:
			var zoom_scale := tile_size / 136.0
			var secondary_size := 54.0 * zoom_scale
			var secondary_inset := 3.0 * zoom_scale
			gold_art_rect = Rect2(rect.end - Vector2.ONE * (secondary_size + secondary_inset),
				Vector2.ONE * secondary_size)
		else:
			var primary_size := tile_size * 0.94
			gold_art_rect = Rect2(rect.get_center() - Vector2.ONE * primary_size * 0.5,
				Vector2.ONE * primary_size)
		TileAppearance.draw_gold_pile(self, gold_art_rect, gold_amount)


func _process(delta: float) -> void:
	var needs_redraw := false
	var in_time_room := not map_data.is_empty() and MapRules.is_time_room_map(map_data)
	if in_time_room:
		var target_blend := 1.0 if (time_paradox_active and TIME_ROOM_RED_PARADOX_ENABLED) else 0.0
		var next_blend := move_toward(_cosmos_paradox_blend, target_blend, delta * 2.0)
		if not is_equal_approx(next_blend, _cosmos_paradox_blend):
			_cosmos_paradox_blend = next_blend
			needs_redraw = true
		_cosmos_time += delta * (1.0 + _cosmos_paradox_blend)
		if _time_room_cosmos_material != null:
			_time_room_cosmos_material.set_shader_parameter("cosmos_time", _cosmos_time)
			_time_room_cosmos_material.set_shader_parameter("paradox_blend", _cosmos_paradox_blend)
	if _motion != null and _motion_is_animating():
		camera_center = _motion.call("camera_position")
		needs_redraw = true
	if gold_popup_remaining > 0.0:
		gold_popup_remaining = maxf(0.0, gold_popup_remaining - delta)
		if gold_popup_remaining == 0.0:
			gold_popup_text = ""
		needs_redraw = true
	if _has_ping():
		ping_flash_time += delta
		needs_redraw = true
	set_process(in_time_room or gold_popup_remaining > 0.0 or _has_ping() or _motion_is_animating())
	if needs_redraw:
		queue_redraw()


func _motion_is_animating() -> bool:
	return _motion != null and bool(_motion.call("is_animating"))


func _update_motion_visible_enemies() -> void:
	var visible_positions: Dictionary = {}
	var visible_now: Dictionary = map_data.get("visible_now", {})
	var enemy_positions: Array = map_data.get("enemy_positions", [])
	var enemy_states: Array = map_data.get("enemy_states", [])
	for enemy_index in range(enemy_positions.size()):
		var position: Vector2i = enemy_positions[enemy_index]
		var is_defeated := defeated_enemies.has(position)
		if enemy_index < enemy_states.size():
			is_defeated = is_defeated or bool(enemy_states[enemy_index].get("defeated", false))
		if not is_defeated and (debug_mode or visible_now.has(position)):
			visible_positions[enemy_index] = Vector2(position)
	_motion.call("update_visible_enemies", visible_positions)


func _ensure_debug_terrain_texture() -> void:
	var cur_seed := int(map_data.get("seed", 0))
	var gen_regions: Dictionary = map_data.get("generated_regions", {})
	var mask := 0
	for r in range(MapRules.REGION_COUNT):
		if gen_regions.is_empty() or bool(gen_regions.get(r, false)):
			mask |= (1 << r)
	var opened_count := (map_data.get("opened_deck_vaults", {}) as Dictionary).size()
	var total_h := MapRules.HEIGHT + MapRules.ROCK_BARRIER_HEIGHT
	var full_rebuild := _debug_terrain_image == null \
		or _debug_terrain_seed != cur_seed \
		or _debug_terrain_vault_count != opened_count \
		or (_debug_terrain_regions_mask & ~mask) != 0
	var dirty_mask := mask if full_rebuild else (mask & ~_debug_terrain_regions_mask)
	if not full_rebuild and dirty_mask == 0:
		return
	if full_rebuild:
		_debug_terrain_image = Image.create(MapRules.WIDTH, total_h, false, Image.FORMAT_RGBA8)
		_debug_terrain_image.fill(Color(0.0, 0.0, 0.0, 0.0))
		# Top barrier strip (y = -ROCK_BARRIER_HEIGHT .. -1).
		for y in range(-MapRules.ROCK_BARRIER_HEIGHT, 0):
			var img_y := y + MapRules.ROCK_BARRIER_HEIGHT
			for x in range(MapRules.WIDTH):
				var pos := Vector2i(x, y)
				var rt := MapRules.room_type_at(map_data, pos)
				if rt != "void":
					_debug_terrain_image.set_pixel(x, img_y, TileAppearance.full_map_fill(pos, rt, -1))
	for r in range(MapRules.REGION_COUNT):
		if (dirty_mask & (1 << r)) == 0:
			continue
		var y_start := r * MapRules.REGION_STRIDE
		var y_end := mini(MapRules.HEIGHT, y_start + MapRules.REGION_STRIDE)
		for y in range(y_start, y_end):
			var img_y := y + MapRules.ROCK_BARRIER_HEIGHT
			var reg := MapRules.region_index_at(Vector2i(0, y))
			for x in range(MapRules.WIDTH):
				var pos := Vector2i(x, y)
				var rt := MapRules.room_type_at(map_data, pos)
				if rt == "void":
					continue
				var fill := TileAppearance.full_map_fill(pos, rt, reg)
				if rt == "deckVault" and VaultRules.region_offset(map_data, pos) > 0:
					fill = Color("#101a32")
				_debug_terrain_image.set_pixel(x, img_y, fill)
	if _debug_terrain_texture == null or full_rebuild:
		_debug_terrain_texture = ImageTexture.create_from_image(_debug_terrain_image)
	else:
		_debug_terrain_texture.update(_debug_terrain_image)
	_debug_terrain_seed = cur_seed
	_debug_terrain_regions_mask = mask
	_debug_terrain_vault_count = opened_count


func _draw_debug_terrain_fast() -> void:
	if not _debug_fast_draw_active or _debug_terrain_texture == null:
		return
	var top_left := size * 0.5 + (Vector2(0.0, float(-MapRules.ROCK_BARRIER_HEIGHT)) - camera_center) * tile_size
	var tex_size := Vector2(float(MapRules.WIDTH), float(MapRules.HEIGHT + MapRules.ROCK_BARRIER_HEIGHT)) * tile_size
	_debug_terrain_layer.draw_texture_rect(_debug_terrain_texture, Rect2(top_left, tex_size), false)

	var vp := _debug_fast_viewport
	for raw_pos in floor_card_positions.keys():
		var pos: Vector2i = raw_pos
		if vp.has_point(pos):
			_debug_terrain_layer.draw_rect(_cell_rect(pos).grow(-tile_size * 0.22), Color("#e5dcc6"))
	for raw_pos in floor_consumable_positions.keys():
		var pos: Vector2i = raw_pos
		if vp.has_point(pos):
			_debug_terrain_layer.draw_rect(_cell_rect(pos).grow(-tile_size * 0.22), Color("#7ad6cf"))
	var gold_piles: Dictionary = map_data.get("gold_piles", {})
	for raw_pos in gold_piles.keys():
		var pos: Vector2i = raw_pos
		if int(gold_piles[raw_pos]) > 0 and vp.has_point(pos):
			_debug_terrain_layer.draw_rect(_cell_rect(pos).grow(-tile_size * 0.30), Color("#e5b842"))


func _has_ping() -> bool:
	return ping_position.x >= 0 and ping_position.y >= 0


func _ping_screen_center() -> Vector2:
	return size * 0.5 + (Vector2(ping_position) + Vector2(0.5, 0.5) - camera_center) * tile_size


func _ping_center_is_offscreen() -> bool:
	var center := _ping_screen_center()
	return center.x < 0.0 or center.x > size.x or center.y < 0.0 or center.y > size.y


func _draw_ping_tile(canvas: CanvasItem, rect: Rect2) -> void:
	var pulse := 0.72 + 0.28 * sin(ping_flash_time * 5.0)
	var glow := Color("#ff334b")
	glow.a = pulse
	var eff_side := maxf(tile_size, 38.0)
	var ping_rect := _centered_square(rect, eff_side) if tile_size < eff_side else rect
	var inset := maxf(1.0, eff_side * 0.04)
	var halo := Color("#ff334b")
	halo.a = pulse * 0.2
	canvas.draw_rect(ping_rect.grow(-inset - 1.0), halo, false, maxf(1.5, eff_side * 0.08))
	canvas.draw_rect(ping_rect.grow(-inset), glow, false, maxf(1.5, eff_side * 0.055))


func _ping_arrow_center() -> Vector2:
	var direction := _ping_screen_center() - size * 0.5
	if direction.length_squared() < 0.01:
		return size * 0.5
	var half_bounds := Vector2(maxf(14.0, size.x * 0.5 - 28.0), maxf(14.0, size.y * 0.5 - 28.0))
	var x_scale := half_bounds.x / absf(direction.x) if absf(direction.x) > 0.01 else INF
	var y_scale := half_bounds.y / absf(direction.y) if absf(direction.y) > 0.01 else INF
	return size * 0.5 + direction * minf(x_scale, y_scale)


func _draw_ping_arrow(canvas: CanvasItem) -> void:
	var direction := (_ping_screen_center() - size * 0.5).normalized()
	var center := _ping_arrow_center()
	var perpendicular := Vector2(-direction.y, direction.x)
	var points := PackedVector2Array([
		center + direction * 15.0,
		center - direction * 10.0 + perpendicular * 9.0,
		center - direction * 10.0 - perpendicular * 9.0,
	])
	var pulse := 0.72 + 0.28 * sin(ping_flash_time * 5.0)
	var arrow_color := Color("#ff5367")
	arrow_color.a = pulse
	canvas.draw_colored_polygon(points, Color("#07120f"))
	canvas.draw_polyline(PackedVector2Array([points[0], points[1], points[2], points[0]]), arrow_color, 3.0, true)
	if ping_label.is_empty():
		return
	var map_font := get_theme_default_font()
	var text_size := map_font.get_string_size(ping_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	var label_width := minf(190.0, text_size.x + 16.0)
	var label_height := 25.0
	var label_x := clampf(center.x - label_width * 0.5, 4.0, size.x - label_width - 4.0)
	var label_y := clampf(center.y - 34.0, 4.0, size.y - label_height - 4.0)
	var label_rect := Rect2(Vector2(label_x, label_y), Vector2(label_width, label_height))
	canvas.draw_rect(label_rect, Color("#2a070e"))
	canvas.draw_rect(label_rect, arrow_color, false, 1.5)
	canvas.draw_string(map_font, Vector2(label_x + 8.0, label_y + 17.0), ping_label,
		HORIZONTAL_ALIGNMENT_LEFT, label_width - 16.0, 13, Color.WHITE)


func _draw_overlay_markers() -> void:
	if map_data.is_empty() or tile_size <= 0.0:
		return
	if _has_ping():
		var ping_rect := _cell_rect(ping_position)
		if Rect2(Vector2.ZERO, size).intersects(_centered_square(ping_rect, maxf(tile_size, 38.0))):
			_draw_ping_tile(_overlay_layer, ping_rect)
	if _has_ping() and _ping_center_is_offscreen():
		_draw_ping_arrow(_overlay_layer)
	if gold_popup_remaining > 0.0:
		var elapsed := 1.25 - gold_popup_remaining
		var player_rect := _cell_rect(player_position)
		var visual_top := _player_visual_rect(player_rect).position.y
		var baseline := minf(player_rect.position.y, visual_top) - elapsed * 16.0
		var popup_color := Color("#f0c646")
		popup_color.a = clampf(gold_popup_remaining / 0.35, 0.0, 1.0)
		_overlay_layer.draw_string(ThemeDB.fallback_font, Vector2(player_rect.get_center().x - 36.0, baseline),
			gold_popup_text, HORIZONTAL_ALIGNMENT_CENTER, 72.0, 18, popup_color)


func _is_ping_arrow_at(point: Vector2) -> bool:
	return _has_ping() and _ping_center_is_offscreen() and point.distance_to(_ping_arrow_center()) <= 24.0


func _centered_square(rect: Rect2, side: float) -> Rect2:
	return Rect2(rect.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side)


func _overflow_alpha(icon_side: float) -> float:
	if not ICON_OVERFLOW_BACKDROP_ENABLED:
		return 0.0
	return clampf((icon_side - tile_size * 0.92) / 10.0, 0.0, 1.0)


func _terrain_visual_rect(rect: Rect2) -> Rect2:
	return _centered_square(rect, maxf(tile_size * 0.90, ICON_MIN_TERRAIN_SIZE))


func _deck_visual_rect(rect: Rect2) -> Rect2:
	return _centered_square(rect, maxf(tile_size * 0.72, ICON_MIN_DECK_SIZE))


func _player_visual_rect(rect: Rect2) -> Rect2:
	return _centered_square(rect, maxf(tile_size * 0.88, ICON_MIN_PLAYER_SIZE))


func _enemy_visual_rects(cell: Rect2, count: int) -> Array[Rect2]:
	if count <= 0:
		return []
	var min_side := ICON_MIN_ENEMY_SIZE if count == 1 else ICON_MIN_ENEMY_GROUP_SIZE
	if cell.size.x * 0.56 >= min_side:
		return EnemyTileArt.map_rects(cell, count)
	var result: Array[Rect2] = []
	var side := min_side
	var step := side * 0.44
	var center := cell.get_center()
	for index in count:
		var offset := (index - (count - 1) * 0.5) * step
		var lift := -side * 0.12 if count > 1 and index % 2 == 0 else 0.0
		result.append(Rect2(Vector2(center.x - side * 0.5 + offset,
			center.y - side * 0.5 + lift), Vector2.ONE * side))
	return result


func _draw_rounded_backdrop(canvas: CanvasItem, rect: Rect2, radius: float,
	fill: Color, border: Color, border_width: float) -> void:
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var points := PackedVector2Array()
	var corners := [
		[Vector2(rect.end.x - r, rect.position.y + r), -90.0],
		[Vector2(rect.end.x - r, rect.end.y - r), 0.0],
		[Vector2(rect.position.x + r, rect.end.y - r), 90.0],
		[Vector2(rect.position.x + r, rect.position.y + r), 180.0],
	]
	for corner in corners:
		var corner_center: Vector2 = corner[0]
		var start_angle: float = corner[1]
		for step in range(4):
			var angle := deg_to_rad(start_angle + float(step) * 90.0 / 3.0)
			points.append(corner_center + Vector2(cos(angle), sin(angle)) * r)
	canvas.draw_colored_polygon(points, fill)
	if border_width > 0.0 and border.a > 0.01:
		var closed := points.duplicate()
		closed.append(points[0])
		canvas.draw_polyline(closed, border, border_width, true)


func _draw_vault_symbol(rect: Rect2, position: Vector2i, future: bool = false) -> void:
	var eff_tile := maxf(tile_size, ICON_MIN_VAULT_TILE)
	var visual_rect := _centered_square(rect, eff_tile) if tile_size < eff_tile else rect
	_vault_icon_draws.append({"rect": visual_rect, "tile_rect": rect, "future": future})
	_deck_hover_targets.append({"position": position, "rect": visual_rect})


func _draw_room_badge(rect: Rect2, label: String) -> void:
	TileAppearance.draw_room_badge(self, rect, tile_size, label, get_theme_default_font())


func _draw_card_drop(rect: Rect2, card: Dictionary) -> void:
	# Browser MapFloorItem uses the standard 82px compact card in a 136px tile.
	var card_size := CompactCardView.CARD_SIZE * (tile_size / 136.0)
	CompactCardView.draw_map_preview(self, card, Rect2(rect.get_center() - card_size * 0.5, card_size))


func _draw_enemy_overlays(visible_enemies: Dictionary, remembered_enemies: Dictionary) -> void:
	_enemy_sprite_draws.clear()
	_enemy_backdrop_draws.clear()
	_enemy_badge_draws.clear()
	var enemy_positions: Dictionary = visible_enemies.duplicate()
	for position in remembered_enemies.keys():
		if not enemy_positions.has(position):
			enemy_positions[position] = remembered_enemies[position]
	for position in enemy_positions.keys():
		var enemy_state: Dictionary = enemy_positions[position]
		var encounter_index := int(enemy_state.get("encounter_index", -1))
		var is_remembered := remembered_enemies.has(position) and not visible_enemies.has(position)
		var has_horizontal_neighbor := enemy_positions.has(position + Vector2i.LEFT) \
			or enemy_positions.has(position + Vector2i.RIGHT)
		var rect := _cell_rect(position)
		if _motion != null and enemy_state.has("_visual_enemy_id"):
			var visual_position: Vector2 = _motion.call("enemy_position", int(enemy_state["_visual_enemy_id"]), Vector2(position))
			rect.position += (visual_position - Vector2(position)) * tile_size
		var tiles := _enemy_tiles(encounter_index)
		var sprite_rects := _enemy_visual_rects(rect, tiles.size())
		if not sprite_rects.is_empty():
			var group_bounds := sprite_rects[0]
			for index in range(1, sprite_rects.size()):
				group_bounds = group_bounds.merge(sprite_rects[index])
			var alpha := _overflow_alpha(sprite_rects[0].size.x)
			if alpha > 0.01:
				_enemy_backdrop_draws.append({
					"rect": group_bounds.grow_individual(3.5, 3.0, 3.5, 3.0),
					"remembered": is_remembered,
					"alpha": alpha,
				})
		for index in tiles.size():
			_enemy_sprite_draws.append({"texture": tiles[index], "rect": sprite_rects[index],
				"color": Color(0.55, 0.55, 0.55, 0.7) if is_remembered else Color.WHITE})
		if tile_size >= ENEMY_BADGE_MIN_TILE_SIZE:
			_enemy_badge_draws.append({"rect": rect, "symbol": TileAppearance.awareness_symbol("sleeping"),
				"remembered": is_remembered, "neighbor": has_horizontal_neighbor, "has_sprite": not tiles.is_empty()})
	if is_instance_valid(_enemy_sprite_layer):
		_enemy_sprite_layer.queue_redraw()


func _draw_future_vault_backgrounds() -> void:
	for item in _vault_icon_draws:
		if item.future:
			DeckIconArt.draw_future_background(_future_vault_layer, (item.get("tile_rect", item.rect) as Rect2).grow(-1.0))


func _draw_terrain_sprites() -> void:
	for rect in _blue_deck_icon_draws:
		_terrain_sprite_layer.draw_texture_rect(DeckIconArt.RARE, rect, false)
	var map_seed := int(map_data.get("seed", map_data.get("map_seed", 0)))
	for item in _terrain_icon_draws:
		var icon_rect: Rect2 = item.rect
		var room_type: String = item.room_type
		var alpha := _overflow_alpha(icon_rect.size.x)
		if alpha > 0.01:
			var accent := TileAppearance.full_map_fill(Vector2i.ZERO, room_type, 0).lightened(0.22)
			if not bool(item.get("visible", true)):
				accent = TileAppearance.out_of_vision_color(accent, room_type)
			accent.a = 0.92 * alpha
			_draw_rounded_backdrop(_terrain_sprite_layer, icon_rect.grow(3.0), 5.0,
				Color("#0c100f", 0.80 * alpha), accent, 1.6)
		_terrain_sprite_layer.draw_texture_rect(TileAppearance.ROOM_TEXTURES[room_type], icon_rect, false)
	for item in _tinkerer_icon_draws:
		var cell_rect: Rect2 = item.rect
		var draw_backing := tile_size >= TINKERER_BACKING_MIN_TILE_SIZE
		var min_sticker := ICON_MIN_TINKERER_STICKER_SIZE if not draw_backing else minf(ICON_MIN_TINKERER_STICKER_SIZE, tile_size * 0.78)
		TileAppearance.draw_tinkerer_sticker(_terrain_sprite_layer, cell_rect, tile_size, item.position, map_seed, draw_backing, min_sticker)
	for item in _vault_icon_draws:
		TileAppearance.draw_vault_symbol(_terrain_sprite_layer, item.rect, maxf(tile_size, ICON_MIN_VAULT_TILE), VAULT_COLOR, item.future)
	if not _player_sprite_draw.is_empty():
		var player_rect: Rect2 = _player_sprite_draw["rect"]
		var alpha := _overflow_alpha(player_rect.size.x)
		if alpha > 0.01:
			var center := player_rect.get_center()
			var radius := player_rect.size.x * 0.5 + 3.5
			_terrain_sprite_layer.draw_circle(center, radius, Color("#0c1210", 0.84 * alpha))
			_terrain_sprite_layer.draw_arc(center, radius, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.95 * alpha), 2.0, true)
		var player_tex: Texture2D = _player_sprite_draw.get("texture", null)
		if player_tex != null:
			_terrain_sprite_layer.draw_texture_rect(player_tex, player_rect, false)


func _draw_enemy_sprites() -> void:
	for item in _enemy_backdrop_draws:
		var alpha: float = item.alpha
		var remembered: bool = item.remembered
		var fill := Color("#141414", 0.68 * alpha) if remembered else Color("#120b0b", 0.76 * alpha)
		var border := Color("#8a867e", 0.68 * alpha) if remembered else Color("#d95348", 0.88 * alpha)
		_draw_rounded_backdrop(_enemy_sprite_layer, item.rect, 7.0, fill, border, 1.5)
	for item in _enemy_sprite_draws:
		_enemy_sprite_layer.draw_texture_rect(item.texture, item.rect, false, item.color)
	# Status markers are drawn above monsters.
	for item in _enemy_badge_draws:
		TileAppearance.draw_enemy_badge(_enemy_sprite_layer, item.rect, tile_size, item.symbol,
			"", item.remembered, item.neighbor, _enemy_state_font, _enemy_name_font, item.has_sprite)
	for item in _deck_backdrop_draws:
		var deck_rect: Rect2 = item.rect
		var alpha: float = item.alpha
		var border := Color("#79b8ff", 0.92 * alpha) if bool(item.is_blue) else Color("#ffad42", 0.92 * alpha)
		_draw_rounded_backdrop(_enemy_sprite_layer, deck_rect.grow(3.0), 5.0,
			Color("#0d100f", 0.78 * alpha), border, 1.5)


func _enemy_tiles(encounter_index: int) -> Array[Texture2D]:
	if encounter_index < 0:
		return []
	if not _enemy_tile_cache.has(encounter_index):
		var rng := RandomNumberGenerator.new()
		rng.seed = encounter_index + 1
		var encounter := EnemyCatalog.create_encounter(encounter_index, rng)
		var enemies: Array = encounter.get("enemies", [encounter])
		var tiles: Array[Texture2D] = []
		for enemy in enemies:
			var tile := EnemyTileArt.texture_for(enemy)
			if tile != null:
				tiles.append(tile)
		_enemy_tile_cache[encounter_index] = tiles
	return _enemy_tile_cache[encounter_index]


func _enemy_name(encounter_index: int) -> String:
	if encounter_index < 0:
		return ""
	if not _enemy_name_cache.has(encounter_index):
		var label_rng := RandomNumberGenerator.new()
		label_rng.seed = encounter_index + 1
		var encounter: Dictionary = EnemyCatalog.create_encounter(encounter_index, label_rng)
		var enemies: Array = encounter.get("enemies", [])
		var label := str(encounter.get("name", ""))
		if enemies.size() > 1:
			var first_name := str(enemies[0].get("name", ""))
			var same_enemy := true
			for enemy in enemies:
				if str(enemy.get("name", "")) != first_name:
					same_enemy = false
					break
			label = "%s %d마리" % [first_name, enemies.size()] if same_enemy else "%s + ?" % first_name
		_enemy_name_cache[encounter_index] = label
	return str(_enemy_name_cache[encounter_index])


func _draw_deck_drop_symbol(rect: Rect2, position: Vector2i, is_blue: bool = false) -> void:
	var visual_rect := _deck_visual_rect(rect)
	var alpha := _overflow_alpha(visual_rect.size.x)
	if alpha > 0.01:
		_deck_backdrop_draws.append({"rect": visual_rect, "is_blue": is_blue, "alpha": alpha})
	_deck_hover_targets.append({"position": position, "rect": visual_rect})
	if is_blue:
		_blue_deck_icon_draws.append(visual_rect)
	else:
		_deck_icon_draws.append(visual_rect)


func _draw_deck_icons() -> void:
	for rect in _deck_icon_draws:
		_deck_icon_layer.draw_texture_rect(DeckIconArt.RARE, rect, false)


func _draw_consumable_drop(rect: Rect2, consumable: Dictionary) -> void:
	if consumable.is_empty():
		return
	var ticket_size := tile_size * (82.0 / 136.0)
	ConsumableTicketVisual.draw_compact(self, consumable,
		Rect2(rect.get_center() - Vector2.ONE * ticket_size * 0.5, Vector2.ONE * ticket_size))


func _floor_item_hit_test(position: Vector2i, point: Vector2) -> bool:
	var rect := _cell_rect(position)
	if floor_consumable_positions.has(position):
		var ticket_size := tile_size * (82.0 / 136.0)
		var ticket_rect := Rect2(rect.get_center() - Vector2.ONE * ticket_size * 0.5, Vector2.ONE * ticket_size)
		if ticket_rect.has_point(point):
			return true
	if floor_deck_positions.has(position):
		var deck_rect := _deck_visual_rect(rect)
		if deck_rect.has_point(point):
			return true
	if floor_card_positions.has(position):
		var icon_scale := 0.24 if position == player_position else 0.48
		var alignment := Vector2(0.76, 0.76) if position == player_position else Vector2(0.5, 0.5)
		var icon_size := tile_size * icon_scale
		var icon_center := rect.position + rect.size * alignment
		var icon_rect := Rect2(icon_center - Vector2(icon_size * 0.5, icon_size * 0.58),
			Vector2(icon_size, icon_size * 1.16))
		if icon_rect.grow(maxf(1.0, tile_size * 0.06) * 0.5).has_point(point):
			return true
	var gold_amount := int(map_data.get("gold_piles", {}).get(position, 0))
	if gold_amount > 0:
		var has_primary_item := floor_card_positions.has(position) or floor_deck_positions.has(position) \
			or floor_consumable_positions.has(position)
		var gold_art_rect: Rect2
		if has_primary_item:
			var zoom_scale := tile_size / 136.0
			var secondary_size := 54.0 * zoom_scale
			var secondary_inset := 3.0 * zoom_scale
			gold_art_rect = Rect2(rect.end - Vector2.ONE * (secondary_size + secondary_inset),
				Vector2.ONE * secondary_size)
		else:
			var primary_size := tile_size * 0.94
			gold_art_rect = Rect2(rect.get_center() - Vector2.ONE * primary_size * 0.5,
				Vector2.ONE * primary_size)
		if gold_art_rect.has_point(point):
			return true
	return false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP and mouse_button.pressed:
			_clear_deck_vault_hover()
			_zoom_at(mouse_button.position, MAP_WHEEL_ZOOM_SENSITIVITY)
			accept_event()
		elif mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse_button.pressed:
			_clear_deck_vault_hover()
			_zoom_at(mouse_button.position, -MAP_WHEEL_ZOOM_SENSITIVITY)
			accept_event()
		elif mouse_button.button_index == MOUSE_BUTTON_LEFT:
			if mouse_button.pressed:
				_mouse_down = true
				_dragged = false
				_press_position = mouse_button.position
			else:
				if _ignore_touch_mouse_release:
					_ignore_touch_mouse_release = false
					_mouse_down = false
					accept_event()
					return
				if _mouse_down and not _dragged:
					_clear_deck_vault_hover()
				if _mouse_down and not _dragged:
					if _is_ping_arrow_at(mouse_button.position):
						var now := Time.get_ticks_msec()
						if _last_ping_arrow_click_msec > 0 and now - _last_ping_arrow_click_msec <= 450:
							ping_clear_requested.emit()
							_last_ping_arrow_click_msec = 0
						else:
							_last_ping_arrow_click_msec = now
					else:
						_last_ping_arrow_click_msec = 0
						var clicked_position := _world_position(mouse_button.position)
						var has_floor_drop := floor_card_positions.has(clicked_position) \
							or floor_deck_positions.has(clicked_position) \
							or floor_consumable_positions.has(clicked_position)
						if clicked_position == player_position and (has_floor_drop \
							or _floor_item_hit_test(clicked_position, mouse_button.position)):
							floor_items_pressed.emit()
						else:
							tile_pressed.emit(clicked_position)
				_mouse_down = false
				accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_screen_touches[touch.index] = touch.position
		else:
			_screen_touches.erase(touch.index)
		if _screen_touches.size() >= 2:
			_mouse_down = false
			_dragged = true
			_ignore_touch_mouse_release = true
			accept_event()
	elif event is InputEventScreenDrag:
		var touch_drag := event as InputEventScreenDrag
		if _screen_touches.has(touch_drag.index):
			var previous_touches: Dictionary = _screen_touches.duplicate()
			_screen_touches[touch_drag.index] = touch_drag.position
			if _screen_touches.size() >= 2:
				var points := _screen_touches.values()
				var previous_points := previous_touches.values()
				var previous_midpoint: Vector2 = (previous_points[0] + previous_points[1]) * 0.5
				var midpoint: Vector2 = (points[0] + points[1]) * 0.5
				var previous_distance: float = previous_points[0].distance_to(previous_points[1])
				var distance: float = points[0].distance_to(points[1])
				if previous_distance > 0.0 and distance > 0.0:
					_zoom_between(previous_midpoint, midpoint, distance / previous_distance)
				_clear_deck_vault_hover()
				accept_event()
	elif event is InputEventMagnifyGesture:
		var magnify := event as InputEventMagnifyGesture
		_zoom_at_factor(magnify.position, magnify.factor)
		_clear_deck_vault_hover()
		accept_event()
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _mouse_down:
			if not _dragged and motion.position.distance_to(_press_position) > 6.0:
				_dragged = true
				_last_ping_arrow_click_msec = 0
				_clear_deck_vault_hover()
			if _dragged:
				camera_center -= motion.relative / tile_size
				_snap_motion_camera()
				queue_redraw()
				camera_changed.emit(camera_center, tile_size)
				accept_event()
		else:
			_update_deck_vault_hover(motion.position)


func focus_if_player_left_view() -> void:
	_focus_player_if_needed()


func _focus_player_if_needed() -> void:
	if _motion != null:
		return
	if size.x <= 1.0 or size.y <= 1.0 or tile_size <= 0.0:
		return
	var half_tiles := size / (2.0 * tile_size)
	var player_center := Vector2(player_position) + Vector2(0.5, 0.5)
	if absf(player_center.x - camera_center.x) > half_tiles.x - 2.0 \
		or absf(player_center.y - camera_center.y) > half_tiles.y - 2.0:
		camera_center = player_center
		queue_redraw()
		camera_changed.emit(camera_center, tile_size)


func _zoom_at(mouse_position: Vector2, direction: float) -> void:
	_clear_deck_vault_hover()
	var factor := pow(MAP_ZOOM_FACTOR_PER_STEP, direction)
	_zoom_at_factor(mouse_position, factor)


func _zoom_at_factor(mouse_position: Vector2, factor: float) -> void:
	if factor <= 0.0 or is_equal_approx(factor, 1.0):
		return
	_zoom_between(mouse_position, mouse_position, factor)


func _zoom_between(previous_position: Vector2, position: Vector2, factor: float) -> void:
	if factor <= 0.0:
		return
	var world_before := _world_position_float(previous_position)
	tile_size = clampf(tile_size * factor,
		MAP_TILE_SIZE_DEBUG_MIN if debug_mode else MAP_TILE_SIZE_MIN, MAP_TILE_SIZE_MAX)
	camera_center = world_before - (position - size * 0.5) / tile_size
	_snap_motion_camera()
	queue_redraw()
	camera_changed.emit(camera_center, tile_size)


func zoom_by(direction: float) -> void:
	if is_zero_approx(direction):
		return
	_zoom_at(size * 0.5, direction)


func reset_zoom() -> void:
	_clear_deck_vault_hover()
	tile_size = MAP_TILE_SIZE_DEFAULT
	camera_center = Vector2(player_position) + Vector2(0.5, 0.5)
	_snap_motion_camera()
	queue_redraw()
	camera_changed.emit(camera_center, tile_size)


func _snap_motion_camera() -> void:
	if _motion == null:
		return
	_motion.call("snap_camera", camera_center)
	camera_center = _motion.call("camera_position")


func _world_position(mouse_position: Vector2) -> Vector2i:
	var point := _world_position_float(mouse_position)
	return Vector2i(floori(point.x), floori(point.y))


func _world_position_float(mouse_position: Vector2) -> Vector2:
	return camera_center + (mouse_position - size * 0.5) / tile_size


func _cell_rect(position: Vector2i) -> Rect2:
	var center := size * 0.5 + (Vector2(position) + Vector2(0.5, 0.5) - camera_center) * tile_size
	return Rect2(center - Vector2.ONE * tile_size * 0.5, Vector2.ONE * tile_size)


func _update_deck_vault_hover(point: Vector2) -> void:
	var position := _world_position(point)
	var is_seen := MapRules.is_cell_seen_for_display(map_data, position, debug_mode)
	var room_key := "%d,%d" % [position.x, position.y]
	var opened_vaults: Dictionary = map_data.get("opened_deck_vaults", {})
	var has_floor_deck := floor_deck_positions.has(position)
	var has_unopened_vault := MapRules.room_type_at(map_data, position) == "deckVault" \
		and not bool(opened_vaults.get(room_key, false))
	var anchor_rect := _cell_rect(position)
	if has_floor_deck:
		anchor_rect = _deck_visual_rect(anchor_rect)
	elif has_unopened_vault and tile_size < ICON_MIN_VAULT_TILE:
		anchor_rect = _centered_square(anchor_rect, ICON_MIN_VAULT_TILE)
	if not is_seen or (not has_floor_deck and not has_unopened_vault):
		var best_dist := INF
		var matched := false
		for target in _deck_hover_targets:
			var target_rect: Rect2 = target.rect
			if not target_rect.has_point(point):
				continue
			var target_pos: Vector2i = target.position
			var target_key := "%d,%d" % [target_pos.x, target_pos.y]
			var target_has_deck := floor_deck_positions.has(target_pos)
			var target_has_vault := MapRules.room_type_at(map_data, target_pos) == "deckVault" \
				and not bool(opened_vaults.get(target_key, false))
			if not target_has_deck and not target_has_vault:
				continue
			var dist := point.distance_squared_to(target_rect.get_center())
			if dist < best_dist:
				best_dist = dist
				position = target_pos
				anchor_rect = target_rect
				matched = true
		if not matched:
			_clear_deck_vault_hover()
			return
	if _hovered_deck_vault_position == position:
		return
	_hovered_deck_vault_position = position
	var global_rect: Rect2 = get_global_transform_with_canvas() * anchor_rect
	deck_vault_preview_requested.emit(position, global_rect)


func _clear_deck_vault_hover() -> void:
	if _hovered_deck_vault_position == Vector2i(-1, -1):
		return
	_hovered_deck_vault_position = Vector2i(-1, -1)
	deck_vault_preview_clear_requested.emit()
