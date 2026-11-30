extends Control
class_name PortMapView

const MapRules = preload("res://scripts/map_rules.gd")
const MapGateRules = preload("res://scripts/map_gate_rules.gd")
const NonmodalRules = preload("res://scripts/nonmodal_terrain_rules.gd")
const StickerServices = preload("res://scripts/sticker_services.gd")
const CurrencyGlyphArt = preload("res://scripts/currency_glyph_art.gd")
const TileAppearance = preload("res://scripts/map_tile_appearance.gd")
const VoidTileArt = preload("res://scripts/void_tile_art.gd")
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
const MAP_WHEEL_ZOOM_SENSITIVITY := 2.2
const ICON_MIN_TERRAIN_SIZE := 44.0 # 44 * 0.72 = ~31.7px visible art (balanced with sticker/deck/enemy)
const ICON_MIN_TINKERER_STICKER_SIZE := 32.0
const TINKERER_BACKING_MIN_TILE_SIZE := 46.0
const ICON_MIN_VAULT_TILE := 42.0
const ICON_MIN_DECK_SIZE := 35.0
const ICON_MIN_ENEMY_SIZE := 34.0
const ICON_MIN_ENEMY_GROUP_SIZE := 28.0
const ICON_MIN_PLAYER_SIZE := 40.0
const ENEMY_BADGE_MIN_TILE_SIZE := 34.0
const SIMPLE_CARD_TILE_SIZE_THRESHOLD := 44.0
const ICON_OVERFLOW_BACKDROP_ENABLED := false
const TIME_ROOM_RED_PARADOX_ENABLED := false
const COSMOS_MODE_DRIFT := 0
const COSMOS_MODE_SAWTOOTH := 1
const COSMOS_MODE_PENDULUM := 2

# Opposite wall-mask bits when walking from an open (walkable/chasm) cell to its 8 rock neighbors.
const OPEN_TO_ROCK_OFFSETS: Array[Vector2i] = [
	Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0),
	Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1),
]
const OPEN_TO_ROCK_BITS: Array[int] = [1, 2, 4, 8, 16, 32, 64, 128]
const WALL_DIRS_8: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	Vector2i(-1, 0), Vector2i(1, 0),
	Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]

signal tile_pressed(position: Vector2i)
signal floor_items_pressed
signal camera_changed(center: Vector2, zoom: float)
signal ping_clear_requested
signal deck_vault_preview_requested(position: Vector2i, anchor_global_rect: Rect2)
signal deck_vault_preview_clear_requested
signal floor_card_hover_requested(anchor_global_rect: Rect2, card: Dictionary)
signal floor_card_hover_clear_requested
signal gate_hover_requested(anchor_global_rect: Rect2, gate: Dictionary)
signal gate_hover_clear_requested

const VAULT_COLOR := DeckIconArt.DECK_COLOR

var map_data: Dictionary = {}
var debug_mode := false
var floor_card_positions: Dictionary = {}
var floor_deck_positions: Dictionary = {}
var floor_deck_unpicked_positions: Dictionary = {}
var floor_consumable_positions: Dictionary = {}
var player_position := Vector2i.ZERO
var player_avatar := "human"
var time_paradox_active := false
# Persisted across MapView rebuilds (e.g. picking up the future deck in Time Room) so the cosmic background never resets/snaps.
static var _cosmos_base_time := 0.0
static var _cosmos_time := 0.0
static var _cosmos_paradox_blend := 0.0
static var _cosmos_paradox_weight := 0.0
static var _cosmos_speed_cur := 1.0
static var _cosmos_speed_target := 1.0
static var _cosmos_speed_ease := 4.0
static var _cosmos_speed_timer := 0.0
static var _cosmos_jump_cooldown := -1.0
static var _cosmos_follow_up_jumps := 0
static var _cosmos_anomaly_mode := COSMOS_MODE_DRIFT
static var _cosmos_anomaly_cooldown := -1.0
static var _cosmos_loop_anchor := 0.0
static var _cosmos_loop_elapsed := 0.0
static var _cosmos_loop_duration := 0.0
static var _cosmos_loop_span := 3.0
static var _cosmos_loop_rate := 3.0
static var _cosmos_loop_amp := 3.0
static var _cosmos_loop_omega := 3.0
static var _cosmos_loop_dir := 1.0
static var _cosmos_was_paradox := false
static var _cosmos_rng: RandomNumberGenerator = null
static var _cosmos_initialized := false
var defeated_enemies: Array = []
var ping_position := Vector2i(-1, -1)
var ping_label := ""
var camera_center := Vector2(106.5, 0.5)
var tile_size := MAP_TILE_SIZE_DEFAULT
var gold_popup_text := ""
var gold_popup_amount := 0
var gold_popup_remaining := 0.0
var misfire_popup_remaining := 0.0
const MISFIRE_POPUP_DURATION := 0.95
var ping_flash_time := 0.0
var _mouse_down := false
var _dragged := false
var _press_position := Vector2.ZERO
var _screen_touches: Dictionary = {}
var _ignore_touch_mouse_release := false
var _last_ping_arrow_click_msec := 0
var _hovered_deck_vault_position := Vector2i(-1, -1)
var _hovered_floor_card_position := Vector2i(-1, -1)
var _hovered_gate_position := Vector2i(-1, -1)
var _hovered_nonmodal_tile := Vector2i(-1, -1)
var _cursor_local_pos := Vector2(-1.0, -1.0)
var _cursor_hint_kind := ""
var _cursor_hint_tile := Vector2i(-1, -1)
var nonmodal_evals: Dictionary = {}
var _nonmodal_lit_slots: Dictionary = {}
var _nonmodal_preview_cards: Dictionary = {}
var _transmuter_live_previews: Dictionary = {}
var _transmuter_preview_elapsed := 0.0
var _transmuter_rng: RandomNumberGenerator = null
var _nonmodal_anim_time := 0.0
var _nonmodal_flash_remaining := 0.0
var _nonmodal_flash_positions: Array[Vector2i] = []
var _lit_altar_draws: Array[Dictionary] = []
var _preview_card_draws: Array[Dictionary] = []
var _preview_card_layer: Node2D
static var _price_badge_font: Font = null
static var _enemy_name_cache: Dictionary = {}
static var _enemy_tile_cache: Dictionary = {}
var _enemy_sprite_draws: Array[Dictionary] = []
var _enemy_backdrop_draws: Array[Dictionary] = []
var _enemy_badge_draws: Array[Dictionary] = []
var _enemy_floor_draws: Array[Dictionary] = []
var _vault_icon_draws: Array[Dictionary] = []
var _terrain_icon_draws: Array[Dictionary] = []
var _tinkerer_icon_draws: Array[Dictionary] = []
var _gate_icon_draws: Array[Dictionary] = []
var _gold_pile_draws: Array[Dictionary] = []
var _gold_sprite_layer: Node2D
var _gold_bake_viewport: SubViewport
var _deck_backdrop_draws: Array[Dictionary] = []
var _deck_hover_targets: Array[Dictionary] = []
var _player_sprite_draw: Dictionary = {}
var _terrain_sprite_layer: Node2D
var _enemy_sprite_layer: Node2D
var _future_vault_layer: Node2D
var _void_tile_layer: Node2D
var _void_tile_draws: Array[Dictionary] = []
var _void_draw_bg := true
var _world_terrain_root: Node2D
var _region_terrain_nodes: Array[Node2D] = []
var _region_built_sigs: Array = []
var _enemy_floor_layer: Node2D
var _chasm_star_layer: Node2D
var _chasm_star_tiles: Array[Dictionary] = []
var _chasm_star_time := 0.0
var _fog_shroud_layer: Node2D
var _fog_built_sig: Array = []
var _deck_icon_draws: Array[Rect2] = []
var _blue_deck_icon_draws: Array[Rect2] = []
var _unpicked_deck_bracket_draws: Array[Rect2] = []
var _deck_icon_layer: Node2D
var _overlay_layer: Node2D
var _time_room_cosmos_layer: ColorRect
var _time_room_cosmos_material: ShaderMaterial
var _enemy_state_font: Font
var _enemy_name_font: Font
var _motion: RefCounted
var _camera_duration_ms := 0.0
var _debug_terrain_layer: Node2D
var _normal_terrain_rev := 0
var _last_cfg_player := Vector2i(-99999, -99999)
var _last_cfg_seen_size := -1
var _last_cfg_visible_size := -1
var _last_cfg_debug := false
var _last_cfg_seed := -1
var _region_normal_dirty: Array[bool] = []
static var _debug_terrain_bytes: PackedByteArray
static var _debug_terrain_image: Image
static var _debug_terrain_texture: ImageTexture
static var _debug_terrain_seed := -1
static var _debug_terrain_regions_mask := 0
static var _debug_terrain_vault_count := -1
static var _topo_cache_sig: Array = []
static var _topo_bucketed_walkable: Array = []
static var _topo_bucketed_chasms: Array = []
static var _topo_region_built: Array = []
static var _topo_open_grid: PackedByteArray
var _debug_fast_draw_active := false
var _debug_fast_viewport := Rect2i()
var _debug_fast_enemy_positions: Array[Vector2i] = []


func _ready() -> void:
	mouse_exited.connect(_clear_deck_vault_hover)
	_enemy_state_font = _web_map_font(900)
	_enemy_name_font = _web_map_font(700)
	_time_room_cosmos_material = ShaderMaterial.new()
	_time_room_cosmos_material.shader = TIME_ROOM_COSMOS_SHADER
	_time_room_cosmos_material.set_shader_parameter("camera_center", camera_center)
	_time_room_cosmos_material.set_shader_parameter("tile_size", tile_size)
	var init_vp := size if (size.x > 1.0 and size.y > 1.0) else get_viewport_rect().size
	_time_room_cosmos_material.set_shader_parameter("viewport_size", init_vp)
	_time_room_cosmos_material.set_shader_parameter("room_origin", Vector2(MapRules.TIME_ROOM_ORIGIN))
	_time_room_cosmos_material.set_shader_parameter("cosmos_time", _cosmos_time)
	_time_room_cosmos_material.set_shader_parameter("paradox_blend", _cosmos_paradox_blend)
	_time_room_cosmos_layer = ColorRect.new()
	_time_room_cosmos_layer.name = "TimeRoomCosmosBackground"
	_time_room_cosmos_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_time_room_cosmos_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time_room_cosmos_layer.show_behind_parent = true
	_time_room_cosmos_layer.material = _time_room_cosmos_material
	_time_room_cosmos_layer.visible = not map_data.is_empty() and MapRules.is_time_room_map(map_data)
	add_child(_time_room_cosmos_layer)
	_void_tile_layer = Node2D.new()
	_void_tile_layer.name = "VoidTileLayer"
	_void_tile_layer.show_behind_parent = true
	_void_tile_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_void_tile_layer.draw.connect(_draw_void_tiles)
	add_child(_void_tile_layer)
	_world_terrain_root = Node2D.new()
	_world_terrain_root.name = "WorldTerrainRoot"
	_world_terrain_root.show_behind_parent = true
	_world_terrain_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_world_terrain_root)
	_region_terrain_nodes.clear()
	_region_built_sigs.clear()
	_region_normal_dirty.clear()
	for r in range(MapRules.REGION_COUNT):
		var rnode := Node2D.new()
		rnode.name = "RegionTerrain_%d" % r
		rnode.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rnode.visible = false
		rnode.draw.connect(_draw_region_terrain.bind(r))
		_world_terrain_root.add_child(rnode)
		_region_terrain_nodes.append(rnode)
		_region_built_sigs.append([])
		_region_normal_dirty.append(true)
	_enemy_floor_layer = Node2D.new()
	_enemy_floor_layer.name = "EnemyFloorLayer"
	_enemy_floor_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_enemy_floor_layer.draw.connect(_draw_enemy_floors)
	_world_terrain_root.add_child(_enemy_floor_layer)
	_chasm_star_layer = Node2D.new()
	_chasm_star_layer.name = "ChasmStarLayer"
	_chasm_star_layer.show_behind_parent = true
	_chasm_star_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_chasm_star_layer.draw.connect(_draw_chasm_stars)
	add_child(_chasm_star_layer)
	_gold_sprite_layer = Node2D.new()
	_gold_sprite_layer.name = "GoldPileLayer"
	_gold_sprite_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_gold_sprite_layer.draw.connect(_draw_gold_sprites)
	add_child(_gold_sprite_layer)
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
	_preview_card_layer = Node2D.new()
	_preview_card_layer.name = "MapPreviewCards"
	_preview_card_layer.draw.connect(_draw_preview_cards)
	add_child(_preview_card_layer)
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
	_fog_shroud_layer = Node2D.new()
	_fog_shroud_layer.name = "FogShroudLayer"
	_fog_shroud_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_fog_shroud_layer.draw.connect(_draw_fog_shroud)
	add_child(_fog_shroud_layer)
	# Revealed landmark icons must remain legible above unexplored-edge feathering.
	_terrain_sprite_layer = Node2D.new()
	_terrain_sprite_layer.name = "TerrainAndPlayerIcons"
	_terrain_sprite_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_terrain_sprite_layer.draw.connect(_draw_terrain_sprites)
	add_child(_terrain_sprite_layer)
	_overlay_layer = Node2D.new()
	_overlay_layer.name = "MapOverlayMarkers"
	_overlay_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_overlay_layer.draw.connect(_draw_overlay_markers)
	add_child(_overlay_layer)
	_ensure_gold_pile_atlas_baked()


func _ensure_gold_pile_atlas_baked() -> void:
	if TileAppearance.has_gold_pile_atlas() or DisplayServer.get_name() == "headless":
		return
	var ss := TileAppearance.GOLD_ATLAS_TILE_PX * 2 # 2x supersampled (256px/tier) -> crisp downsampled 128px mipmapped atlas
	var sv := SubViewport.new()
	sv.name = "GoldPileBakeViewport"
	sv.size = Vector2i(ss * 5, ss)
	sv.transparent_bg = true
	sv.disable_3d = true
	sv.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var canvas := Node2D.new()
	canvas.draw.connect(func() -> void:
		for tier in range(5):
			TileAppearance.draw_gold_pile_vector(canvas, Rect2(float(tier * ss), 0.0, float(ss), float(ss)), tier)
	)
	sv.add_child(canvas)
	canvas.queue_redraw()
	add_child(sv)
	_gold_bake_viewport = sv
	call_deferred("_finish_gold_pile_atlas_bake")


func _finish_gold_pile_atlas_bake() -> void:
	if not is_instance_valid(_gold_bake_viewport):
		return
	await RenderingServer.frame_post_draw
	if not is_instance_valid(_gold_bake_viewport):
		return
	await RenderingServer.frame_post_draw
	if not is_instance_valid(_gold_bake_viewport):
		return
	var tex := _gold_bake_viewport.get_texture()
	if tex != null:
		var img := tex.get_image()
		if img != null and not img.is_empty():
			var used := img.get_used_rect()
			if used.size.x > 0 and used.size.y > 0:
				var out_px := TileAppearance.GOLD_ATLAS_TILE_PX
				img.resize(out_px * 5, out_px, Image.INTERPOLATE_LANCZOS)
				img.generate_mipmaps()
				TileAppearance.set_gold_pile_atlas(ImageTexture.create_from_image(img))
				if is_instance_valid(_gold_sprite_layer):
					_gold_sprite_layer.queue_redraw()
	_gold_bake_viewport.queue_free()
	_gold_bake_viewport = null


func _draw_gold_sprites() -> void:
	for item in _gold_pile_draws:
		TileAppearance.draw_gold_pile(_gold_sprite_layer, item["rect"], int(item["amount"]))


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
	var old_player := _last_cfg_player
	_motion = motion
	_camera_duration_ms = maxf(camera_duration_ms, 0.0)
	map_data = data
	player_position = player
	defeated_enemies = defeated.duplicate()
	ping_position = ping
	ping_label = ping_text
	floor_card_positions.clear()
	floor_deck_positions.clear()
	floor_deck_unpicked_positions.clear()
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
		if not bool(drop.get("player_dropped", false)):
			floor_deck_unpicked_positions[deck_pos] = true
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
		_cosmos_paradox_weight = 1.0 if time_paradox_active else 0.0
		_cosmos_was_paradox = time_paradox_active
		_cosmos_initialized = true
	# Mark only affected regions dirty for normal-mode visibility updates (never on zoom/pan!).
	var cur_seed := int(map_data.get("seed", 0))
	var seen_sz := (map_data.get("seen", {}) as Dictionary).size()
	var vis_sz := (map_data.get("visible_now", {}) as Dictionary).size()
	if cur_seed != _last_cfg_seed or debug_mode != _last_cfg_debug:
		_normal_terrain_rev += 1
		for r in range(_region_normal_dirty.size()):
			_region_normal_dirty[r] = true
		_fog_built_sig = []
	elif not debug_mode and (player != old_player or seen_sz != _last_cfg_seen_size or vis_sz != _last_cfg_visible_size):
		_normal_terrain_rev += 1
		var old_reg := MapRules.region_index_at(old_player)
		var new_reg := MapRules.region_index_at(player)
		if old_reg < 0 or new_reg < 0 or seen_sz != _last_cfg_seen_size:
			for r in range(_region_normal_dirty.size()):
				if r == old_reg or r == new_reg or abs(r - new_reg) <= 1 or old_reg < 0:
					_region_normal_dirty[r] = true
		else:
			if old_reg >= 0 and old_reg < _region_normal_dirty.size():
				_region_normal_dirty[old_reg] = true
			if new_reg >= 0 and new_reg < _region_normal_dirty.size():
				_region_normal_dirty[new_reg] = true
	_last_cfg_seed = cur_seed
	_last_cfg_debug = debug_mode
	_last_cfg_player = player
	_last_cfg_seen_size = seen_sz
	_last_cfg_visible_size = vis_sz
	var in_time_room := not map_data.is_empty() and MapRules.is_time_room_map(map_data)
	set_process(in_time_room or gold_popup_remaining > 0.0 or misfire_popup_remaining > 0.0 or _has_ping() or _motion_is_animating())
	queue_redraw()
	call_deferred("_focus_player_if_needed")


func show_gold_popup(amount: int) -> void:
	if amount <= 0:
		return
	gold_popup_amount = amount
	gold_popup_text = "+%d" % amount
	gold_popup_remaining = 1.25
	set_process(true)
	queue_redraw()


func show_misfire_question_popup() -> void:
	misfire_popup_remaining = MISFIRE_POPUP_DURATION
	set_process(true)
	if is_instance_valid(_overlay_layer):
		_overlay_layer.queue_redraw()
	queue_redraw()


func set_nonmodal_evals(evals: Dictionary) -> void:
	nonmodal_evals = evals
	_nonmodal_lit_slots.clear()
	_nonmodal_preview_cards.clear()
	var active_transmuters: Dictionary = {}
	var has_anim := false
	for raw_tpos in evals.keys():
		var tpos: Vector2i = raw_tpos
		var ev: Dictionary = evals[raw_tpos]
		if bool(ev.get("slots_ok", false)) or bool(ev.get("ready", false)):
			has_anim = true
		var lit_map: Dictionary = ev.get("slot_lit", {})
		for raw_sp in lit_map.keys():
			if bool(lit_map[raw_sp]):
				_nonmodal_lit_slots[raw_sp] = true
		var prev_map: Dictionary = ev.get("slot_preview_cards", {})
		for raw_sp in prev_map.keys():
			_nonmodal_preview_cards[raw_sp] = prev_map[raw_sp]
		var tsrc: Dictionary = ev.get("transmuter_source", {})
		if not tsrc.is_empty():
			active_transmuters[tpos] = tsrc
			has_anim = true
			if not _transmuter_live_previews.has(tpos) \
					or int((_transmuter_live_previews[tpos] as Dictionary).get("_src_id", -999)) != int(tsrc.get("id", -1)):
				if _transmuter_rng == null:
					_transmuter_rng = RandomNumberGenerator.new()
					_transmuter_rng.randomize()
				var rolled := StickerServices.create_transmuter_preview(tsrc, _transmuter_rng)
				if not rolled.is_empty():
					rolled["_src_id"] = int(tsrc.get("id", -1))
					_transmuter_live_previews[tpos] = rolled
	for raw_old in _transmuter_live_previews.keys().duplicate():
		if not active_transmuters.has(raw_old):
			_transmuter_live_previews.erase(raw_old)
	if has_anim or not _nonmodal_preview_cards.is_empty() or _nonmodal_flash_remaining > 0.0:
		set_process(true)
	queue_redraw()


func trigger_nonmodal_flash(positions: Array) -> void:
	_nonmodal_flash_positions.clear()
	for raw_p in positions:
		if raw_p is Vector2i:
			_nonmodal_flash_positions.append(raw_p as Vector2i)
	if not _nonmodal_flash_positions.is_empty():
		_nonmodal_flash_remaining = 0.42
		set_process(true)
		queue_redraw()


func set_ping(position: Vector2i, label: String) -> void:
	ping_position = position
	ping_label = label
	ping_flash_time = 0.0
	_last_ping_arrow_click_msec = 0
	set_process(gold_popup_remaining > 0.0 or misfire_popup_remaining > 0.0 or _has_ping() or _motion_is_animating())
	queue_redraw()


func _draw() -> void:
	_vault_icon_draws.clear()
	if is_instance_valid(_future_vault_layer):
		_future_vault_layer.queue_redraw()
	_terrain_icon_draws.clear()
	_tinkerer_icon_draws.clear()
	_gate_icon_draws.clear()
	_gold_pile_draws.clear()
	_deck_backdrop_draws.clear()
	_deck_hover_targets.clear()
	if is_instance_valid(_terrain_sprite_layer):
		_terrain_sprite_layer.queue_redraw()
	if is_instance_valid(_gold_sprite_layer):
		_gold_sprite_layer.queue_redraw()
	_deck_icon_draws.clear()
	_blue_deck_icon_draws.clear()
	_unpicked_deck_bracket_draws.clear()
	if is_instance_valid(_deck_icon_layer):
		_deck_icon_layer.queue_redraw()
	_enemy_sprite_draws.clear()
	_enemy_backdrop_draws.clear()
	_enemy_badge_draws.clear()
	_enemy_floor_draws.clear()
	_player_sprite_draw.clear()
	if is_instance_valid(_enemy_sprite_layer):
		_enemy_sprite_layer.queue_redraw()
	if is_instance_valid(_enemy_floor_layer):
		_enemy_floor_layer.queue_redraw()
	if is_instance_valid(_overlay_layer):
		_overlay_layer.queue_redraw()
	_debug_fast_draw_active = false
	_debug_fast_enemy_positions.clear()
	if is_instance_valid(_debug_terrain_layer):
		_debug_terrain_layer.queue_redraw()
	_void_tile_draws.clear()
	_chasm_star_tiles.clear()
	var in_time_room := not map_data.is_empty() and MapRules.is_time_room_map(map_data)
	_void_draw_bg = not in_time_room
	if is_instance_valid(_void_tile_layer):
		_void_tile_layer.queue_redraw()
	if is_instance_valid(_chasm_star_layer):
		_chasm_star_layer.queue_redraw()
	if is_instance_valid(_time_room_cosmos_layer):
		_time_room_cosmos_layer.visible = in_time_room
		if in_time_room and _time_room_cosmos_material != null:
			var vp_size := size if (size.x > 1.0 and size.y > 1.0) else get_viewport_rect().size
			_time_room_cosmos_material.set_shader_parameter("camera_center", camera_center)
			_time_room_cosmos_material.set_shader_parameter("tile_size", tile_size)
			_time_room_cosmos_material.set_shader_parameter("viewport_size", vp_size)
			_time_room_cosmos_material.set_shader_parameter("room_origin", Vector2(MapRules.TIME_ROOM_ORIGIN))
			_time_room_cosmos_material.set_shader_parameter("cosmos_time", _cosmos_time)
			_time_room_cosmos_material.set_shader_parameter("paradox_blend", _cosmos_paradox_blend)
	if map_data.is_empty() or tile_size <= 0.0:
		if is_instance_valid(_world_terrain_root):
			_world_terrain_root.visible = false
		if is_instance_valid(_fog_shroud_layer):
			_fog_shroud_layer.visible = false
		return
	var half_tiles := size / (2.0 * tile_size)
	var icon_pad := maxi(1, ceili(24.0 / tile_size))
	var first_x := floori(camera_center.x - half_tiles.x) - icon_pad
	var last_x := ceili(camera_center.x + half_tiles.x) + icon_pad
	var first_y := floori(camera_center.y - half_tiles.y) - icon_pad
	var last_y := ceili(camera_center.y + half_tiles.y) + icon_pad
	if in_time_room:
		if is_instance_valid(_world_terrain_root):
			_world_terrain_root.visible = false
		if is_instance_valid(_fog_shroud_layer):
			_fog_shroud_layer.visible = false
		_draw_time_room_void_grid(first_x, last_x, first_y, last_y)
		_draw_time_room_contents(first_x, last_x, first_y, last_y)
		return
	if debug_mode and tile_size < DEBUG_FAST_TILE_SIZE_THRESHOLD:
		if is_instance_valid(_world_terrain_root):
			_world_terrain_root.visible = false
		if is_instance_valid(_fog_shroud_layer):
			_fog_shroud_layer.visible = false
		if is_instance_valid(_chasm_star_layer):
			_chasm_star_layer.visible = false
		_ensure_debug_terrain_texture()
		_debug_fast_draw_active = true
		_debug_fast_viewport = Rect2i(first_x, first_y, last_x - first_x + 1, last_y - first_y + 1)
		_populate_debug_fast_icons(first_x, last_x, first_y, last_y)
		return

	# Sync world-space terrain transform (ZERO terrain redraw on zoom, pan, or debug teleport!).
	var world_origin := size * 0.5 - camera_center * tile_size
	var world_scale := Vector2.ONE * (tile_size / float(VoidTileArt.TILE_PX))
	if is_instance_valid(_world_terrain_root):
		_world_terrain_root.visible = true
		_world_terrain_root.position = world_origin
		_world_terrain_root.scale = world_scale

	_sync_region_terrain_chunks(first_y, last_y)

	# Sync world-space blurry fog shroud layer (normal gameplay only; rebuilds only when seen changes).
	if is_instance_valid(_fog_shroud_layer):
		if debug_mode:
			_fog_shroud_layer.visible = false
		else:
			_fog_shroud_layer.visible = true
			_fog_shroud_layer.position = world_origin
			_fog_shroud_layer.scale = world_scale
			var fog_sig := [int(map_data.get("seed", 0)), (map_data.get("seen", {}) as Dictionary).size(), _topology_map_sig_hash()]
			if _fog_built_sig != fog_sig:
				_fog_built_sig = fog_sig
				_fog_shroud_layer.queue_redraw()

	# Populate sparse dynamic entities (O(visible entities), NEVER scanning thousands of empty grid cells!).
	var seen: Dictionary = map_data.get("seen", {})
	var visible_now: Dictionary = map_data.get("visible_now", {})
	var walkable_cells: Dictionary = map_data.get("walkable", {})
	var chasm_cells: Dictionary = map_data.get("chasms", {})
	var choice_altars: Dictionary = map_data.get("choice_altar_tiles", {})
	var visible_enemy_cells: Dictionary = {}
	var remembered_enemy_cells: Dictionary = {}
	var defeated_set: Dictionary = {}
	for dp in defeated_enemies:
		defeated_set[dp] = true

	var enemy_positions: Array = map_data.get("enemy_positions", [])
	var enemy_states: Array = map_data.get("enemy_states", [])
	for enemy_index in range(enemy_positions.size()):
		var enemy_position: Vector2i = enemy_positions[enemy_index]
		if enemy_position.x < first_x or enemy_position.x > last_x or enemy_position.y < first_y or enemy_position.y > last_y:
			continue
		var is_defeated: bool = defeated_set.has(enemy_position)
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
			if remembered_position.x < first_x or remembered_position.x > last_x \
				or remembered_position.y < first_y or remembered_position.y > last_y:
				continue
			if seen.has(remembered_position) and not visible_now.has(remembered_position) and not defeated_set.has(remembered_position):
				var enemy_index := int(enemy_id)
				var enemy_state: Dictionary = enemy_memory_states.get(enemy_id, {})
				if enemy_index >= 0 and enemy_index < enemy_states.size():
					enemy_state = enemy_state.duplicate(true)
					enemy_state["encounter_index"] = int(enemy_states[enemy_index].get("encounter_index", 0))
					remembered_enemy_cells[remembered_position] = enemy_state

	# Dynamic crimson enemy floor slabs (+ wall shadows over them) for visible/remembered enemies & bosses.
	for ep_raw in visible_enemy_cells.keys():
		var ep: Vector2i = ep_raw
		_queue_enemy_floor_slab(ep, true, walkable_cells, chasm_cells, choice_altars)
	for ep_raw in remembered_enemy_cells.keys():
		var ep: Vector2i = ep_raw
		if not visible_enemy_cells.has(ep):
			_queue_enemy_floor_slab(ep, false, walkable_cells, chasm_cells, choice_altars)

	# Sparse safe-area padlocks (max 8 regions * 9 tiles = 72 checks total!).
	if tile_size >= 14.0:
		var player_in_safe_area := MapRules.is_safe_area_tile(map_data, player_position)
		var player_region := MapRules.region_index_at(player_position)
		var safe_entries: Dictionary = map_data.get("safe_area_entries", {})
		for reg_key in safe_entries.keys():
			var reg_idx := int(reg_key)
			var entry: Vector2i = safe_entries[reg_key]
			if entry.x + 3 < first_x or entry.x + 1 > last_x or entry.y + 1 < first_y or entry.y - 1 > last_y:
				continue
			var safe_area_active := player_in_safe_area and reg_idx == player_region
			for dy in range(-1, 2):
				for dx in range(1, 4):
					var sp := Vector2i(entry.x + dx, entry.y + dy)
					if not walkable_cells.has(sp):
						continue
					if not debug_mode and not seen.has(sp):
						continue
					var rt := MapRules.room_type_at(map_data, sp)
					if TileAppearance.ROOM_TEXTURES.has(rt):
						continue
					var cell_vis := true if debug_mode else visible_now.has(sp)
					var lock_col := Color("#dba534") if safe_area_active \
						else Color("#8c877c") if cell_vis \
						else Color("#4e4b45")
					TileAppearance.draw_safe_area_padlock(self, _cell_rect(sp), lock_col)

	# Sparse room features (terrain icons, tinkerer workshops, room badges, boss slabs — ~322 entries total!).
	var room_types: Dictionary = map_data.get("room_types", {})
	for raw_pos in room_types.keys():
		if not (raw_pos is Vector2i):
			continue
		var pos: Vector2i = raw_pos
		if pos.x < first_x or pos.x > last_x or pos.y < first_y or pos.y > last_y:
			continue
		if not debug_mode and not seen.has(pos):
			continue
		if not walkable_cells.has(pos):
			continue
		var rt := MapRules.room_type_at(map_data, pos)
		if rt == "void" or rt == "empty":
			continue
		var cell_vis := true if debug_mode else visible_now.has(pos)
		if rt == "boss" and not visible_enemy_cells.has(pos) and not remembered_enemy_cells.has(pos):
			_queue_enemy_floor_slab(pos, cell_vis, walkable_cells, chasm_cells, choice_altars)
		if TileAppearance.ROOM_TEXTURES.has(rt):
			_terrain_icon_draws.append({
				"rect": _terrain_visual_rect(_snapped_cell_rect(pos)),
				"room_type": rt,
				"visible": cell_vis,
			})
		elif rt == "tinkerer":
			_tinkerer_icon_draws.append({
				"rect": _cell_rect(pos),
				"position": pos,
				"visible": cell_vis,
			})
		elif tile_size >= 38.0 and ROOM_BADGES.has(rt):
			_draw_room_badge(_cell_rect(pos), str(ROOM_BADGES[rt]))

	# Sparse closed gates.
	var gates: Dictionary = map_data.get("gates", {})
	for raw_gate_pos in gates.keys():
		if not (raw_gate_pos is Vector2i):
			continue
		var gate_pos: Vector2i = raw_gate_pos
		if gate_pos.x < first_x or gate_pos.x > last_x or gate_pos.y < first_y or gate_pos.y > last_y:
			continue
		if not debug_mode and not seen.has(gate_pos):
			continue
		if not MapRules.is_closed_gate_tile(map_data, gate_pos):
			continue
		var gate_vis := true if debug_mode else visible_now.has(gate_pos)
		_gate_icon_draws.append({
			"rect": _snapped_cell_rect(gate_pos),
			"visible": gate_vis,
		})

	# Player sprite.
	if player_position.x >= first_x and player_position.x <= last_x \
		and player_position.y >= first_y and player_position.y <= last_y:
		_player_sprite_draw = {
			"rect": _player_visual_rect(_cell_rect(player_position)),
			"texture": PlayerTileArt.texture_for(player_avatar),
		}

	# Queue S1 inner-groove channels on all visible non-modal altar slots (faint gray when unlit, warm gold when lit).
	_lit_altar_draws.clear()
	var service_slots: Dictionary = map_data.get("service_slot_tiles", {})
	for raw_sp in service_slots.keys():
		if not (raw_sp is Vector2i):
			continue
		var sp: Vector2i = raw_sp
		if sp.x < first_x or sp.x > last_x or sp.y < first_y or sp.y > last_y:
			continue
		if not debug_mode and not seen.has(sp):
			continue
		var tpos := NonmodalRules.terrain_for_tile(map_data, sp)
		if tpos.x < 0:
			continue
		var is_lit := _nonmodal_lit_slots.has(sp)
		var slot_vis := true if debug_mode else (visible_now.has(sp) or sp == player_position)
		_lit_altar_draws.append({
			"pos": sp,
			"lit": is_lit,
			"mod": Color.WHITE if slot_vis else Color(0.55, 0.56, 0.60, 1.0),
		})
	_preview_card_draws.clear()

	# Sparse floor cards, decks, consumables, and gold piles.
	var drawn_preview_slots: Dictionary = {}
	for raw_pos in floor_card_positions.keys():
		var pos: Vector2i = raw_pos
		if pos.x < first_x or pos.x > last_x or pos.y < first_y or pos.y > last_y:
			continue
		if not debug_mode and not seen.has(pos):
			continue
		if pos != player_position and (visible_enemy_cells.has(pos) or remembered_enemy_cells.has(pos)):
			continue
		var tpos := NonmodalRules.terrain_for_tile(map_data, pos)
		if tpos.x >= 0 and _transmuter_live_previews.has(tpos) and pos == tpos + Vector2i(0, 1):
			_preview_card_draws.append({"rect": _cell_rect(pos), "card": _transmuter_live_previews[tpos]})
			drawn_preview_slots[pos] = true
		elif _nonmodal_preview_cards.has(pos):
			_preview_card_draws.append({"rect": _cell_rect(pos), "card": _nonmodal_preview_cards[pos]})
			drawn_preview_slots[pos] = true
		else:
			_draw_card_drop(_cell_rect(pos), floor_card_positions[pos])

	# Result / extraction preview cards on currently empty altar slots (blinking via _preview_card_layer).
	for raw_sp in _nonmodal_preview_cards.keys():
		var sp: Vector2i = raw_sp
		if drawn_preview_slots.has(sp) or floor_card_positions.has(sp):
			continue
		if sp.x < first_x or sp.x > last_x or sp.y < first_y or sp.y > last_y:
			continue
		if not debug_mode and not seen.has(sp):
			continue
		_preview_card_draws.append({"rect": _cell_rect(sp), "card": _nonmodal_preview_cards[sp]})
	if is_instance_valid(_preview_card_layer):
		_preview_card_layer.queue_redraw()

	for raw_pos in floor_deck_positions.keys():
		var pos: Vector2i = raw_pos
		if pos.x < first_x or pos.x > last_x or pos.y < first_y or pos.y > last_y:
			continue
		if not debug_mode and not seen.has(pos):
			continue
		_draw_deck_drop_symbol(_cell_rect(pos), pos, bool(floor_deck_positions.get(pos, false)))

	for raw_pos in floor_consumable_positions.keys():
		var pos: Vector2i = raw_pos
		if pos.x < first_x or pos.x > last_x or pos.y < first_y or pos.y > last_y:
			continue
		if not debug_mode and not seen.has(pos):
			continue
		_draw_consumable_drop(_cell_rect(pos), floor_consumable_positions.get(pos, {}))

	var gold_piles: Dictionary = map_data.get("gold_piles", {})
	for raw_pos in gold_piles.keys():
		var pos: Vector2i = raw_pos
		if pos.x < first_x or pos.x > last_x or pos.y < first_y or pos.y > last_y:
			continue
		var gold_amount := int(gold_piles[raw_pos])
		if gold_amount <= 0:
			continue
		if not debug_mode and not seen.has(pos):
			continue
		var rect := _cell_rect(pos)
		var has_primary_item := floor_card_positions.has(pos) \
			or floor_deck_positions.has(pos) or floor_consumable_positions.has(pos)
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
		_gold_pile_draws.append({"rect": gold_art_rect, "amount": gold_amount})

	_draw_enemy_overlays(visible_enemy_cells, remembered_enemy_cells)

	# Populate live chasm stars ONLY from visible regions' sparse chasm lists (separate layer -> zero terrain redraw!).
	var star_min_tile := 24.0 if debug_mode else 20.0
	if tile_size >= star_min_tile:
		_populate_chasm_stars(first_x, last_x, first_y, last_y, seen, visible_now)
	if is_instance_valid(_chasm_star_layer):
		_chasm_star_layer.visible = not _chasm_star_tiles.is_empty()
	if not _chasm_star_tiles.is_empty():
		set_process(true)


func _queue_enemy_floor_slab(pos: Vector2i, cell_vis: bool, walkable_cells: Dictionary,
	chasm_cells: Dictionary, choice_altars: Dictionary) -> void:
	if choice_altars.has(pos) or MapRules.is_safe_area_tile(map_data, pos):
		return
	var reg := MapRules.region_index_at(pos)
	var wall_mask := 0
	var p_n := pos + Vector2i(0, -1)
	var p_e := pos + Vector2i(1, 0)
	var p_s := pos + Vector2i(0, 1)
	var p_w := pos + Vector2i(-1, 0)
	if not walkable_cells.has(p_n) and not chasm_cells.has(p_n):
		wall_mask |= 1
	elif MapRules.is_safe_area_tile(map_data, p_n):
		wall_mask |= 16
	if not walkable_cells.has(p_e) and not chasm_cells.has(p_e):
		wall_mask |= 2
	elif MapRules.is_safe_area_tile(map_data, p_e):
		wall_mask |= 32
	if not walkable_cells.has(p_s) and not chasm_cells.has(p_s):
		wall_mask |= 4
	elif MapRules.is_safe_area_tile(map_data, p_s):
		wall_mask |= 64
	if not walkable_cells.has(p_w) and not chasm_cells.has(p_w):
		wall_mask |= 8
	elif MapRules.is_safe_area_tile(map_data, p_w):
		wall_mask |= 128
	var mod := Color.WHITE if (cell_vis or pos == player_position) else Color(0.46, 0.47, 0.50, 1.0)
	_enemy_floor_draws.append({"pos": pos, "reg": reg, "wall_mask": wall_mask, "mod": mod})


func _draw_enemy_floors() -> void:
	var tile_px := float(VoidTileArt.TILE_PX)
	if not _lit_altar_draws.is_empty():
		var lit_tex := VoidTileArt.get_service_groove_texture(true)
		var unlit_tex := VoidTileArt.get_service_groove_texture(false)
		for item in _lit_altar_draws:
			var pos: Vector2i = item["pos"]
			var mod: Color = item["mod"]
			var tex := lit_tex if bool(item.get("lit", false)) else unlit_tex
			var dst := Rect2(float(pos.x) * tile_px, float(pos.y) * tile_px, tile_px, tile_px)
			_enemy_floor_layer.draw_texture_rect(tex, dst, false, mod)
	if _enemy_floor_draws.is_empty():
		return
	var slab_src := VoidTileArt.get_special_atlas_rect(0, "enemy_tile")
	var slab_tex := VoidTileArt.flush_region_atlas(0)
	for item in _enemy_floor_draws:
		var pos: Vector2i = item["pos"]
		var mod: Color = item["mod"]
		var dst := Rect2(float(pos.x) * tile_px, float(pos.y) * tile_px, tile_px, tile_px)
		_enemy_floor_layer.draw_texture_rect_region(slab_tex, dst, slab_src, mod)
		var wall_mask: int = int(item["wall_mask"])
		if wall_mask != 0:
			var reg: int = int(item["reg"])
			var sh_src := VoidTileArt.get_floor_shadow_atlas_rect(reg, wall_mask)
			if sh_src.size.x > 0.0:
				var sh_tex := VoidTileArt.flush_region_atlas(reg)
				_enemy_floor_layer.draw_texture_rect_region(sh_tex, dst, sh_src, mod)


func _topology_map_sig_hash() -> int:
	var walkable: Dictionary = map_data.get("walkable", {})
	var chasms: Dictionary = map_data.get("chasms", {})
	var gen_regions: Dictionary = map_data.get("generated_regions", {})
	var mask := 0
	for r in range(MapRules.REGION_COUNT):
		if gen_regions.is_empty() or bool(gen_regions.get(r, false)):
			mask |= (1 << r)
	return (walkable.size() * 73856093) ^ (chasms.size() * 19349663) ^ (mask * 83492791)


func _ensure_topology_buckets() -> void:
	var cur_seed := int(map_data.get("seed", 0))
	var walkable: Dictionary = map_data.get("walkable", {})
	var chasms: Dictionary = map_data.get("chasms", {})
	var gen_regions: Dictionary = map_data.get("generated_regions", {})
	var safe_count := (map_data.get("safe_area_entries", {}) as Dictionary).size()
	var mask := 0
	for r in range(MapRules.REGION_COUNT):
		if gen_regions.is_empty() or bool(gen_regions.get(r, false)):
			mask |= (1 << r)
	var sig := [cur_seed, walkable.size(), chasms.size(), mask, safe_count]
	if _topo_cache_sig == sig:
		return
	_topo_cache_sig = sig
	_topo_bucketed_walkable = []
	_topo_bucketed_chasms = []
	_topo_region_built = []
	for _r in range(MapRules.REGION_COUNT):
		var w_arr: Array[Vector2i] = []
		var c_arr: Array[Vector2i] = []
		_topo_bucketed_walkable.append(w_arr)
		_topo_bucketed_chasms.append(c_arr)
		_topo_region_built.append(null)
	var width := MapRules.WIDTH
	var barrier_h := MapRules.ROCK_BARRIER_HEIGHT
	var total_h := MapRules.HEIGHT + barrier_h
	var stride := MapRules.REGION_STRIDE
	var reg_h := MapRules.REGION_HEIGHT
	var map_h := MapRules.HEIGHT
	_topo_open_grid = PackedByteArray()
	_topo_open_grid.resize(width * total_h)
	for raw_pos in walkable.keys():
		var pos: Vector2i = raw_pos
		var py := pos.y
		var px := pos.x
		var iy := py + barrier_h
		if px >= 0 and px < width and iy >= 0 and iy < total_h:
			_topo_open_grid[iy * width + px] = 1
		if py >= 0 and py < map_h:
			var reg := py / stride
			if py - reg * stride < reg_h and reg < MapRules.REGION_COUNT:
				(_topo_bucketed_walkable[reg] as Array[Vector2i]).append(pos)
	for raw_pos in chasms.keys():
		var pos: Vector2i = raw_pos
		var py := pos.y
		var px := pos.x
		var iy := py + barrier_h
		if px >= 0 and px < width and iy >= 0 and iy < total_h:
			_topo_open_grid[iy * width + px] = 2
		if py >= 0 and py < map_h:
			var reg := py / stride
			if py - reg * stride < reg_h and reg < MapRules.REGION_COUNT:
				(_topo_bucketed_chasms[reg] as Array[Vector2i]).append(pos)


func _ensure_region_topology(region_index: int) -> Dictionary:
	_ensure_topology_buckets()
	if _topo_region_built[region_index] != null:
		return _topo_region_built[region_index]
	var room_types: Dictionary = map_data.get("room_types", {})
	var choice_altars: Dictionary = map_data.get("choice_altar_tiles", {})
	var service_slots: Dictionary = map_data.get("service_slot_tiles", {})
	var safe_entries: Dictionary = map_data.get("safe_area_entries", {})
	var has_safe := safe_entries.has(region_index)
	var safe_entry: Vector2i = safe_entries[region_index] if has_safe else Vector2i(-9999, -9999)
	var w_list: Array[Vector2i] = _topo_bucketed_walkable[region_index]
	var c_list: Array[Vector2i] = _topo_bucketed_chasms[region_index]

	var width := MapRules.WIDTH
	var barrier_h := MapRules.ROCK_BARRIER_HEIGHT
	var total_h := MapRules.HEIGHT + barrier_h
	var grid := _topo_open_grid
	var y_base := region_index * MapRules.REGION_STRIDE - 1
	var local_h := MapRules.REGION_HEIGHT + 2
	var rock_masks_grid := PackedByteArray()
	rock_masks_grid.resize(width * local_h)
	var rock_touched: Array[int] = []

	var walk_entries: Array = []
	var chasm_entries: Array = []

	for pos in w_list:
		var px := pos.x
		var py := pos.y
		var iy := py + barrier_h
		var is_choice := choice_altars.has(pos) or service_slots.has(pos)
		var is_safe := has_safe and px >= safe_entry.x + 1 and px <= safe_entry.x + 3 and absi(py - safe_entry.y) <= 1
		var kind := 0
		if is_choice:
			kind = 1
		elif is_safe:
			kind = 2
		elif room_types.has(pos):
			var rt := str(room_types[pos])
			if TileAppearance.ROOM_TEXTURES.has(rt) or rt == "tinkerer":
				kind = 3
		var wall_mask := 0
		var idx := iy * width + px
		if not is_choice:
			if iy == 0 or grid[idx - width] == 0:
				wall_mask |= 1
			elif not is_safe and has_safe and px >= safe_entry.x + 1 and px <= safe_entry.x + 3 and absi((py - 1) - safe_entry.y) <= 1:
				wall_mask |= 16
			if px + 1 >= width or grid[idx + 1] == 0:
				wall_mask |= 2
			elif not is_safe and has_safe and (px + 1) >= safe_entry.x + 1 and (px + 1) <= safe_entry.x + 3 and absi(py - safe_entry.y) <= 1:
				wall_mask |= 32
			if iy + 1 >= total_h or grid[idx + width] == 0:
				wall_mask |= 4
			elif not is_safe and has_safe and px >= safe_entry.x + 1 and px <= safe_entry.x + 3 and absi((py + 1) - safe_entry.y) <= 1:
				wall_mask |= 64
			if px == 0 or grid[idx - 1] == 0:
				wall_mask |= 8
			elif not is_safe and has_safe and (px - 1) >= safe_entry.x + 1 and (px - 1) <= safe_entry.x + 3 and absi(py - safe_entry.y) <= 1:
				wall_mask |= 128
		walk_entries.append([pos, kind, wall_mask])

		# Stamp 8 rock neighbors directly into flat rock_masks_grid (zero dict hash!).
		var ly := py - y_base
		var lidx := ly * width + px
		if iy + 1 < total_h and grid[idx + width] == 0:
			var ri := lidx + width
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 1
		if px > 0 and grid[idx - 1] == 0:
			var ri := lidx - 1
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 2
		if iy > 0 and grid[idx - width] == 0:
			var ri := lidx - width
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 4
		if px + 1 < width and grid[idx + 1] == 0:
			var ri := lidx + 1
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 8
		if px > 0 and iy + 1 < total_h and grid[idx + width - 1] == 0:
			var ri := lidx + width - 1
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 16
		if px > 0 and iy > 0 and grid[idx - width - 1] == 0:
			var ri := lidx - width - 1
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 32
		if px + 1 < width and iy > 0 and grid[idx - width + 1] == 0:
			var ri := lidx - width + 1
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 64
		if px + 1 < width and iy + 1 < total_h and grid[idx + width + 1] == 0:
			var ri := lidx + width + 1
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 128

	for pos in c_list:
		var px := pos.x
		var py := pos.y
		var iy := py + barrier_h
		var idx := iy * width + px
		var cmask := 0
		var n_val := grid[idx - width] if iy > 0 else 0
		if n_val == 1:
			cmask |= 1
		elif n_val == 0:
			cmask |= 16
		chasm_entries.append([pos, cmask])

		var ly := py - y_base
		var lidx := ly * width + px
		if iy + 1 < total_h and grid[idx + width] == 0:
			var ri := lidx + width
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 1
		if px > 0 and grid[idx - 1] == 0:
			var ri := lidx - 1
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 2
		if iy > 0 and grid[idx - width] == 0:
			var ri := lidx - width
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 4
		if px + 1 < width and grid[idx + 1] == 0:
			var ri := lidx + 1
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 8
		if px > 0 and iy + 1 < total_h and grid[idx + width - 1] == 0:
			var ri := lidx + width - 1
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 16
		if px > 0 and iy > 0 and grid[idx - width - 1] == 0:
			var ri := lidx - width - 1
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 32
		if px + 1 < width and iy > 0 and grid[idx - width + 1] == 0:
			var ri := lidx - width + 1
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 64
		if px + 1 < width and iy + 1 < total_h and grid[idx + width + 1] == 0:
			var ri := lidx + width + 1
			if rock_masks_grid[ri] == 0:
				rock_touched.append(ri)
			rock_masks_grid[ri] |= 128

	var rock_entries: Array = []
	for ri in rock_touched:
		var rx := ri % width
		var ry := (ri / width) + y_base
		rock_entries.append([Vector2i(rx, ry), int(rock_masks_grid[ri])])

	var topo: Dictionary = {
		"walkable": walk_entries,
		"chasms": chasm_entries,
		"rocks": rock_entries,
	}
	_topo_region_built[region_index] = topo
	return topo


func _sync_region_terrain_chunks(first_y: int, last_y: int) -> void:
	_ensure_topology_buckets()
	var cur_seed := int(map_data.get("seed", 0))
	var sig_hash := _topology_map_sig_hash()
	for r in range(MapRules.REGION_COUNT):
		var rnode := _region_terrain_nodes[r]
		var y_min := r * MapRules.REGION_STRIDE - 1
		var y_max := r * MapRules.REGION_STRIDE + MapRules.REGION_HEIGHT
		var in_view := y_max >= first_y and y_min <= last_y
		rnode.visible = in_view
		if not in_view:
			continue
		if debug_mode:
			var want_sig := [cur_seed, sig_hash, true]
			if _region_built_sigs[r] != want_sig:
				_region_built_sigs[r] = want_sig
				rnode.queue_redraw()
		else:
			var want_sig := [cur_seed, sig_hash, false, _normal_terrain_rev]
			if _region_normal_dirty[r] or _region_built_sigs[r].size() < 3 or _region_built_sigs[r][0] != cur_seed \
				or _region_built_sigs[r][1] != sig_hash or bool(_region_built_sigs[r][2]) != false:
				_region_normal_dirty[r] = false
				_region_built_sigs[r] = want_sig
				rnode.queue_redraw()


func _draw_region_terrain(region_index: int) -> void:
	if map_data.is_empty() or MapRules.is_time_room_map(map_data):
		return
	var rnode := _region_terrain_nodes[region_index]
	var topo := _ensure_region_topology(region_index)
	var walk_entries: Array = topo["walkable"]
	var chasm_entries: Array = topo["chasms"]
	var rock_entries: Array = topo["rocks"]
	var tile_px := float(VoidTileArt.TILE_PX)

	var dst_rects: Array[Rect2] = []
	var src_rects: Array[Rect2] = []

	if debug_mode:
		for entry in walk_entries:
			var pos: Vector2i = entry[0]
			var kind: int = int(entry[1])
			var wall_mask: int = int(entry[2])
			var dst := Rect2(float(pos.x) * tile_px, float(pos.y) * tile_px, tile_px, tile_px)
			var base_src: Rect2
			if kind == 1:
				base_src = VoidTileArt.get_special_atlas_rect(region_index, "choice_altar", pos)
			elif kind == 2:
				base_src = VoidTileArt.get_special_atlas_rect(region_index, "safe_area", pos)
			elif kind == 3:
				base_src = VoidTileArt.get_special_atlas_rect(region_index, "pedestal")
			else:
				base_src = VoidTileArt.get_floor_atlas_rect(region_index, pos)
			dst_rects.append(dst)
			src_rects.append(base_src)
			if wall_mask != 0:
				var sh_src := VoidTileArt.get_floor_shadow_atlas_rect(region_index, wall_mask)
				if sh_src.size.x > 0.0:
					dst_rects.append(dst)
					src_rects.append(sh_src)
		for entry in chasm_entries:
			var pos: Vector2i = entry[0]
			var cmask: int = int(entry[1])
			var dst := Rect2(float(pos.x) * tile_px, float(pos.y) * tile_px, tile_px, tile_px)
			dst_rects.append(dst)
			src_rects.append(VoidTileArt.get_chasm_atlas_rect(region_index, cmask, pos))
		for entry in rock_entries:
			var pos: Vector2i = entry[0]
			var fmask: int = int(entry[1])
			var wsrc := VoidTileArt.get_wall_atlas_rect(region_index, fmask, pos)
			if wsrc.size.x > 0.0:
				dst_rects.append(Rect2(float(pos.x) * tile_px, float(pos.y) * tile_px, tile_px, tile_px))
				src_rects.append(wsrc)

		if dst_rects.is_empty():
			return
		var atlas_tex := VoidTileArt.flush_region_atlas(region_index)
		for i in range(dst_rects.size()):
			rnode.draw_texture_rect_region(atlas_tex, dst_rects[i], src_rects[i])
		return

	# Normal gameplay mode (respects seen + visible_now dimming & seen-filtered wall/chasm edge masks).
	var seen: Dictionary = map_data.get("seen", {})
	var visible_now: Dictionary = map_data.get("visible_now", {})
	var walkable: Dictionary = map_data.get("walkable", {})
	var chasms: Dictionary = map_data.get("chasms", {})
	var mods: Array[Color] = []
	var dim_floor := Color(0.46, 0.47, 0.50, 1.0)
	var dim_rock := Color(0.56, 0.57, 0.60, 1.0)
	var seen_rock_masks: Dictionary = {}

	for entry in walk_entries:
		var pos: Vector2i = entry[0]
		if not seen.has(pos):
			continue
		var kind: int = int(entry[1])
		var wall_mask: int = int(entry[2])
		var mod := Color.WHITE if (pos == player_position or visible_now.has(pos)) else dim_floor
		var dst := Rect2(float(pos.x) * tile_px, float(pos.y) * tile_px, tile_px, tile_px)
		var base_src: Rect2
		if kind == 1:
			base_src = VoidTileArt.get_special_atlas_rect(region_index, "choice_altar", pos)
		elif kind == 2:
			base_src = VoidTileArt.get_special_atlas_rect(region_index, "safe_area", pos)
		elif kind == 3:
			base_src = VoidTileArt.get_special_atlas_rect(region_index, "pedestal")
		else:
			base_src = VoidTileArt.get_floor_atlas_rect(region_index, pos)
		dst_rects.append(dst)
		src_rects.append(base_src)
		mods.append(mod)
		if wall_mask != 0:
			var sh_src := VoidTileArt.get_floor_shadow_atlas_rect(region_index, wall_mask)
			if sh_src.size.x > 0.0:
				dst_rects.append(dst)
				src_rects.append(sh_src)
				mods.append(mod)
		for i in range(8):
			var np := pos + OPEN_TO_ROCK_OFFSETS[i]
			if seen.has(np) and not walkable.has(np) and not chasms.has(np):
				seen_rock_masks[np] = int(seen_rock_masks.get(np, 0)) | OPEN_TO_ROCK_BITS[i]

	for entry in chasm_entries:
		var pos: Vector2i = entry[0]
		if not seen.has(pos):
			continue
		var cmask := 0
		var p_n := pos + Vector2i(0, -1)
		if seen.has(p_n):
			if walkable.has(p_n):
				cmask |= 1
			elif not chasms.has(p_n):
				cmask |= 16
		var mod := Color.WHITE if (pos == player_position or visible_now.has(pos)) else dim_rock
		dst_rects.append(Rect2(float(pos.x) * tile_px, float(pos.y) * tile_px, tile_px, tile_px))
		src_rects.append(VoidTileArt.get_chasm_atlas_rect(region_index, cmask, pos))
		mods.append(mod)
		for i in range(8):
			var np := pos + OPEN_TO_ROCK_OFFSETS[i]
			if seen.has(np) and not walkable.has(np) and not chasms.has(np):
				seen_rock_masks[np] = int(seen_rock_masks.get(np, 0)) | OPEN_TO_ROCK_BITS[i]

	for raw_rp in seen_rock_masks.keys():
		var pos: Vector2i = raw_rp
		var fmask: int = int(seen_rock_masks[raw_rp])
		var wsrc := VoidTileArt.get_wall_atlas_rect(region_index, fmask, pos)
		if wsrc.size.x > 0.0:
			var mod := Color.WHITE if (pos == player_position or visible_now.has(pos)) else dim_rock
			dst_rects.append(Rect2(float(pos.x) * tile_px, float(pos.y) * tile_px, tile_px, tile_px))
			src_rects.append(wsrc)
			mods.append(mod)

	if dst_rects.is_empty():
		return
	var atlas_tex := VoidTileArt.flush_region_atlas(region_index)
	for i in range(dst_rects.size()):
		rnode.draw_texture_rect_region(atlas_tex, dst_rects[i], src_rects[i], mods[i])


func _populate_chasm_stars(first_x: int, last_x: int, first_y: int, last_y: int,
	seen: Dictionary, visible_now: Dictionary) -> void:
	for r in range(1, MapRules.REGION_COUNT):
		var y_min := r * MapRules.REGION_STRIDE
		var y_max := y_min + MapRules.REGION_HEIGHT - 1
		if y_max < first_y or y_min > last_y:
			continue
		var topo := _ensure_region_topology(r)
		var chasm_entries: Array = topo["chasms"]
		for entry in chasm_entries:
			var pos: Vector2i = entry[0]
			if pos.x < first_x or pos.x > last_x or pos.y < first_y or pos.y > last_y:
				continue
			if not debug_mode and not seen.has(pos):
				continue
			var cmask: int = int(entry[1])
			var cell_vis := true if debug_mode else visible_now.has(pos)
			_chasm_star_tiles.append({
				"pos": pos,
				"rect": _snapped_cell_rect(pos),
				"region": r,
				"north_ledge": (cmask & 17) != 0,
				"dim": 1.0 if cell_vis else 0.42,
			})


func _draw_time_room_contents(first_x: int, last_x: int, first_y: int, last_y: int) -> void:
	var room_origin := MapRules.TIME_ROOM_ORIGIN
	var room_len := MapRules.TIME_ROOM_LENGTH
	var seen: Dictionary = map_data.get("seen", {})
	var visible_now: Dictionary = map_data.get("visible_now", {})
	var gold_piles: Dictionary = map_data.get("gold_piles", {})
	for y in range(maxi(first_y, room_origin.y), mini(last_y, room_origin.y + room_len - 1) + 1):
		for x in range(maxi(first_x, room_origin.x), mini(last_x, room_origin.x + room_len - 1) + 1):
			var pos := Vector2i(x, y)
			if not MapRules.is_time_room_tile(pos):
				continue
			if not debug_mode and not seen.has(pos):
				continue
			var rt := MapRules.room_type_at(map_data, pos)
			if rt == "void":
				continue
			var rect := _cell_rect(pos)
			var snapped_rect := _snapped_cell_rect(pos)
			var cell_vis := true if debug_mode else visible_now.has(pos)
			var region_idx := MapRules.time_room_tile_index(pos)
			var tile_mod := Color.WHITE if (pos == player_position or cell_vis) else Color(0.46, 0.47, 0.50, 1.0)
			var base_tex: ImageTexture
			if TileAppearance.ROOM_TEXTURES.has(rt) or rt == "tinkerer":
				base_tex = VoidTileArt.get_special_tile_texture(region_idx, "pedestal")
			else:
				base_tex = VoidTileArt.get_floor_texture(region_idx, pos)
			_void_tile_draws.append({"tex": base_tex, "rect": snapped_rect, "mod": tile_mod})
			if pos == player_position:
				_player_sprite_draw = {
					"rect": _player_visual_rect(rect),
					"texture": PlayerTileArt.texture_for(player_avatar),
				}
			if TileAppearance.ROOM_TEXTURES.has(rt):
				_terrain_icon_draws.append({
					"rect": _terrain_visual_rect(snapped_rect),
					"room_type": rt,
					"visible": cell_vis,
				})
			elif rt == "tinkerer":
				_tinkerer_icon_draws.append({"rect": rect, "position": pos, "visible": cell_vis})
			elif tile_size >= 38.0 and ROOM_BADGES.has(rt):
				_draw_room_badge(rect, str(ROOM_BADGES[rt]))
			if floor_card_positions.has(pos):
				_draw_card_drop(rect, floor_card_positions[pos])
			if floor_deck_positions.has(pos):
				_draw_deck_drop_symbol(rect, pos, bool(floor_deck_positions.get(pos, false)))
			if floor_consumable_positions.has(pos):
				_draw_consumable_drop(rect, floor_consumable_positions.get(pos, {}))
			var gold_amount := int(gold_piles.get(pos, 0))
			if gold_amount > 0:
				var primary_size := tile_size * 0.94
				TileAppearance.draw_gold_pile(self,
					Rect2(rect.get_center() - Vector2.ONE * primary_size * 0.5, Vector2.ONE * primary_size), gold_amount)
	# Transparent-backed broken obsidian cliff drop-off beneath the bottom Time Room tile over the cosmic void.
	var bottom_tile := Vector2i(room_origin.x, room_origin.y + room_len - 1)
	var drop_tile := bottom_tile + Vector2i(0, 1)
	if drop_tile.x >= first_x and drop_tile.x <= last_x and drop_tile.y >= first_y and drop_tile.y <= last_y \
		and (debug_mode or seen.has(bottom_tile)):
		var bottom_region := MapRules.time_room_tile_index(bottom_tile)
		var drop_vis := true if debug_mode else visible_now.has(bottom_tile)
		var drop_mod := Color.WHITE if (bottom_tile == player_position or drop_vis) else Color(0.46, 0.47, 0.50, 1.0)
		var ledge_tex := VoidTileArt.get_chasm_ledge_overlay_texture(bottom_region, drop_tile)
		_void_tile_draws.append({"tex": ledge_tex, "rect": _snapped_cell_rect(drop_tile), "mod": drop_mod})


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
	for raw_pos in floor_deck_positions.keys():
		var pos: Vector2i = raw_pos
		if pos.x < first_x or pos.x > last_x or pos.y < first_y or pos.y > last_y:
			continue
		_draw_deck_drop_symbol(_cell_rect(pos), pos, bool(floor_deck_positions.get(pos, false)))
	var enemy_positions_fast: Array = map_data.get("enemy_positions", [])
	var enemy_states_fast: Array = map_data.get("enemy_states", [])
	var defeated_set: Dictionary = {}
	for dp in defeated_enemies:
		defeated_set[dp] = true
	var visible_enemy_cells: Dictionary = {}
	for enemy_index in range(enemy_positions_fast.size()):
		var ep: Vector2i = enemy_positions_fast[enemy_index]
		if ep.x < first_x or ep.x > last_x or ep.y < first_y or ep.y > last_y:
			continue
		var is_defeated: bool = defeated_set.has(ep)
		var enc_idx := -1
		if enemy_index < enemy_states_fast.size():
			var st: Dictionary = enemy_states_fast[enemy_index]
			is_defeated = is_defeated or bool(st.get("defeated", false))
			enc_idx = int(st.get("encounter_index", -1))
		if not is_defeated:
			_debug_fast_enemy_positions.append(ep)
			visible_enemy_cells[ep] = {"encounter_index": enc_idx, "_visual_enemy_id": enemy_index}
	_draw_enemy_overlays(visible_enemy_cells, {})
	if player_position.x >= first_x and player_position.x <= last_x \
		and player_position.y >= first_y and player_position.y <= last_y:
		_player_sprite_draw = {
			"rect": _player_visual_rect(_cell_rect(player_position)),
			"texture": PlayerTileArt.texture_for(player_avatar),
		}


static func cosmos_time_value() -> float:
	return _cosmos_time


static func cosmos_paradox_blend_value() -> float:
	return _cosmos_paradox_blend


static func _pick_next_paradox_speed(subtle_mode: bool) -> void:
	var roll := _cosmos_rng.randf()
	if subtle_mode:
		if roll < 0.54:
			_cosmos_speed_target = _cosmos_rng.randf_range(1.4, 3.0)
			_cosmos_speed_timer = _cosmos_rng.randf_range(0.75, 1.85)
			_cosmos_speed_ease = _cosmos_rng.randf_range(2.6, 6.0)
		elif roll < 0.80:
			_cosmos_speed_target = _cosmos_rng.randf_range(0.28, 0.72)
			_cosmos_speed_timer = _cosmos_rng.randf_range(0.65, 1.55)
			_cosmos_speed_ease = _cosmos_rng.randf_range(2.2, 4.8)
		else:
			_cosmos_speed_target = -_cosmos_rng.randf_range(0.45, 1.15)
			_cosmos_speed_timer = _cosmos_rng.randf_range(0.35, 0.75)
			_cosmos_speed_ease = _cosmos_rng.randf_range(4.0, 7.5)
	else:
		if roll < 0.52:
			_cosmos_speed_target = _cosmos_rng.randf_range(1.8, 4.6)
			_cosmos_speed_timer = _cosmos_rng.randf_range(0.55, 1.65)
			_cosmos_speed_ease = _cosmos_rng.randf_range(3.5, 10.5)
		elif roll < 0.78:
			_cosmos_speed_target = _cosmos_rng.randf_range(0.08, 0.42)
			_cosmos_speed_timer = _cosmos_rng.randf_range(0.45, 1.35)
			_cosmos_speed_ease = _cosmos_rng.randf_range(3.0, 8.0)
		else:
			_cosmos_speed_target = -_cosmos_rng.randf_range(0.85, 2.45)
			_cosmos_speed_timer = _cosmos_rng.randf_range(0.32, 0.82)
			_cosmos_speed_ease = _cosmos_rng.randf_range(5.5, 12.0)


static func _start_paradox_loop_anomaly(subtle_mode: bool) -> void:
	_cosmos_loop_anchor = _cosmos_base_time
	_cosmos_loop_elapsed = 0.0
	if _cosmos_rng.randf() < 0.5:
		# Sawtooth temporal loop: f(anchor + (t % L)) — repeats the same pattern 2-4 times like a skipping record.
		_cosmos_anomaly_mode = COSMOS_MODE_SAWTOOTH
		_cosmos_loop_span = _cosmos_rng.randf_range(1.4, 2.6) if subtle_mode else _cosmos_rng.randf_range(2.6, 5.0)
		_cosmos_loop_rate = _cosmos_rng.randf_range(2.0, 3.2) if subtle_mode else _cosmos_rng.randf_range(2.6, 4.4)
		var cycles := _cosmos_rng.randi_range(2, 3) if subtle_mode else _cosmos_rng.randi_range(2, 4)
		_cosmos_loop_duration = (_cosmos_loop_span / _cosmos_loop_rate) * float(cycles)
	else:
		# Sinusoidal temporal pendulum: f(anchor + A * sin(omega * t)) — smooth back-and-forth time pocket.
		_cosmos_anomaly_mode = COSMOS_MODE_PENDULUM
		_cosmos_loop_amp = _cosmos_rng.randf_range(1.2, 2.3) if subtle_mode else _cosmos_rng.randf_range(2.4, 4.5)
		var period := _cosmos_rng.randf_range(1.8, 2.8) if subtle_mode else _cosmos_rng.randf_range(1.3, 2.2)
		_cosmos_loop_omega = TAU / period
		_cosmos_loop_dir = 1.0 if _cosmos_rng.randf() < 0.65 else -1.0
		var half_cycles := _cosmos_rng.randf_range(1.5, 2.2) if subtle_mode else _cosmos_rng.randf_range(1.6, 2.6)
		_cosmos_loop_duration = period * half_cycles


static func step_cosmos_clock(delta: float, paradox_active: bool, subtle_mode: bool = false) -> bool:
	if _cosmos_rng == null:
		_cosmos_rng = RandomNumberGenerator.new()
		_cosmos_rng.randomize()
	var prev_color_blend := _cosmos_paradox_blend
	var target_color := 1.0 if (paradox_active and TIME_ROOM_RED_PARADOX_ENABLED) else 0.0
	_cosmos_paradox_blend = move_toward(_cosmos_paradox_blend, target_color, delta * 2.0)

	var target_weight := 1.0 if paradox_active else 0.0
	_cosmos_paradox_weight = move_toward(_cosmos_paradox_weight, target_weight, delta * 1.25)

	if paradox_active and not _cosmos_was_paradox:
		_cosmos_was_paradox = true
		_cosmos_anomaly_mode = COSMOS_MODE_DRIFT
		_cosmos_follow_up_jumps = 0
		_cosmos_speed_cur = 1.0
		_cosmos_speed_target = _cosmos_rng.randf_range(2.0, 3.6) if not subtle_mode else _cosmos_rng.randf_range(1.6, 2.6)
		_cosmos_speed_ease = 3.5
		_cosmos_speed_timer = _cosmos_rng.randf_range(0.9, 1.6)
		# Calm grace delay after deck pickup so speed modulation leads and jumps/loops stay rare.
		_cosmos_jump_cooldown = _cosmos_rng.randf_range(4.5, 8.5) if not subtle_mode else _cosmos_rng.randf_range(6.5, 12.0)
		_cosmos_anomaly_cooldown = _cosmos_rng.randf_range(9.0, 16.0) if not subtle_mode else _cosmos_rng.randf_range(13.0, 22.0)
	elif not paradox_active:
		if _cosmos_anomaly_mode != COSMOS_MODE_DRIFT:
			_cosmos_base_time = _cosmos_time
			_cosmos_anomaly_mode = COSMOS_MODE_DRIFT
		_cosmos_was_paradox = false
		_cosmos_jump_cooldown = -1.0
		_cosmos_anomaly_cooldown = -1.0
		_cosmos_follow_up_jumps = 0
		_cosmos_speed_target = 1.0
		_cosmos_speed_cur = move_toward(_cosmos_speed_cur, 1.0, delta * 3.0)

	if not paradox_active:
		_cosmos_base_time += delta * _cosmos_speed_cur
		_cosmos_time = _cosmos_base_time
		return not is_equal_approx(_cosmos_paradox_blend, prev_color_blend)

	# Active Time Paradox: either inside a temporary Sawtooth/Pendulum repetition pocket, or irregular drift + jumps.
	if _cosmos_anomaly_mode == COSMOS_MODE_SAWTOOTH:
		_cosmos_loop_elapsed += delta
		if _cosmos_loop_elapsed >= _cosmos_loop_duration:
			# Break free past the end of the final cycle instead of wrapping back on exit (like a skipping record moving on).
			var overshoot := (_cosmos_loop_elapsed - _cosmos_loop_duration) * _cosmos_loop_rate
			_cosmos_base_time = _cosmos_loop_anchor + _cosmos_loop_span + overshoot
			_cosmos_time = _cosmos_base_time
			_cosmos_speed_cur = _cosmos_loop_rate
			_cosmos_anomaly_mode = COSMOS_MODE_DRIFT
			_cosmos_anomaly_cooldown = _cosmos_rng.randf_range(20.0, 36.0) if subtle_mode else _cosmos_rng.randf_range(14.0, 26.0)
			_cosmos_jump_cooldown = _cosmos_rng.randf_range(6.0, 12.0) if subtle_mode else _cosmos_rng.randf_range(4.0, 8.5)
			_pick_next_paradox_speed(subtle_mode)
		else:
			var cycle_pos := fposmod(_cosmos_loop_elapsed * _cosmos_loop_rate, _cosmos_loop_span)
			_cosmos_time = _cosmos_loop_anchor + cycle_pos
		return not is_equal_approx(_cosmos_paradox_blend, prev_color_blend)

	if _cosmos_anomaly_mode == COSMOS_MODE_PENDULUM:
		_cosmos_loop_elapsed += delta
		var wave := sin(_cosmos_loop_elapsed * _cosmos_loop_omega) * _cosmos_loop_amp * _cosmos_loop_dir
		_cosmos_time = maxf(0.0, _cosmos_loop_anchor + wave)
		if _cosmos_loop_elapsed >= _cosmos_loop_duration:
			var inst_vel := cos(_cosmos_loop_elapsed * _cosmos_loop_omega) * _cosmos_loop_omega * _cosmos_loop_amp * _cosmos_loop_dir
			_cosmos_base_time = _cosmos_time
			_cosmos_speed_cur = clampf(inst_vel, -2.5, 4.5)
			_cosmos_anomaly_mode = COSMOS_MODE_DRIFT
			_cosmos_anomaly_cooldown = _cosmos_rng.randf_range(20.0, 36.0) if subtle_mode else _cosmos_rng.randf_range(14.0, 26.0)
			_cosmos_jump_cooldown = _cosmos_rng.randf_range(6.0, 12.0) if subtle_mode else _cosmos_rng.randf_range(4.0, 8.5)
			_pick_next_paradox_speed(subtle_mode)
		return not is_equal_approx(_cosmos_paradox_blend, prev_color_blend)

	# COSMOS_MODE_DRIFT: irregular speed modulation (surges, slow-mo stalls, brief smooth reversals).
	_cosmos_speed_timer -= delta
	if _cosmos_speed_timer <= 0.0:
		_pick_next_paradox_speed(subtle_mode)
	_cosmos_speed_cur = move_toward(_cosmos_speed_cur, _cosmos_speed_target, delta * _cosmos_speed_ease)
	var eff_speed := lerpf(1.0, _cosmos_speed_cur, _cosmos_paradox_weight)
	_cosmos_base_time = maxf(0.0, _cosmos_base_time + delta * eff_speed)
	_cosmos_time = _cosmos_base_time

	if _cosmos_paradox_weight >= 0.70:
		# Check intermittent Sawtooth / Pendulum repetition pocket trigger (kept rare relative to speed drift).
		if _cosmos_anomaly_cooldown < 0.0:
			_cosmos_anomaly_cooldown = _cosmos_rng.randf_range(18.0, 32.0) if subtle_mode else _cosmos_rng.randf_range(12.0, 22.0)
		_cosmos_anomaly_cooldown -= delta
		if _cosmos_anomaly_cooldown <= 0.0:
			_start_paradox_loop_anomaly(subtle_mode)
			return not is_equal_approx(_cosmos_paradox_blend, prev_color_blend)

		# Check intermittent hard temporal jump (occasional punctuation on top of irregular speed drift).
		if _cosmos_jump_cooldown < 0.0:
			_cosmos_jump_cooldown = _cosmos_rng.randf_range(8.5, 17.0) if subtle_mode else _cosmos_rng.randf_range(5.5, 12.0)
		_cosmos_jump_cooldown -= delta
		if _cosmos_jump_cooldown <= 0.0:
			if _cosmos_follow_up_jumps > 0:
				_cosmos_follow_up_jumps -= 1
				var fmag := _cosmos_rng.randf_range(0.7, 1.4) if subtle_mode else _cosmos_rng.randf_range(1.3, 2.6)
				var fdir := 1.0 if _cosmos_rng.randf() < 0.65 else -1.0
				_cosmos_base_time = maxf(0.0, _cosmos_base_time + fmag * fdir)
				_cosmos_time = _cosmos_base_time
				_cosmos_jump_cooldown = _cosmos_rng.randf_range(0.14, 0.28) if _cosmos_follow_up_jumps > 0 \
					else (_cosmos_rng.randf_range(10.0, 20.0) if subtle_mode else _cosmos_rng.randf_range(6.5, 14.0))
			else:
				var mag := _cosmos_rng.randf_range(1.1, 2.3) if subtle_mode else _cosmos_rng.randf_range(2.2, 4.6)
				var dir := 1.0 if _cosmos_rng.randf() < 0.72 else -1.0
				_cosmos_base_time = maxf(0.0, _cosmos_base_time + mag * dir)
				_cosmos_time = _cosmos_base_time
				var double_chance := 0.12 if subtle_mode else 0.20
				if _cosmos_rng.randf() < double_chance:
					_cosmos_follow_up_jumps = 1
					_cosmos_jump_cooldown = _cosmos_rng.randf_range(0.14, 0.28)
				else:
					_cosmos_jump_cooldown = _cosmos_rng.randf_range(9.5, 19.0) if subtle_mode else _cosmos_rng.randf_range(6.0, 13.5)

	return not is_equal_approx(_cosmos_paradox_blend, prev_color_blend)


func _process(delta: float) -> void:
	var needs_redraw := false
	var in_time_room := not map_data.is_empty() and MapRules.is_time_room_map(map_data)
	if in_time_room:
		if step_cosmos_clock(delta, time_paradox_active, false):
			needs_redraw = true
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
	if misfire_popup_remaining > 0.0:
		misfire_popup_remaining = maxf(0.0, misfire_popup_remaining - delta)
		if not needs_redraw and is_instance_valid(_overlay_layer):
			_overlay_layer.queue_redraw()
	if _has_ping():
		ping_flash_time += delta
		needs_redraw = true
	var has_chasm_stars := not in_time_room and not _chasm_star_tiles.is_empty()
	if has_chasm_stars:
		_chasm_star_time += delta
		if not needs_redraw and is_instance_valid(_chasm_star_layer):
			_chasm_star_layer.queue_redraw()
	var has_nonmodal_anim := not _transmuter_live_previews.is_empty() or not _nonmodal_preview_cards.is_empty()
	if not has_nonmodal_anim:
		for raw_ev in nonmodal_evals.values():
			if bool((raw_ev as Dictionary).get("slots_ok", false)) or bool((raw_ev as Dictionary).get("ready", false)):
				has_nonmodal_anim = true
				break
	if has_nonmodal_anim:
		_nonmodal_anim_time += delta
		if is_instance_valid(_preview_card_layer):
			var blink := 0.5 + 0.5 * sin(_nonmodal_anim_time * 4.8)
			_preview_card_layer.modulate.a = 0.25 + 0.65 * blink
		if not _transmuter_live_previews.is_empty():
			_transmuter_preview_elapsed += delta
			if _transmuter_preview_elapsed >= 0.10:
				_transmuter_preview_elapsed = 0.0
				if _transmuter_rng == null:
					_transmuter_rng = RandomNumberGenerator.new()
					_transmuter_rng.randomize()
				for raw_tpos in _transmuter_live_previews.keys():
					var tpos: Vector2i = raw_tpos
					var ev: Dictionary = nonmodal_evals.get(tpos, {})
					var tsrc: Dictionary = ev.get("transmuter_source", {})
					if not tsrc.is_empty():
						var prev_card: Dictionary = _transmuter_live_previews[tpos]
						var next_card := StickerServices.create_transmuter_preview(tsrc, _transmuter_rng, prev_card)
						if not next_card.is_empty():
							next_card["_src_id"] = int(tsrc.get("id", -1))
							_transmuter_live_previews[tpos] = next_card
				needs_redraw = true
		if not needs_redraw and is_instance_valid(_overlay_layer):
			_overlay_layer.queue_redraw()
	if _nonmodal_flash_remaining > 0.0:
		_nonmodal_flash_remaining = maxf(0.0, _nonmodal_flash_remaining - delta)
		if _nonmodal_flash_remaining == 0.0:
			_nonmodal_flash_positions.clear()
		if not needs_redraw and is_instance_valid(_overlay_layer):
			_overlay_layer.queue_redraw()
	set_process(in_time_room or has_chasm_stars or has_nonmodal_anim or _nonmodal_flash_remaining > 0.0
		or gold_popup_remaining > 0.0 or misfire_popup_remaining > 0.0 or _has_ping() or _motion_is_animating())
	if needs_redraw:
		queue_redraw()


func _motion_is_animating() -> bool:
	return _motion != null and bool(_motion.call("is_animating"))


func _update_motion_visible_enemies() -> void:
	var visible_positions: Dictionary = {}
	var visible_now: Dictionary = map_data.get("visible_now", {})
	var enemy_positions: Array = map_data.get("enemy_positions", [])
	var enemy_states: Array = map_data.get("enemy_states", [])
	var defeated_set: Dictionary = {}
	for dp in defeated_enemies:
		defeated_set[dp] = true
	for enemy_index in range(enemy_positions.size()):
		var position: Vector2i = enemy_positions[enemy_index]
		var is_defeated: bool = defeated_set.has(position)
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
	var width := MapRules.WIDTH
	var total_h := MapRules.HEIGHT + MapRules.ROCK_BARRIER_HEIGHT
	var full_rebuild := _debug_terrain_image == null \
		or _debug_terrain_seed != cur_seed \
		or _debug_terrain_vault_count != opened_count \
		or (_debug_terrain_regions_mask & ~mask) != 0
	var dirty_mask := mask if full_rebuild else (mask & ~_debug_terrain_regions_mask)
	if not full_rebuild and dirty_mask == 0:
		return
	var void_col := VoidTileArt.void_background_color()
	var vr := void_col.r8
	var vg := void_col.g8
	var vb := void_col.b8
	if full_rebuild or _debug_terrain_bytes.size() != width * total_h * 4:
		var tmp := Image.create(width, total_h, false, Image.FORMAT_RGBA8)
		tmp.fill(void_col)
		_debug_terrain_bytes = tmp.get_data()
	else:
		for r in range(MapRules.REGION_COUNT):
			if (dirty_mask & (1 << r)) == 0:
				continue
			var y0 := r * MapRules.REGION_STRIDE + MapRules.ROCK_BARRIER_HEIGHT
			var y1 := mini(total_h, y0 + MapRules.REGION_STRIDE)
			for yy in range(y0, y1):
				var row_off := yy * width * 4
				for xx in range(width):
					var off := row_off + xx * 4
					_debug_terrain_bytes[off] = vr
					_debug_terrain_bytes[off + 1] = vg
					_debug_terrain_bytes[off + 2] = vb
					_debug_terrain_bytes[off + 3] = 255

	var walkable: Dictionary = map_data.get("walkable", {})
	var chasms: Dictionary = map_data.get("chasms", {})
	var room_types: Dictionary = map_data.get("room_types", {})
	var choice_altars: Dictionary = map_data.get("choice_altar_tiles", {})
	var service_slots: Dictionary = map_data.get("service_slot_tiles", {})
	var barrier_h := MapRules.ROCK_BARRIER_HEIGHT

	# Precompute per-region palette bytes to avoid dict/Color lookups inside inner loops.
	var pal_floor_r: Array[int] = []
	var pal_floor_g: Array[int] = []
	var pal_floor_b: Array[int] = []
	var pal_wall_r: Array[int] = []
	var pal_wall_g: Array[int] = []
	var pal_wall_b: Array[int] = []
	var pal_chasm_r: Array[int] = []
	var pal_chasm_g: Array[int] = []
	var pal_chasm_b: Array[int] = []
	for r in range(MapRules.REGION_COUNT):
		var pal: Dictionary = VoidTileArt.palette_for(r)
		var fc: Color = pal["floor"]
		var wc: Color = pal["wall_top"]
		var cc: Color = (pal["chasm"] as Color).lightened(0.06)
		pal_floor_r.append(fc.r8)
		pal_floor_g.append(fc.g8)
		pal_floor_b.append(fc.b8)
		pal_wall_r.append(wc.r8)
		pal_wall_g.append(wc.g8)
		pal_wall_b.append(wc.b8)
		pal_chasm_r.append(cc.r8)
		pal_chasm_g.append(cc.g8)
		pal_chasm_b.append(cc.b8)

	# Use pre-bucketed topology + flat open_grid (zero dict hash lookups in inner loops!).
	_ensure_topology_buckets()
	var grid := _topo_open_grid
	var safe_entries_ov: Dictionary = map_data.get("safe_area_entries", {})
	for r in range(MapRules.REGION_COUNT):
		if (dirty_mask & (1 << r)) == 0:
			continue
		var fr := pal_floor_r[r]
		var fg := pal_floor_g[r]
		var fb := pal_floor_b[r]
		var wr := pal_wall_r[r]
		var wg := pal_wall_g[r]
		var wb := pal_wall_b[r]
		var cr := pal_chasm_r[r]
		var cg := pal_chasm_g[r]
		var cb := pal_chasm_b[r]
		var has_safe_r := safe_entries_ov.has(r)
		var se_r: Vector2i = safe_entries_ov[r] if has_safe_r else Vector2i(-9999, -9999)
		var w_list: Array[Vector2i] = _topo_bucketed_walkable[r]
		for pos in w_list:
			var px := pos.x
			var py := pos.y
			var iy := py + barrier_h
			if px < 0 or px >= width or iy < 0 or iy >= total_h:
				continue
			var idx := iy * width + px
			var off := idx * 4
			if choice_altars.has(pos) or service_slots.has(pos):
				_debug_terrain_bytes[off] = 16
				_debug_terrain_bytes[off + 1] = 17
				_debug_terrain_bytes[off + 2] = 19
			elif has_safe_r and px >= se_r.x + 1 and px <= se_r.x + 3 and absi(py - se_r.y) <= 1:
				_debug_terrain_bytes[off] = 13
				_debug_terrain_bytes[off + 1] = 14
				_debug_terrain_bytes[off + 2] = 16
			else:
				_debug_terrain_bytes[off] = fr
				_debug_terrain_bytes[off + 1] = fg
				_debug_terrain_bytes[off + 2] = fb
			_debug_terrain_bytes[off + 3] = 255
			# Stamp 8 rock neighbors via O(1) flat open_grid lookup.
			var has_l := px > 0
			var has_r := px + 1 < width
			var has_u := iy > 0
			var has_d := iy + 1 < total_h
			if has_u and grid[idx - width] == 0:
				var noff := (idx - width) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255
			if has_d and grid[idx + width] == 0:
				var noff := (idx + width) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255
			if has_l and grid[idx - 1] == 0:
				var noff := (idx - 1) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255
			if has_r and grid[idx + 1] == 0:
				var noff := (idx + 1) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255
			if has_u and has_l and grid[idx - width - 1] == 0:
				var noff := (idx - width - 1) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255
			if has_u and has_r and grid[idx - width + 1] == 0:
				var noff := (idx - width + 1) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255
			if has_d and has_l and grid[idx + width - 1] == 0:
				var noff := (idx + width - 1) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255
			if has_d and has_r and grid[idx + width + 1] == 0:
				var noff := (idx + width + 1) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255

		var c_list: Array[Vector2i] = _topo_bucketed_chasms[r]
		for pos in c_list:
			var px := pos.x
			var iy := pos.y + barrier_h
			if px < 0 or px >= width or iy < 0 or iy >= total_h:
				continue
			var idx := iy * width + px
			var off := idx * 4
			_debug_terrain_bytes[off] = cr
			_debug_terrain_bytes[off + 1] = cg
			_debug_terrain_bytes[off + 2] = cb
			_debug_terrain_bytes[off + 3] = 255
			var has_l := px > 0
			var has_r := px + 1 < width
			var has_u := iy > 0
			var has_d := iy + 1 < total_h
			if has_u and grid[idx - width] == 0:
				var noff := (idx - width) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255
			if has_d and grid[idx + width] == 0:
				var noff := (idx + width) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255
			if has_l and grid[idx - 1] == 0:
				var noff := (idx - 1) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255
			if has_r and grid[idx + 1] == 0:
				var noff := (idx + 1) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255
			if has_u and has_l and grid[idx - width - 1] == 0:
				var noff := (idx - width - 1) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255
			if has_u and has_r and grid[idx - width + 1] == 0:
				var noff := (idx - width + 1) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255
			if has_d and has_l and grid[idx + width - 1] == 0:
				var noff := (idx + width - 1) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255
			if has_d and has_r and grid[idx + width + 1] == 0:
				var noff := (idx + width + 1) * 4
				_debug_terrain_bytes[noff] = wr; _debug_terrain_bytes[noff + 1] = wg; _debug_terrain_bytes[noff + 2] = wb; _debug_terrain_bytes[noff + 3] = 255

	_debug_terrain_image = Image.create_from_data(width, total_h, false, Image.FORMAT_RGBA8, _debug_terrain_bytes)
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
	var debug_gates: Dictionary = map_data.get("gates", {})
	for raw_gpos in debug_gates.keys():
		if raw_gpos is Vector2i:
			var gpos: Vector2i = raw_gpos
			if MapRules.is_closed_gate_tile(map_data, gpos) and vp.has_point(gpos):
				_debug_terrain_layer.draw_rect(_cell_rect(gpos).grow(-tile_size * 0.14), TileAppearance.MINIMAP_GATE)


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
	if gold_popup_remaining > 0.0 and gold_popup_amount > 0:
		var elapsed := 1.25 - gold_popup_remaining
		var player_rect := _cell_rect(player_position)
		var visual_top := _player_visual_rect(player_rect).position.y
		var alpha := clampf(gold_popup_remaining / 0.35, 0.0, 1.0)
		var bottom_y := minf(player_rect.position.y, visual_top) - 4.0 - elapsed * 16.0
		CurrencyGlyphArt.draw_pickup_popup(_overlay_layer, player_rect.get_center().x, bottom_y, gold_popup_amount, alpha)
	if misfire_popup_remaining > 0.0:
		_draw_misfire_question_popup(_overlay_layer)
	_draw_nonmodal_overlay_effects(_overlay_layer)
	_draw_cursor_interact_badge(_overlay_layer)


func _draw_misfire_question_popup(canvas: CanvasItem) -> void:
	var elapsed := MISFIRE_POPUP_DURATION - misfire_popup_remaining
	var fade_in := clampf(elapsed / 0.08, 0.0, 1.0)
	var fade_out := clampf(misfire_popup_remaining / 0.34, 0.0, 1.0)
	var alpha := fade_in * fade_out
	if alpha <= 0.01:
		return
	var player_rect := _cell_rect(player_position)
	var visual_top := _player_visual_rect(player_rect).position.y
	var center_x := player_rect.get_center().x
	var base_y := minf(player_rect.position.y, visual_top) - 6.0 - elapsed * 24.0
	var font := _get_price_badge_font()
	var font_size := 26
	var text := "?"
	var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var origin := Vector2(roundf(center_x - text_w * 0.5), roundf(base_y))
	var outline_col := Color(0.02, 0.02, 0.03, alpha)
	var r := 2.1
	for step in range(8):
		var ang := float(step) * TAU / 8.0
		canvas.draw_string(font, origin + Vector2(cos(ang) * r, sin(ang) * r), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline_col)
	canvas.draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
		Color(0.97, 0.92, 0.76, alpha))


func _draw_cursor_interact_badge(canvas: CanvasItem) -> void:
	if _cursor_hint_kind.is_empty() or _cursor_local_pos.x < 0.0 or _mouse_down or _dragged:
		return
	var icon_side := 30.0
	var pos := _cursor_local_pos + Vector2(14.0, 14.0)
	pos.x = clampf(pos.x, 2.0, maxf(2.0, size.x - icon_side - 2.0))
	pos.y = clampf(pos.y, 2.0, maxf(2.0, size.y - icon_side - 2.0))
	var icon_rect := Rect2(Vector2(roundf(pos.x), roundf(pos.y)), Vector2(icon_side, icon_side))
	if _cursor_hint_kind == "gate":
		TileAppearance.draw_sealed_gate(canvas, icon_rect.grow(-2.0), true)
	elif _cursor_hint_kind == "tinkerer":
		var map_seed := int(map_data.get("seed", 0))
		TileAppearance.draw_tinkerer_sticker(canvas, icon_rect, icon_side, _cursor_hint_tile, map_seed, false, icon_side * 0.85)
	elif TileAppearance.ROOM_TEXTURES.has(_cursor_hint_kind):
		TileAppearance.draw_room_art(canvas, icon_rect.grow(4.0), _cursor_hint_kind, Color.WHITE)


static func _get_price_badge_font() -> Font:
	if _price_badge_font == null:
		var fv := FontVariation.new()
		fv.base_font = WEB_MAP_FONT
		fv.variation_opentype = {
			TextServerManager.get_primary_interface().name_to_tag("wght"): 700.0
		}
		_price_badge_font = fv
	return _price_badge_font


func _draw_preview_cards() -> void:
	for item in _preview_card_draws:
		_draw_card_drop_on(_preview_card_layer, item["rect"], item["card"])


func _draw_nonmodal_overlay_effects(canvas: CanvasItem) -> void:
	var seen: Dictionary = map_data.get("seen", {})
	var vp_rect := Rect2(Vector2.ZERO, size).grow(tile_size * 2.0)
	var star_palette: Array[Color] = [
		Color("#ffe27a"), # warm gold
		Color("#8ce6ff"), # sky cyan
		Color("#ff9eb8"), # soft rose
		Color("#cca8ff"), # lavender
		Color("#9effc8"), # pale mint
		Color("#ffffff"), # pure starlight
	]

	for raw_tpos in nonmodal_evals.keys():
		var tpos: Vector2i = raw_tpos
		var ev: Dictionary = nonmodal_evals[raw_tpos]
		var slots_ok := bool(ev.get("slots_ok", false))
		var ready := bool(ev.get("ready", false))
		if not slots_ok and not ready:
			continue
		if not debug_mode and not seen.has(tpos):
			continue
		var rect := _cell_rect(tpos)
		if not vp_rect.intersects(rect):
			continue

		# 1. Tiny pinpoint multicolored stars rising from ALL 4 terrains whenever slot conditions are satisfied (including tinkerer!).
		if slots_ok:
			var standing := player_position == tpos
			var star_count := 10 if standing else 8
			for i in range(star_count):
				var phase := fmod(_nonmodal_anim_time * (0.72 + 0.07 * float(i % 3)) + float(i) / float(star_count), 1.0)
				var col: Color = star_palette[i % star_palette.size()]
				var sx := rect.position.x + rect.size.x * (0.14 + 0.72 * fmod(float(i) * 0.41 + 0.11, 1.0)) \
					+ sin(_nonmodal_anim_time * 2.4 + float(i) * 2.1) * (tile_size * 0.045)
				var sy := rect.end.y - rect.size.y * (0.08 + 1.08 * phase)
				var twinkle := 0.65 + 0.35 * sin(_nonmodal_anim_time * 9.0 + float(i) * 3.7)
				var sa := sin(phase * PI) * twinkle * (1.0 if standing else 0.88)
				var r_dot := clampf(tile_size * 0.022, 1.2, 2.2)
				canvas.draw_circle(Vector2(sx, sy), r_dot * 1.9, Color(col.r, col.g, col.b, sa * 0.28))
				canvas.draw_circle(Vector2(sx, sy), r_dot, Color(col.r, col.g, col.b, sa))
				canvas.draw_circle(Vector2(sx, sy), maxf(0.7, r_dot * 0.48), Color(1.0, 1.0, 1.0, sa * 0.9))

		# 2. Minimal orange-bordered price tooltip ("40 [C1] ?") directly ABOVE the terrain ONLY while hovering it with slots_ok.
		var price := int(ev.get("price", 0))
		if slots_ok and price > 0 and _hovered_nonmodal_tile == tpos:
			var gold_ok := bool(ev.get("gold_ok", true))
			var font := _get_price_badge_font()
			var font_sz := 21
			var price_text := "%d" % price
			var q_text := " ?"
			var text_sz := font.get_string_size(price_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz)
			var q_sz := font.get_string_size(q_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz)
			var icon_sz := 23.0
			var gap := 5.0
			var pad_x := 14.0
			var badge_w := pad_x * 2.0 + text_sz.x + gap + icon_sz + q_sz.x
			var badge_h := 38.0
			var bx := roundf(rect.get_center().x - badge_w * 0.5)
			var by := roundf(rect.position.y - badge_h - 8.0)
			var badge_rect := Rect2(bx, by, badge_w, badge_h)
			_draw_rounded_backdrop(canvas, badge_rect, 7.0, Color("#141415", 0.96), Color("#d09540"), 2.0)
			var ascent := font.get_ascent(font_sz)
			var descent := font.get_descent(font_sz)
			var text_y := by + (badge_h + ascent - descent) * 0.5
			var text_col := Color.WHITE if gold_ok else Color("#e46e76")
			var x_cur := bx + pad_x
			canvas.draw_string(font, Vector2(x_cur, text_y), price_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, text_col)
			x_cur += text_sz.x + gap
			var icon_rect := Rect2(x_cur, by + (badge_h - icon_sz) * 0.5, icon_sz, icon_sz)
			CurrencyGlyphArt.draw(canvas, icon_rect, Color("#f2cf69"))
			x_cur += icon_sz
			canvas.draw_string(font, Vector2(x_cur, text_y), q_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, text_col)

	if _nonmodal_flash_remaining > 0.0:
		var t := clampf(_nonmodal_flash_remaining / 0.42, 0.0, 1.0)
		var expand := (1.0 - t) * tile_size * 0.30
		for pos in _nonmodal_flash_positions:
			var rect := _cell_rect(pos)
			if not vp_rect.intersects(rect):
				continue
			canvas.draw_rect(rect.grow(expand * 0.25), Color(1.0, 0.97, 0.86, t * 0.45), true)


func _is_ping_arrow_at(point: Vector2) -> bool:
	return _has_ping() and _ping_center_is_offscreen() and point.distance_to(_ping_arrow_center()) <= 24.0


func _centered_square(rect: Rect2, side: float) -> Rect2:
	return Rect2(rect.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side)


func _overflow_alpha(icon_side: float) -> float:
	if not ICON_OVERFLOW_BACKDROP_ENABLED:
		return 0.0
	return clampf((icon_side - tile_size * 0.92) / 10.0, 0.0, 1.0)


func _terrain_visual_rect(rect: Rect2) -> Rect2:
	return _centered_square(rect, maxf(tile_size, ICON_MIN_TERRAIN_SIZE))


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
	_deck_hover_targets.append({"position": position, "rect": rect.merge(visual_rect)})


func _draw_room_badge(rect: Rect2, label: String) -> void:
	TileAppearance.draw_room_badge(self, rect, tile_size, label, get_theme_default_font())


func _draw_card_drop(rect: Rect2, card: Dictionary) -> void:
	_draw_card_drop_on(self, rect, card)


func _draw_card_drop_on(canvas: CanvasItem, rect: Rect2, card: Dictionary) -> void:
	var card_size := CompactCardView.CARD_SIZE * (tile_size / 136.0)
	var card_rect := Rect2(rect.get_center() - card_size * 0.5, card_size)
	if tile_size < SIMPLE_CARD_TILE_SIZE_THRESHOLD:
		var rarity := str(card.get("rarity", ""))
		var border_col := Color("#d5a928") if rarity in ["rare", "legendary"] else Color("#9a9da2")
		var band_col := CompactCardView.rarity_band_color(rarity)
		var border_px := maxf(1.0, card_rect.size.x * (4.0 / CompactCardView.CARD_SIZE.x))
		canvas.draw_rect(card_rect.grow(0.8), Color("#0b0c0e"))
		canvas.draw_rect(card_rect, border_col)
		var inner := card_rect.grow(-border_px)
		if inner.size.x > 1.0 and inner.size.y > 1.0:
			canvas.draw_rect(inner, CompactCardView.CARD_PAPER)
			canvas.draw_rect(Rect2(inner.position, Vector2(inner.size.x, maxf(1.5, inner.size.y * (19.6 / 74.0)))), band_col)
		return
	CompactCardView.draw_map_preview(canvas, card, card_rect)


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
	for bracket_rect in _unpicked_deck_bracket_draws:
		_draw_unpicked_deck_brackets(_terrain_sprite_layer, bracket_rect)
	var map_seed := int(map_data.get("seed", map_data.get("map_seed", 0)))
	for item in _terrain_icon_draws:
		var icon_rect: Rect2 = item.rect
		var room_type: String = item.room_type
		var icon_mod := Color.WHITE if bool(item.get("visible", true)) else Color(0.68, 0.70, 0.74, 1.0)
		TileAppearance.draw_room_art(_terrain_sprite_layer, icon_rect, room_type, icon_mod)
	for item in _tinkerer_icon_draws:
		var cell_rect: Rect2 = item.rect
		var draw_backing := tile_size >= TINKERER_BACKING_MIN_TILE_SIZE
		var min_sticker := ICON_MIN_TINKERER_STICKER_SIZE if not draw_backing else minf(ICON_MIN_TINKERER_STICKER_SIZE, tile_size * 0.78)
		TileAppearance.draw_tinkerer_sticker(_terrain_sprite_layer, cell_rect, tile_size, item.position, map_seed, draw_backing, min_sticker)
	for item in _vault_icon_draws:
		TileAppearance.draw_vault_symbol(_terrain_sprite_layer, item.rect, maxf(tile_size, ICON_MIN_VAULT_TILE), VAULT_COLOR, item.future)
	for item in _gate_icon_draws:
		TileAppearance.draw_sealed_gate(_terrain_sprite_layer, item.rect, bool(item.visible))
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


func _draw_void_tiles() -> void:
	if _void_draw_bg:
		_void_tile_layer.draw_rect(Rect2(Vector2.ZERO, size), VoidTileArt.void_background_color())
	for item in _void_tile_draws:
		_void_tile_layer.draw_texture_rect(item.tex, item.rect, false, item.mod)


static func _star_hash(x: int, y: int, s: int, e: int) -> int:
	var h := ((x * 374761393) & 0xffffffff) ^ ((y * 668265263) & 0xffffffff) ^ ((s * 2246822519) & 0xffffffff) ^ ((e * 3266489917) & 0xffffffff)
	h = (((h ^ (h >> 13)) * 1274126177) & 0xffffffff)
	return (h ^ (h >> 16)) & 0x7fffffff


func _draw_chasm_stars() -> void:
	if _chasm_star_tiles.is_empty():
		return
	# Lower regions are closer to the stars: density grows smoothly by ~1.5x per region (R1->R7 ~13x)
	# and brightness climbs from ultra-faint R1 whispers (0.18) to blazing R7 starlight (1.00),
	# while every individual star keeps the same graceful ~0.85s..1.25s blink duration.
	const SLOTS_BY_REGION := [0, 1, 1, 2, 2, 3, 4, 6]
	const PERIOD_MIN_BY_REGION := [999.0, 4.4, 2.8, 3.7, 2.4, 2.4, 2.1, 2.0]
	const PERIOD_MAX_BY_REGION := [999.0, 8.8, 5.8, 7.5, 5.0, 5.0, 4.4, 4.2]
	const PEAK_BY_REGION := [0.0, 0.18, 0.32, 0.46, 0.60, 0.74, 0.88, 1.0]
	for entry in _chasm_star_tiles:
		var reg: int = clampi(int(entry["region"]), 0, SLOTS_BY_REGION.size() - 1)
		var slot_count: int = int(SLOTS_BY_REGION[reg])
		if slot_count <= 0:
			continue
		var p_min: float = float(PERIOD_MIN_BY_REGION[reg])
		var p_max: float = float(PERIOD_MAX_BY_REGION[reg])
		var peak_alpha: float = float(PEAK_BY_REGION[reg]) * float(entry["dim"])
		var pos: Vector2i = entry["pos"]
		var rect: Rect2 = entry["rect"]
		var has_ledge: bool = bool(entry["north_ledge"])
		var min_gy := 13 if has_ledge else 2
		var max_gy := 29
		var span_gy := maxi(1, max_gy - min_gy + 1)
		var cell_px := rect.size / 32.0
		var dot_w := maxf(1.5, ceilf(cell_px.x))
		var dot_h := maxf(1.5, ceilf(cell_px.y))
		for s in range(slot_count):
			var base_h := _star_hash(pos.x, pos.y, s, 0)
			var period := lerpf(p_min, p_max, float(base_h & 1023) / 1023.0)
			var phase := float((base_h >> 10) & 2047) / 2047.0 * period
			var shifted := _chasm_star_time + phase
			var epoch := int(floor(shifted / period))
			var local_t := fposmod(shifted, period)
			var on_duration := minf(0.85 + float((base_h >> 21) & 15) / 15.0 * 0.40, period * 0.55)
			if local_t >= on_duration:
				continue
			var u := local_t / on_duration
			var env: float
			if u < 0.24:
				var k := u / 0.24
				env = k * k * (3.0 - 2.0 * k)
			elif u < 0.44:
				env = 1.0
			else:
				var k := 1.0 - (u - 0.44) / 0.56
				env = k * k
			var alpha := env * peak_alpha
			if alpha < 0.025:
				continue
			var ep_h := _star_hash(pos.x, pos.y, s, epoch + 17)
			var gx := 2 + (ep_h % 28)
			var gy := min_gy + ((ep_h >> 6) % span_gy)
			var tint_pick := (ep_h >> 14) & 15
			var base_rgb := Color(0.97, 0.98, 1.0)
			match tint_pick:
				0, 1, 2:
					base_rgb = Color(0.66, 0.84, 1.0)
				3, 4:
					base_rgb = Color(1.0, 0.91, 0.66)
				5, 6:
					base_rgb = Color(1.0, 0.74, 0.68)
				7:
					base_rgb = Color(0.84, 0.74, 1.0)
				8:
					base_rgb = Color(0.70, 0.95, 0.90)
			var core_rgb := base_rgb.lerp(Color.WHITE, 0.28)
			var star_col := Color(core_rgb.r, core_rgb.g, core_rgb.b, alpha)
			var sx := floorf(rect.position.x + float(gx) * cell_px.x)
			var sy := floorf(rect.position.y + float(gy) * cell_px.y)
			_chasm_star_layer.draw_rect(Rect2(Vector2(sx, sy), Vector2(dot_w, dot_h)), star_col)
			if reg >= 5 and env > 0.62 and ((ep_h >> 18) & 3) == 0:
				var halo_col := Color(base_rgb.r, base_rgb.g, base_rgb.b, alpha * (0.28 + 0.18 * float(reg - 5) / 2.0))
				_chasm_star_layer.draw_rect(Rect2(Vector2(sx - dot_w, sy), Vector2(dot_w, dot_h)), halo_col)
				_chasm_star_layer.draw_rect(Rect2(Vector2(sx + dot_w, sy), Vector2(dot_w, dot_h)), halo_col)
				_chasm_star_layer.draw_rect(Rect2(Vector2(sx, sy - dot_h), Vector2(dot_w, dot_h)), halo_col)
				_chasm_star_layer.draw_rect(Rect2(Vector2(sx, sy + dot_h), Vector2(dot_w, dot_h)), halo_col)


func _draw_fog_shroud() -> void:
	if debug_mode or map_data.is_empty() or MapRules.is_time_room_map(map_data):
		return
	var seen_cells: Dictionary = map_data.get("seen", {})
	if seen_cells.is_empty():
		return
	var walkable_cells: Dictionary = map_data.get("walkable", {})
	var chasm_cells: Dictionary = map_data.get("chasms", {})
	var tile_px := float(VoidTileArt.TILE_PX)
	for raw_pos in seen_cells.keys():
		var pos: Vector2i = raw_pos
		var is_rock := not walkable_cells.has(pos) and not chasm_cells.has(pos)
		var unseen_mask := _compute_unseen_fog_mask(pos, is_rock, walkable_cells, chasm_cells, seen_cells)
		if unseen_mask == 0:
			continue
		var fog_tex := VoidTileArt.get_fog_feather_texture(unseen_mask)
		if fog_tex != null:
			_fog_shroud_layer.draw_texture_rect(fog_tex,
				Rect2(float(pos.x) * tile_px, float(pos.y) * tile_px, tile_px, tile_px), false)


func _compute_unseen_fog_mask(
	position: Vector2i,
	is_rock: bool,
	walkable_cells: Dictionary,
	chasm_cells: Dictionary,
	seen_cells: Dictionary
) -> int:
	var mask := 0
	var p_n := position + Vector2i(0, -1)
	var p_e := position + Vector2i(1, 0)
	var p_s := position + Vector2i(0, 1)
	var p_w := position + Vector2i(-1, 0)
	if is_rock:
		var open_n := seen_cells.has(p_n) and (walkable_cells.has(p_n) or chasm_cells.has(p_n))
		var open_e := seen_cells.has(p_e) and (walkable_cells.has(p_e) or chasm_cells.has(p_e))
		var open_s := seen_cells.has(p_s) and (walkable_cells.has(p_s) or chasm_cells.has(p_s))
		var open_w := seen_cells.has(p_w) and (walkable_cells.has(p_w) or chasm_cells.has(p_w))
		if not seen_cells.has(p_n) and ((open_w and not seen_cells.has(position + Vector2i(-1, -1))) or (open_e and not seen_cells.has(position + Vector2i(1, -1)))):
			mask |= 1
		if not seen_cells.has(p_e) and ((open_n and not seen_cells.has(position + Vector2i(1, -1))) or (open_s and not seen_cells.has(position + Vector2i(1, 1)))):
			mask |= 2
		if not seen_cells.has(p_s) and ((open_w and not seen_cells.has(position + Vector2i(-1, 1))) or (open_e and not seen_cells.has(position + Vector2i(1, 1)))):
			mask |= 4
		if not seen_cells.has(p_w) and ((open_n and not seen_cells.has(position + Vector2i(-1, -1))) or (open_s and not seen_cells.has(position + Vector2i(-1, 1)))):
			mask |= 8
		return mask

	var unseen_n := not seen_cells.has(p_n)
	var unseen_e := not seen_cells.has(p_e)
	var unseen_s := not seen_cells.has(p_s)
	var unseen_w := not seen_cells.has(p_w)
	if unseen_n:
		mask |= 1
	if unseen_e:
		mask |= 2
	if unseen_s:
		mask |= 4
	if unseen_w:
		mask |= 8
	var rock_n := not unseen_n and not walkable_cells.has(p_n) and not chasm_cells.has(p_n)
	var rock_e := not unseen_e and not walkable_cells.has(p_e) and not chasm_cells.has(p_e)
	var rock_s := not unseen_s and not walkable_cells.has(p_s) and not chasm_cells.has(p_s)
	var rock_w := not unseen_w and not walkable_cells.has(p_w) and not chasm_cells.has(p_w)
	if not seen_cells.has(position + Vector2i(1, -1)) and not (rock_n and rock_e):
		mask |= 16
	if not seen_cells.has(position + Vector2i(1, 1)) and not (rock_s and rock_e):
		mask |= 32
	if not seen_cells.has(position + Vector2i(-1, 1)) and not (rock_s and rock_w):
		mask |= 64
	if not seen_cells.has(position + Vector2i(-1, -1)) and not (rock_n and rock_w):
		mask |= 128
	return mask


func _draw_enemy_sprites() -> void:
	for item in _enemy_backdrop_draws:
		var alpha: float = item.alpha
		var remembered: bool = item.remembered
		var fill := Color("#141414", 0.68 * alpha) if remembered else Color("#120b0b", 0.76 * alpha)
		var border := Color("#8a867e", 0.68 * alpha) if remembered else Color("#d95348", 0.88 * alpha)
		_draw_rounded_backdrop(_enemy_sprite_layer, item.rect, 7.0, fill, border, 1.5)
	for item in _enemy_sprite_draws:
		_enemy_sprite_layer.draw_texture_rect(item.texture, item.rect, false, item.color)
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
	_deck_hover_targets.append({"position": position, "rect": rect.merge(visual_rect)})
	if floor_deck_unpicked_positions.has(position):
		var bracket_rect := visual_rect.grow(1.5) if visual_rect.size.x > rect.size.x else rect.grow(-maxf(1.5, rect.size.x * 0.04))
		_unpicked_deck_bracket_draws.append(bracket_rect)
	if is_blue:
		_blue_deck_icon_draws.append(visual_rect)
	else:
		_deck_icon_draws.append(visual_rect)


static func _draw_unpicked_deck_brackets(canvas: CanvasItem, rect: Rect2) -> void:
	var leg := clampf(minf(rect.size.x, rect.size.y) * 0.25, 3.0, 14.0)
	var w := clampf(minf(rect.size.x, rect.size.y) * 0.042, 1.5, 2.5)
	var x0 := rect.position.x
	var y0 := rect.position.y
	var x1 := rect.position.x + rect.size.x
	var y1 := rect.position.y + rect.size.y
	var corners: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(x0, y0 + leg), Vector2(x0, y0), Vector2(x0 + leg, y0)]),
		PackedVector2Array([Vector2(x1 - leg, y0), Vector2(x1, y0), Vector2(x1, y0 + leg)]),
		PackedVector2Array([Vector2(x0, y1 - leg), Vector2(x0, y1), Vector2(x0 + leg, y1)]),
		PackedVector2Array([Vector2(x1 - leg, y1), Vector2(x1, y1), Vector2(x1, y1 - leg)]),
	]
	var shadow_col := Color(0.03, 0.05, 0.04, 0.85)
	var fg_col := Color("#4ee088")
	for poly in corners:
		canvas.draw_polyline(poly, shadow_col, w + 2.0, true)
	for poly in corners:
		canvas.draw_polyline(poly, fg_col, w, true)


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


func _snapped_cell_rect(position: Vector2i) -> Rect2:
	var origin := size * 0.5 - camera_center * tile_size
	var x0 := floorf(origin.x + float(position.x) * tile_size)
	var y0 := floorf(origin.y + float(position.y) * tile_size)
	var x1 := floorf(origin.x + float(position.x + 1) * tile_size)
	var y1 := floorf(origin.y + float(position.y + 1) * tile_size)
	return Rect2(x0, y0, maxf(1.0, x1 - x0), maxf(1.0, y1 - y0))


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
		anchor_rect = anchor_rect.merge(_deck_visual_rect(anchor_rect))
	elif has_unopened_vault and tile_size < ICON_MIN_VAULT_TILE:
		anchor_rect = anchor_rect.merge(_centered_square(anchor_rect, ICON_MIN_VAULT_TILE))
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
			_clear_deck_hover_only()
			var nm_tpos := NonmodalRules.terrain_for_tile(map_data, position) if is_seen else Vector2i(-1, -1)
			var is_nm_terrain_head := nm_tpos == position and nm_tpos.x >= 0
			var has_nm_preview_card := is_seen and _nonmodal_preview_cards.has(position)
			var nm_eval: Dictionary = nonmodal_evals.get(nm_tpos, {}) if nm_tpos.x >= 0 else {}
			var standing_ready := is_nm_terrain_head and player_position == position and bool(nm_eval.get("ready", false))
			var next_cursor_kind := _interactable_cursor_kind(position, is_seen)
			mouse_default_cursor_shape = Control.CURSOR_ARROW
			var overlay_dirty := false
			var next_hover_nm := position if is_nm_terrain_head else Vector2i(-1, -1)
			if _hovered_nonmodal_tile != next_hover_nm:
				_hovered_nonmodal_tile = next_hover_nm
				overlay_dirty = true
			var next_cursor_tile := position if not next_cursor_kind.is_empty() else Vector2i(-1, -1)
			if _cursor_hint_kind != next_cursor_kind or _cursor_hint_tile != next_cursor_tile or (not next_cursor_kind.is_empty() and _cursor_local_pos != point):
				_cursor_hint_kind = next_cursor_kind
				_cursor_hint_tile = next_cursor_tile
				_cursor_local_pos = point if not next_cursor_kind.is_empty() else Vector2(-1.0, -1.0)
				overlay_dirty = true
			if overlay_dirty and is_instance_valid(_overlay_layer):
				_overlay_layer.queue_redraw()

			if is_seen and MapRules.is_closed_gate_tile(map_data, position):
				_clear_floor_card_hover()
				if _hovered_gate_position != position:
					_hovered_gate_position = position
					var gate_global_rect: Rect2 = get_global_transform_with_canvas() * _cell_rect(position)
					gate_hover_requested.emit(gate_global_rect, MapRules.gate_at(map_data, position))
			elif has_nm_preview_card:
				_clear_gate_hover()
				if _hovered_floor_card_position != position:
					_hovered_floor_card_position = position
					var card_global_rect: Rect2 = get_global_transform_with_canvas() * _cell_rect(position)
					floor_card_hover_requested.emit(card_global_rect, _nonmodal_preview_cards[position])
			elif is_seen and floor_card_positions.has(position):
				_clear_gate_hover()
				if _hovered_floor_card_position != position:
					_hovered_floor_card_position = position
					var card_global_rect: Rect2 = get_global_transform_with_canvas() * _cell_rect(position)
					floor_card_hover_requested.emit(card_global_rect, floor_card_positions[position])
			else:
				_clear_gate_hover()
				_clear_floor_card_hover()
			return
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	var deck_overlay_dirty := false
	if _hovered_nonmodal_tile != Vector2i(-1, -1):
		_hovered_nonmodal_tile = Vector2i(-1, -1)
		deck_overlay_dirty = true
	if not _cursor_hint_kind.is_empty():
		_cursor_hint_kind = ""
		_cursor_hint_tile = Vector2i(-1, -1)
		_cursor_local_pos = Vector2(-1.0, -1.0)
		deck_overlay_dirty = true
	if deck_overlay_dirty and is_instance_valid(_overlay_layer):
		_overlay_layer.queue_redraw()
	_clear_gate_hover()
	_clear_floor_card_hover()
	if _hovered_deck_vault_position == position:
		return
	_hovered_deck_vault_position = position
	var global_rect: Rect2 = get_global_transform_with_canvas() * anchor_rect
	deck_vault_preview_requested.emit(position, global_rect)


func _interactable_cursor_kind(position: Vector2i, is_seen: bool) -> String:
	if not is_seen or map_data.is_empty():
		return ""
	if MapRules.is_closed_gate_tile(map_data, position):
		return "gate"
	var rt := MapRules.room_type_at(map_data, position)
	if rt == "tinkerer" or TileAppearance.ROOM_TEXTURES.has(rt):
		return rt
	return ""


func _clear_floor_card_hover() -> void:
	if _hovered_floor_card_position == Vector2i(-1, -1):
		return
	_hovered_floor_card_position = Vector2i(-1, -1)
	floor_card_hover_clear_requested.emit()


func _clear_deck_hover_only() -> void:
	if _hovered_deck_vault_position == Vector2i(-1, -1):
		return
	_hovered_deck_vault_position = Vector2i(-1, -1)
	deck_vault_preview_clear_requested.emit()


func _clear_gate_hover() -> void:
	if _hovered_gate_position == Vector2i(-1, -1):
		return
	_hovered_gate_position = Vector2i(-1, -1)
	gate_hover_clear_requested.emit()


func _clear_deck_vault_hover() -> void:
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	var overlay_dirty := false
	if _hovered_nonmodal_tile != Vector2i(-1, -1):
		_hovered_nonmodal_tile = Vector2i(-1, -1)
		overlay_dirty = true
	if not _cursor_hint_kind.is_empty():
		_cursor_hint_kind = ""
		_cursor_hint_tile = Vector2i(-1, -1)
		_cursor_local_pos = Vector2(-1.0, -1.0)
		overlay_dirty = true
	if overlay_dirty and is_instance_valid(_overlay_layer):
		_overlay_layer.queue_redraw()
	_clear_gate_hover()
	_clear_floor_card_hover()
	_clear_deck_hover_only()
