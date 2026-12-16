extends Control

const BattleSpeed = preload("res://scripts/battle_animation_speed.gd")
const GameAudio = preload("res://scripts/game_audio.gd")

const CardUse = preload("res://scripts/card_use.gd")
const CardDescriptionFormatter = preload("res://scripts/card_description_formatter.gd")
const CardTypefaces = preload("res://scripts/card_typefaces.gd")
const BattleEnemyLayout = preload("res://scripts/battle_enemy_layout.gd")
const RunSave = preload("res://scripts/run_save.gd")
const RunEconomy = preload("res://scripts/run_economy.gd")
const StickerServiceControllerScript = preload("res://scripts/sticker_service_controller.gd")
const SpecialTerrainControllerScript = preload("res://scripts/special_terrain_controller.gd")
const DeckStorageService = preload("res://scripts/deck_storage_service.gd")
const MirrorRoom = preload("res://scripts/mirror_room.gd")
const RegionExit = preload("res://scripts/region_exit_rules.gd")
const DeckEditorView = preload("res://scripts/deck_editor_view.gd")
const BattleStatusText = preload("res://scripts/battle_status_text.gd")

const CardCatalog = preload("res://scripts/card_catalog.gd")
const DeckEditions = preload("res://scripts/deck_editions.gd")
const DeckEditorRules = preload("res://scripts/deck_editor_rules.gd")
const MapRules = preload("res://scripts/map_rules.gd")
const MapView = preload("res://scripts/map_view.gd")
const TitleScreen = preload("res://scripts/title_screen.gd")
const MapVisualMotion = preload("res://scripts/map_visual_motion.gd")
const MapDebugControllerScript = preload("res://scripts/map_debug_controller.gd")
const MapEncounterTransition = preload("res://scripts/map_encounter_transition.gd")
const BattleTurnPresentation = preload("res://scripts/battle_turn_presentation.gd")
const MapWaitNotice = preload("res://scripts/map_wait_notice.gd")
const MapStatusBadges = preload("res://scripts/map_status_badges.gd")
const MapDeckSelector = preload("res://scripts/map_deck_selector_trigger.gd")
const MapDeckPreview = preload("res://scripts/map_deck_preview.gd")
const MapDeckPreviewData = preload("res://scripts/map_deck_preview_data.gd")
const DeckCardView = preload("res://scripts/deck_card_view.gd")
const DeckEditorHeadingFont = preload("res://assets/fonts/PretendardVariable700.tres")
const MapTravel = preload("res://scripts/map_travel.gd")
const MapEnemies = preload("res://scripts/map_enemies.gd")
const BattleRules = preload("res://scripts/battle_rules.gd")
const EnemyCatalog = preload("res://scripts/enemy_catalog.gd")
const EnemyTileArt = preload("res://scripts/enemy_tile_art.gd")
const CardStickers = preload("res://scripts/stickers.gd")
const MapHudStyle = preload("res://scripts/map_hud_style.gd")
const CardGrouping = preload("res://scripts/card_grouping.gd")
const MapSettingsPanel = preload("res://scripts/map_settings_panel.gd")
const RunResetHoldScript = preload("res://scripts/run_reset_hold.gd")
const RunShortcutsScript = preload("res://scripts/run_shortcuts.gd")
const BattleDropButtonScript = preload("res://scripts/battle_drop_button.gd")
const BattleDropStyle = preload("res://scripts/battle_drop_style.gd")
const BattleCardDragSourceScript = preload("res://scripts/battle_card_drag_source.gd")
const CompactCardView = preload("res://scripts/compact_card_view.gd")
const SolitaireRules = preload("res://scripts/solitaire_rules.gd")
const BattleSetup = preload("res://scripts/battle_setup.gd")
const BattleBoardLayoutScript = preload("res://scripts/battle_board_layout.gd")
const BattleFilesLayoutScript = preload("res://scripts/battle_files_layout.gd")
const BattleEnemyView = preload("res://scripts/battle_enemy_view.gd")
const BattleIndicatorBadge = preload("res://scripts/battle_indicator_badge.gd")
const BattleHPBar = preload("res://scripts/battle_hp_bar.gd")
const CardBackTexture = preload("res://assets/card-back-basic.png")
const BattleFileDiscardWarning = preload("res://scripts/battle_file_discard_warning.gd")
const BattleHandFanScript = preload("res://scripts/battle_hand_fan.gd")
const BattleDrawPresentationScript = preload("res://scripts/battle_draw_presentation.gd")
const BattleCardPresentationScript = preload("res://scripts/battle_card_presentation.gd")
const BattleForgePresentationScript = preload("res://scripts/battle_forge_presentation.gd")
const CardTooltipControllerScript = preload("res://scripts/card_tooltip_controller.gd")
const TooltipBindings = preload("res://scripts/tooltip_bindings.gd")
const StickerArtScript = preload("res://scripts/sticker_art.gd")
const DeckEditionList = preload("res://scripts/deck_edition_list.gd")
const BattleFreePlayDrop = preload("res://scripts/battle_free_play_drop.gd")
const BattleChoiceFocus = preload("res://scripts/battle_choice_focus.gd")
const BattleKeyboardDrag = preload("res://scripts/battle_keyboard_drag.gd")
const BattleHoldGuide = preload("res://scripts/battle_hold_guide.gd")
const BattleFileChoiceInput = preload("res://scripts/battle_file_choice_input.gd")
const BattleEnergyOrbScript = preload("res://scripts/battle_energy_orb.gd")
const BattleEnemyPortraitScript = preload("res://scripts/battle_enemy_portrait.gd")
const BattleDefenseShieldScript = preload("res://scripts/battle_defense_shield.gd")
const CardKeywords = preload("res://scripts/card_keywords.gd")
const CardDescriptionText = preload("res://scripts/card_description_text.gd")
const CardHoverPreview = preload("res://scripts/card_hover_preview.gd")
const BattleCardPreview = preload("res://scripts/battle_card_preview.gd")
const CurrencyGlyphArt = preload("res://scripts/currency_glyph_art.gd")
const NonmodalTerrainRules = preload("res://scripts/nonmodal_terrain_rules.gd")

const COLOR_BG := Color("#111512")
const COLOR_PANEL := Color("#1b201d")
const COLOR_PANEL_HIGHLIGHT := Color("#282e2a")
const COLOR_BATTLE_FELT := Color("#263d35")
const COLOR_BORDER := Color("#676a5a")
const COLOR_TEXT := Color("#e8e5dd")
const COLOR_MUTED := Color("#a7aa9f")
const COLOR_GOLD := Color("#f0c646")
const COLOR_ORANGE := Color("#ef8129")
const COLOR_RED := Color("#b43f4a")
const COLOR_CARD := Color("#e1dfd8")
const WEB_UI_FONT: FontFile = preload("res://assets/fonts/PretendardVariable.woff2")
const RUN_SAVE_PATH := "user://run_state.save"
const BATTLE_FLEE_HP_COST := 5
const SKIP_REGION_ZERO := true
const SETTINGS_PATH := "user://settings.cfg"
const INVENTORY_CAPACITY := 12
const MAX_OWNED_DECKS := 3
const DEBUG_MAX_OWNED_DECKS := 100
# File cards retain their hand-card scale, with 27px exposed per layer.
const PILE_CARD_WIDTH := 133.1
const PILE_CARD_HEIGHT := 187.0
const PILE_CARD_SCALE := 0.89
const CardVisualScale = preload("res://scripts/card_visual_scale.gd")
const PILE_STACK_OFFSET := 27.0
var run_save_path := RUN_SAVE_PATH
var run_state: Dictionary = {}
var battle_state: Dictionary = {}
var screen_name := "title"
var selected_source: Dictionary = {}
var selected_battle_hand_card_id := -1
var battle_hand_card_widgets: Dictionary = {}
var battle_keyboard_drag := BattleKeyboardDrag.new()
var battle_play_queue := preload("res://scripts/battle_play_queue.gd").new()
var battle_draw_presentation := BattleDrawPresentationScript.new()
var battle_card_presentation := BattleCardPresentationScript.new()
var battle_forge_presentation := BattleForgePresentationScript.new()
var card_info_tooltip := CardTooltipControllerScript.new()
var battle_turn_resolving := false
var battle_session_generation := 0
var battle_turn_presentation := BattleTurnPresentation.new()
var battle_enemy_widgets: Dictionary = {}
var active_battle_player_hp: ProgressBar
var active_battle_player_hp_text: Label
var active_battle_energy_orb: Control
var active_battle_stars_container: Control
var battle_temporary_stars_hidden_for_turn: Dictionary = {}
var active_battle_defense_strip: HBoxContainer
var battle_pile_widgets: Array[Control] = []
var active_battle_hand_area: Control
var active_battle_play_area: Control
var active_battle_end_button: Button
var active_battle_flee_button: Button
var battle_flee_hold := RunResetHoldScript.new()
var active_battle_flee_progress: MapHudStyle.HoldProgress
var battle_free_play_drop := BattleFreePlayDrop.new()
var battle_piles_scroll: ScrollContainer
var active_card_hover_preview: Control
var extraction_ticket_mode := false
var extraction_ticket_source := "inventory"
var extraction_ticket_id := ""
var deck_editor_session_active := false
var deck_editor_selected_deck_id := ""
var deck_editor_origins_by_card_id: Dictionary = {}
var deck_editor_high_rarity_return_area_by_card_id: Dictionary = {}
var deck_editor_pending_removals: Array[Dictionary] = []
var deck_editor_effect_started_usec := -1
var safe_area_unlock_pending_animation := false
var map_camera_center := Vector2(106.5, 0.5)
var map_visual_motion: RefCounted = MapVisualMotion.new()
var map_leap_altar_appearances: Dictionary = {}
var map_debug_controller := MapDebugControllerScript.new()
var map_visual_motion_seed := -1
var pending_map_camera_duration_ms := 0.0
var map_zoom := 85.0
var active_map_view: Control
var _map_hud: Dictionary = {}
var active_map_surface: Control
var active_map_deck_selector_host: Control
var active_map_deck_selector: Button
var active_map_wait_button: Button
var active_map_wait_notice: Control
var active_map_deck_preview: Control
var map_deck_preview_position := Vector2i(-1, -1)
var map_deck_preview_anchor := Rect2()
var pending_map_deck_preview_position := Vector2i(-1, -1)
var pending_map_deck_preview_anchor := Rect2()
var map_deck_preview_hover_remaining := -1.0
var pointer_position := Vector2.ZERO
const TOUCH_INSPECTION_DELAY := 0.42
const TOUCH_INSPECTION_SLOP := 9.0
var _inspection_touches := {}
var _inspection_touch_index := -1
var _inspection_touch_origin := Vector2.ZERO
var _inspection_generation := 0
var _inspection_queued := false
var _touch_tooltip_anchor: WeakRef
var map_encounter_generation := 0
var map_settings_overlay
var run_reset_hold := RunResetHoldScript.new()
var active_restart_progress: MapHudStyle.HoldProgress
var active_battle_give_up_button: Button
var active_floating_give_up_button: Button
var player_name_setup_overlay: Control
var deck_editor_overlay: Control
var gold_popup_pending := 0
const AUTO_TRAVEL_FRAME_BUDGET_USEC := 16000
var auto_travel_active := false
var auto_travel_path: Array[Vector2i] = []
var auto_travel_route_needs_refresh := false
var auto_travel_step_in_progress := false
var auto_travel_defer_commit := false
var auto_travel_dirty_save := false
var auto_travel_progress: Dictionary = {}
var auto_explore_surveyed_rooms: Dictionary = {}
var auto_explore_capture_history: Array[Dictionary] = []
var auto_explore_capture_session: Dictionary = {}
var auto_explore_capture_seed := -1
var auto_explore_capture_steps := 0
var auto_explore_capture_written := false
var auto_explore_capture_path := "user://auto_explore_cross_session_capture.save"
var map_travel_active := false
var map_travel_path: Array[Vector2i] = []
var map_travel_target := Vector2i(-1, -1)
var map_travel_step_in_progress := false
var map_travel_gate_request: Dictionary = {}
var map_ping_position := Vector2i(-1, -1)
var map_ping_label := ""
var sticker_service_controller := StickerServiceControllerScript.new()
var special_terrain_controller := SpecialTerrainControllerScript.new()
var pending_portal_type := ""
var map_deck_selector_position_ratio := Vector2(-1.0, -1.0)
var battle_deck_check_enabled := true
var map_hud_theme := MapHudStyle.DEFAULT_THEME
var active_map_top_hud: Control
var pending_battle_deck_id := ""
var pending_battle_enemy_position := Vector2i(-1, -1)
var battle_card_ledger_open := ""
var blue_tooltip_theme: Theme
var battle_card_name_font: FontVariation
var battle_card_cost_font: Font
var battle_card_body_font: FontVariation
var battle_card_emphasis_font: FontVariation
var deck_editor_card_name_font: FontVariation
var map_currency_font: FontVariation
var map_health_font: Font
var map_control_font: Font
var run_map_generation_job: RefCounted

const FloorDeckGeneration = preload("res://scripts/floor_deck_generation.gd")
const SafeAreaLockBadge = preload("res://scripts/safe_area_lock_badge.gd")
const PlayerTileArt = preload("res://scripts/player_tile_art.gd")
const MapGateRules = preload("res://scripts/map_gate_rules.gd")
const GateGlyphArt = preload("res://scripts/gate_glyph_art.gd")
var active_portal_warning_modal: Control
var active_battle_deck_check_modal: Control
var active_gate_modal: Control
var active_gate_hover_tooltip: Control
var gate_hover_anchor := Rect2()
var gate_hover_position := Vector2i(-1, -1)
var gate_hover_pinned := false
var pending_safe_leave_confirmed := false
var _ui_glyph_warm_chars: Array[String] = []
var _ui_glyph_warm_index := 0
var _ui_glyph_warm_box: Control
var game_audio := GameAudio.new()
var title_transition_active := false


func _ready() -> void:
	if not OS.has_feature("web"):
		DisplayServer.window_set_title("RUINFALL")
	get_viewport().size_changed.connect(_clear_map_deck_preview)
	get_viewport().size_changed.connect(card_info_tooltip.clear)
	_install_theme()
	_load_settings()
	game_audio.setup(self)
	_start_ui_glyph_prewarm()
	if get_tree().has_meta("resume_after_f5"):
		get_tree().remove_meta("resume_after_f5")
		_load_saved_run()
	else:
		_show_title()


func _start_ui_glyph_prewarm() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var sample := "설정 닫기 전투 전 덱 확인 전투에 들어가기 전에 사용할 덱을 확인합니다. 단축키 안내 전투 연출 속도 보통 빠르게 매우 빠르게 "
	for row in RunShortcutsScript.rows():
		sample += str(row[0]) + " " + str(row[1]) + " "
	var seen: Dictionary = {}
	_ui_glyph_warm_chars.clear()
	for i in range(sample.length()):
		var ch := sample.substr(i, 1)
		if ch != " " and not seen.has(ch):
			seen[ch] = true
			_ui_glyph_warm_chars.append(ch)
	_ui_glyph_warm_index = 0
	if is_instance_valid(_ui_glyph_warm_box):
		_ui_glyph_warm_box.queue_free()
	_ui_glyph_warm_box = Control.new()
	_ui_glyph_warm_box.name = "UiGlyphPrewarmHost"
	_ui_glyph_warm_box.size = Vector2(1, 1)
	_ui_glyph_warm_box.clip_contents = true
	_ui_glyph_warm_box.modulate = Color(1.0, 1.0, 1.0, 0.002)
	_ui_glyph_warm_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui_glyph_warm_box)


func _tick_ui_glyph_prewarm() -> void:
	if _ui_glyph_warm_index >= _ui_glyph_warm_chars.size():
		if is_instance_valid(_ui_glyph_warm_box):
			_ui_glyph_warm_box.queue_free()
			_ui_glyph_warm_box = null
		return
	if not is_instance_valid(_ui_glyph_warm_box) or not (screen_name in ["title", "map"]) \
		or auto_travel_active or map_travel_active or is_instance_valid(map_settings_overlay):
		return
	# Warm 1 unique MSDF glyph per idle frame (~4ms) so first-time Settings opens instantaneously.
	var ch := _ui_glyph_warm_chars[_ui_glyph_warm_index]
	_ui_glyph_warm_index += 1
	var lbl := Label.new()
	lbl.text = ch
	_ui_glyph_warm_box.add_child(lbl)
	lbl.queue_free()


func _exit_tree() -> void:
	map_debug_controller.reset()
	if screen_name == "runLoading":
		battle_session_generation += 1
	if run_map_generation_job != null:
		run_map_generation_job.cancel_and_wait()
		run_map_generation_job = null


func _load_settings() -> void:
	var config := ConfigFile.new()
	var settings_error := config.load(SETTINGS_PATH)
	BattleSpeed.load_settings(config)
	game_audio.set_volume(config.get_value("audio", "effects", game_audio.effects_volume))
	game_audio.set_music_volume(config.get_value("audio", "music", game_audio.music_volume))
	if settings_error != OK:
		return
	battle_deck_check_enabled = bool(config.get_value("game", "battle_deck_check_enabled", true))
	map_hud_theme = MapHudStyle.DEFAULT_THEME
	var selector_position: Variant = config.get_value("game", "deck_selector_position_ratio", Vector2(-1, -1))
	if selector_position is Vector2 and selector_position.x >= 0.0 and selector_position.y >= 0.0:
		map_deck_selector_position_ratio = selector_position.clamp(Vector2.ZERO, Vector2.ONE)


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("game", "battle_deck_check_enabled", battle_deck_check_enabled)
	BattleSpeed.save_settings(config)
	config.set_value("audio", "effects", game_audio.effects_volume)
	config.set_value("audio", "music", game_audio.music_volume)
	config.set_value("game", "map_hud_theme", MapHudStyle.DEFAULT_THEME)
	config.set_value("game", "deck_selector_position_ratio", map_deck_selector_position_ratio)
	config.save(SETTINGS_PATH)


func _open_map_settings() -> void:
	_clear_map_deck_preview()
	if is_instance_valid(active_map_view):
		active_map_view.clear_enemy_hover()
	if is_instance_valid(map_settings_overlay):
		return
	map_settings_overlay = MapSettingsPanel.new()
	map_settings_overlay.configure(battle_deck_check_enabled, BattleSpeed.preset, game_audio.effects_volume, game_audio.music_volume)
	map_settings_overlay.music_changed.connect(game_audio.set_music_volume)
	map_settings_overlay.volume_changed.connect(game_audio.set_volume)
	map_settings_overlay.volume_committed.connect(func():
		_save_settings()
		game_audio.effect("pickup")
	)
	map_settings_overlay.close_requested.connect(_close_map_settings_overlay)
	map_settings_overlay.battle_deck_check_changed.connect(_on_battle_deck_check_changed)
	map_settings_overlay.battle_animation_speed_changed.connect(_on_battle_animation_speed_changed)
	add_child(map_settings_overlay)


func _close_map_settings_overlay() -> void:
	if is_instance_valid(map_settings_overlay):
		map_settings_overlay.queue_free()
	map_settings_overlay = null


func _on_battle_deck_check_changed(enabled: bool) -> void:
	battle_deck_check_enabled = enabled
	_save_settings()


func _on_battle_animation_speed_changed(preset: String) -> void:
	BattleSpeed.select(preset)
	_save_settings()




func _input(event: InputEvent) -> void:
	if title_transition_active:
		get_viewport().set_input_as_handled()
		return
	if not (screen_name in ["title", "defeat"]) and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F5:
		get_viewport().set_input_as_handled()
		_reload_last_save()
		return
	_handle_touch_inspection_input(event)
	if screen_name == "battleFlee":
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		map_debug_controller.trace_toolbar_pointer_release(self, event)
	if (event is InputEventMouseButton and event.pressed) \
			or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		card_info_tooltip.clear()
		if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
				and (gate_hover_anchor.has_point(event.position) or _gate_hover_panel_contains(event.position))):
			_hide_gate_hover_tooltip()
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		pointer_position = event.position
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		run_reset_hold.stop("pointer")
		battle_flee_hold.stop("pointer")
	if event is InputEventKey and not event.pressed:
		if event.keycode == KEY_R:
			run_reset_hold.stop("shortcut")
		elif event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			run_reset_hold.stop("buttonKeyboard")
	if event is InputEventKey and event.pressed and not event.echo:
		var focus_owner := get_viewport().gui_get_focus_owner()
		var text_focused := focus_owner is LineEdit or focus_owner is TextEdit or focus_owner is OptionButton
		if event.keycode == KEY_R and not (screen_name in ["title", "runLoading", "battleFlee"]) \
				and not title_transition_active and not text_focused and not is_instance_valid(player_name_setup_overlay):
			run_reset_hold.start("shortcut")
			get_viewport().set_input_as_handled()
			return
		if not text_focused and not is_instance_valid(player_name_setup_overlay) \
			and not is_instance_valid(map_settings_overlay) \
			and not is_instance_valid(active_gate_modal) \
			and not is_instance_valid(map_debug_controller.active_card_catalog):
			if screen_name == "battleDeckCheck" and is_instance_valid(active_battle_deck_check_modal):
				if event.keycode in [KEY_LEFT, KEY_UP]:
					_step_battle_deck_preview(-1)
					get_viewport().set_input_as_handled()
					return
				if event.keycode in [KEY_RIGHT, KEY_DOWN]:
					_step_battle_deck_preview(1)
					get_viewport().set_input_as_handled()
					return
				if event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
					_confirm_battle_deck()
					get_viewport().set_input_as_handled()
					return
			if screen_name == "map" and event.keycode == KEY_B and not auto_travel_active and not map_travel_active:
				map_debug_controller.count_activation(self)
				get_viewport().set_input_as_handled()
				return
			if screen_name == "deck" and event.keycode in [KEY_I, KEY_TAB, KEY_ENTER, KEY_KP_ENTER]:
				_show_map()
				get_viewport().set_input_as_handled()
				return
			if screen_name == "map" and event.keycode in [KEY_I, KEY_TAB] \
				and not auto_travel_active and not map_travel_active:
				_show_deck()
				get_viewport().set_input_as_handled()
				return
	if event is InputEventMouseButton and event.pressed:
		if not is_instance_valid(active_map_deck_preview) \
			or not active_map_deck_preview.contains_global_point(event.position):
			_cancel_pending_map_deck_preview()
	if is_instance_valid(active_map_deck_preview):
		if event is InputEventMouseMotion:
			_request_map_deck_preview_clear()
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			_clear_map_deck_preview()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.pressed \
			and not active_map_deck_preview.contains_global_point(event.position):
			_clear_map_deck_preview()
	if screen_name == "encounter":
		get_viewport().set_input_as_handled()
		return
	if screen_name != "battle" or is_instance_valid(player_name_setup_overlay):
		return
	if (event is InputEventMouseMotion or event is InputEventScreenDrag) \
			and is_instance_valid(active_battle_flee_button) \
			and not active_battle_flee_button.get_global_rect().has_point(event.position):
		battle_flee_hold.stop("pointer")
	if battle_draw_presentation.active and not battle_play_queue.accepting(self):
		if (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag) \
				and is_instance_valid(active_battle_flee_button) \
				and active_battle_flee_button.get_global_rect().has_point(event.position):
			return
		get_viewport().set_input_as_handled()
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return
	if BattleFileChoiceInput.handle_input(event, self) or battle_keyboard_drag.handle_input(event, self):
		get_viewport().set_input_as_handled()


func _reload_last_save() -> void:
	if not FileAccess.file_exists(run_save_path):
		var dialog := AcceptDialog.new()
		dialog.title = "저장점 불러오기"
		dialog.dialog_text = "불러올 저장점이 없습니다."
		dialog.confirmed.connect(dialog.queue_free)
		dialog.canceled.connect(dialog.queue_free)
		add_child(dialog)
		dialog.popup_centered()
		return
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	battle_draw_presentation.invalidate()
	get_tree().set_meta("resume_after_f5", true)
	var error := get_tree().reload_current_scene()
	if error != OK:
		get_tree().remove_meta("resume_after_f5")
		push_error("마지막 저장점을 불러오지 못했습니다: %s" % error_string(error))


func _handle_touch_inspection_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			pointer_position = event.position
			_clear_touch_tooltip()
			if is_instance_valid(active_map_view) and active_map_view.touch_preview_active \
					and not (is_instance_valid(active_map_deck_preview) \
						and active_map_deck_preview.contains_global_point(event.position)):
				active_map_view.clear_touch_preview()
				_clear_map_deck_preview()
				if not gate_hover_anchor.has_point(event.position):
					_hide_gate_hover_tooltip()
			_cancel_touch_inspection()
			if _inspection_touches.is_empty():
				_inspection_touch_index = event.index
				_inspection_touch_origin = event.position
			_inspection_touches[event.index] = true
		else:
			_inspection_touches.erase(event.index)
			if event.index == _inspection_touch_index:
				_cancel_touch_inspection()
	elif event is InputEventScreenDrag and event.index == _inspection_touch_index:
		if _inspection_touch_origin.distance_to(event.position) > TOUCH_INSPECTION_SLOP:
			_cancel_touch_inspection()
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and _inspection_touches.is_empty():
		_clear_touch_tooltip()
		if is_instance_valid(active_map_view) and active_map_view.touch_preview_active:
			active_map_view.clear_touch_preview()
			_hide_gate_hover_tooltip()


func _queue_touch_inspection(index: int, action: Callable) -> void:
	if index != _inspection_touch_index or _inspection_queued:
		return
	_inspection_queued = true
	var generation := _inspection_generation
	await get_tree().create_timer(TOUCH_INSPECTION_DELAY, true, false, true).timeout
	if generation != _inspection_generation or not action.is_valid() or get_viewport().gui_is_dragging():
		return
	if screen_name == "map" and (auto_travel_active or map_travel_active):
		return
	action.call()


func _cancel_touch_inspection() -> void:
	_inspection_generation += 1
	_inspection_touch_index = -1
	_inspection_queued = false


func _show_touch_tooltip(source_ref: WeakRef) -> void:
	var source := source_ref.get_ref() as Control
	if not is_instance_valid(source) or not source.is_visible_in_tree() or source.is_queued_for_deletion():
		return
	var kind := str(source.get_meta(TooltipBindings.KIND_META, ""))
	var payload: Variant = source.get_meta(TooltipBindings.PAYLOAD_META)
	_touch_tooltip_anchor = source_ref
	if kind == "keyword" and payload is Dictionary:
		var inside_deck_preview := is_instance_valid(active_map_deck_preview) and active_map_deck_preview.is_ancestor_of(source)
		_show_card_hover_preview(source, payload, not inside_deck_preview, true)
	else:
		_present_info_tooltip(kind, payload, source, true)


func _clear_touch_tooltip() -> void:
	if _touch_tooltip_anchor == null:
		return
	_touch_tooltip_anchor = null
	_hide_card_hover_preview()
	card_info_tooltip.clear()


func _unhandled_key_input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if key_event == null:
		return
	if is_instance_valid(player_name_setup_overlay):
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(active_gate_modal):
		if key_event.pressed and key_event.keycode == KEY_ESCAPE:
			_close_gate_modal()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(map_settings_overlay):
		if key_event.pressed and key_event.keycode == KEY_ESCAPE:
			_close_map_settings_overlay()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(map_debug_controller.active_card_catalog):
		get_viewport().set_input_as_handled()
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit or focused is OptionButton:
		return
	if not key_event.pressed:
		return
	# Map movement follows OS key repeats, as in the browser, with no separate frame timer.
	if key_event.echo and not (screen_name == "map" and key_event.keycode in [
		KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_W, KEY_A, KEY_S, KEY_D,
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_6, KEY_7, KEY_8, KEY_9,
		KEY_KP_7, KEY_KP_8, KEY_KP_9,
		KEY_KP_4, KEY_KP_6, KEY_KP_1, KEY_KP_2, KEY_KP_3,
	]):
		return
	if screen_name == "battle" and key_event.keycode == KEY_SPACE \
		and not key_event.alt_pressed and not key_event.ctrl_pressed and not key_event.meta_pressed:
		_sort_battle_hand()
		get_viewport().set_input_as_handled()
		return
	if screen_name == "battle" and key_event.keycode == KEY_E:
		_end_turn()
		get_viewport().set_input_as_handled()
		return
	if screen_name == "battle" and key_event.keycode in [KEY_ENTER, KEY_KP_ENTER] \
			and not key_event.alt_pressed and not key_event.ctrl_pressed and not key_event.meta_pressed \
			and int(battle_state.get("pending_discard_count", 0)) > 0 \
			and selected_battle_hand_card_id >= 0:
		selected_battle_hand_card_id = -1
		_show_battle()
		get_viewport().set_input_as_handled()
		return
	if screen_name == "battle" and key_event.keycode in [KEY_ENTER, KEY_KP_ENTER] \
		and not key_event.alt_pressed and not key_event.ctrl_pressed and not key_event.meta_pressed \
		and selected_battle_hand_card_id >= 0 and _battle_drop_available():
		var card := _battle_hand_card(selected_battle_hand_card_id)
		if not card.is_empty() and CardUse.is_playable(card):
			if _card_can_target_enemy(card):
				battle_state["message"] = "%s: 적용할 적을 선택하세요." % str(card.get("name", "카드"))
				_show_battle()
			else:
				_play_card(selected_battle_hand_card_id)
		get_viewport().set_input_as_handled()
		return
	if key_event.keycode == KEY_ESCAPE:
		if screen_name == "map" and auto_travel_active:
			_stop_auto_travel("자동 탐사를 멈췄습니다.")
		elif screen_name == "battle":
			return
		elif screen_name == "portalWarning":
			_cancel_map_warning_modal()
		elif screen_name in ["deck", "inventory", "stickerService", "stickerServiceResult", "specialTerrain"]:
			_show_map()
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if screen_name != "map":
		return
	var movement := {
		KEY_UP: Vector2i(0, -1),
		KEY_DOWN: Vector2i(0, 1),
		KEY_LEFT: Vector2i(-1, 0),
		KEY_RIGHT: Vector2i(1, 0),
		KEY_W: Vector2i(0, -1),
		KEY_A: Vector2i(-1, 0),
		KEY_S: Vector2i(0, 1),
		KEY_D: Vector2i(1, 0),
		KEY_7: Vector2i(-1, -1),
		KEY_8: Vector2i(0, -1),
		KEY_9: Vector2i(1, -1),
		KEY_4: Vector2i(-1, 0),
		KEY_6: Vector2i(1, 0),
		KEY_1: Vector2i(-1, 1),
		KEY_2: Vector2i(0, 1),
		KEY_3: Vector2i(1, 1),
		KEY_KP_7: Vector2i(-1, -1),
		KEY_KP_8: Vector2i(0, -1),
		KEY_KP_9: Vector2i(1, -1),
		KEY_KP_4: Vector2i(-1, 0),
		KEY_KP_6: Vector2i(1, 0),
		KEY_KP_1: Vector2i(-1, 1),
		KEY_KP_2: Vector2i(0, 1),
		KEY_KP_3: Vector2i(1, 1),
	}
	if movement.has(key_event.keycode):
		auto_travel_active = false
		auto_travel_path.clear()
		auto_travel_progress.clear()
		_clear_map_travel()
		_try_move(run_state["position"] + movement[key_event.keycode], not key_event.echo)
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_O:
		if key_event.echo:
			return
		if auto_travel_active:
			_stop_auto_travel("자동 탐사를 멈췄습니다.")
		else:
			_start_auto_travel()
		get_viewport().set_input_as_handled()
	elif auto_travel_active or map_travel_active:
		return
	elif key_event.keycode == KEY_G:
		_quick_pick_up_floor_items()
		get_viewport().set_input_as_handled()
	elif key_event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_GREATER] \
		or (key_event.keycode == KEY_PERIOD and key_event.shift_pressed):
		if key_event.echo:
			return
		auto_travel_active = false
		auto_travel_path.clear()
		auto_travel_progress.clear()
		_use_current_map_tile()
		get_viewport().set_input_as_handled()


func _sort_battle_hand() -> void:
	if battle_turn_resolving or battle_draw_presentation.active \
			or battle_play_queue.busy or not battle_play_queue.entries.is_empty() \
			or not battle_card_ledger_open.is_empty():
		return
	selected_battle_hand_card_id = -1
	var hand: Array = battle_state.get("hand", [])
	if hand.size() >= 2:
		battle_state["hand"] = BattleRules.sort_hand(battle_state, hand)
	_show_battle()


func _process(delta: float) -> void:
	_poll_background_map_generation()
	_tick_ui_glyph_prewarm()
	battle_play_queue.tick(self)
	_update_battle_flee_button()
	if screen_name == "battle" and is_instance_valid(active_battle_flee_progress):
		active_battle_flee_progress.ratio = battle_flee_hold.progress()
		if battle_flee_hold.tick():
			_flee_battle()
			return
	map_debug_controller.sync_toolbar(self)
	card_info_tooltip.refresh_position()
	var reset_ratio := run_reset_hold.progress()
	if screen_name != "title" and reset_ratio > 0.0 and (active_restart_progress == null or not is_instance_valid(active_restart_progress.button)):
		_ensure_floating_give_up_button()
	elif reset_ratio <= 0.0 and is_instance_valid(active_floating_give_up_button):
		if active_restart_progress != null and active_restart_progress.button == active_floating_give_up_button:
			active_restart_progress = null
		active_floating_give_up_button.queue_free()
		active_floating_give_up_button = null
	if is_instance_valid(active_restart_progress):
		active_restart_progress.ratio = reset_ratio
	if run_reset_hold.tick():
		if screen_name == "title":
			_leave_title(_restart_run)
		else:
			_abandon_run()
		return
	_update_map_wait_notice()
	_update_map_deck_selector_host()
	_tick_map_deck_preview_hover(delta)
	sticker_service_controller.tick(self, delta)
	if screen_name != "map" or run_state.is_empty() or is_instance_valid(player_name_setup_overlay):
		_finish_auto_explore_capture("map_unavailable")
		auto_travel_dirty_save = false
		_clear_map_travel()
		return
	if map_travel_active:
		_process_map_travel(delta)
		return
	if not auto_travel_active:
		return
	_process_auto_travel()


func _process_auto_travel() -> void:
	var start_usec := Time.get_ticks_usec()
	var targets := MapTravel.discovery_targets(run_state)
	while auto_travel_active:
		if auto_travel_path.is_empty() or auto_travel_route_needs_refresh:
			auto_travel_path = MapTravel.find_safe_path(
				run_state["map"], run_state["position"], run_state.get("defeated_enemies", []), auto_travel_progress
			)
			auto_travel_route_needs_refresh = false
			if auto_travel_path.is_empty():
				var stop_reason := str(auto_travel_progress.get("stop_reason", "complete"))
				if stop_reason == "blocked":
					_stop_auto_travel("남은 탐사 경로가 적의 인식 범위와 겹쳐 자동 탐사를 멈췄습니다.")
				elif stop_reason == "unsafe":
					_stop_auto_travel("현재 위치가 안전하지 않아 자동 탐사를 멈췄습니다.")
				else:
					_stop_auto_travel("안전하게 탐사할 수 있는 곳과 골드를 모두 확인했습니다." if RunEconomy.GOLD_ENABLED \
						else "안전하게 탐사할 수 있는 곳을 모두 확인했습니다.")
				return
		var current: Vector2i = run_state["position"]
		var next_position: Vector2i = auto_travel_path[0]
		if not MapTravel.is_safe_known_tile(run_state["map"], next_position, current,
			run_state.get("defeated_enemies", []), auto_travel_progress):
			_stop_auto_travel("blocked")
			return
		if _is_live_map_enemy(next_position):
			_stop_auto_travel("blocked")
			return
		auto_travel_path.pop_front()
		auto_travel_step_in_progress = true
		auto_travel_defer_commit = true
		_try_move(next_position)
		auto_travel_defer_commit = false
		auto_travel_step_in_progress = false
		if run_state.get("position") != current and not auto_explore_capture_session.is_empty():
			auto_explore_capture_steps += 1
		# The browser refreshes progress at every step, even along a committed route.
		# Keep that route in progress, but record the new position and retire stale goals.
		auto_travel_route_needs_refresh = true
		if screen_name != "map":
			_finish_auto_explore_capture("left_map")
			auto_travel_active = false
			auto_travel_dirty_save = false
			auto_travel_path.clear()
			return
		if run_state.get("position") == current:
			_stop_auto_travel("blocked")
			return
		if MapTravel.discovered(run_state["map"], targets):
			_stop_auto_travel("discovery")
			return
		# Yield on unusually long searches without animating intermediate steps.
		if Time.get_ticks_usec() - start_usec >= AUTO_TRAVEL_FRAME_BUDGET_USEC:
			return


func _flush_auto_travel_save() -> void:
	if not auto_travel_dirty_save:
		return
	auto_travel_dirty_save = false
	_save_run()


func _start_auto_travel() -> void:
	_ensure_auto_explore_capture_seed()
	_flush_auto_travel_save()
	_clear_map_travel()
	auto_travel_active = true
	auto_travel_path.clear()
	auto_travel_progress = MapTravel.create_auto_explore_progress()
	# Keep surveys across O sessions and interruptions; routes and threats are fresh.
	auto_travel_progress["surveyed_rooms"] = auto_explore_surveyed_rooms
	auto_travel_route_needs_refresh = false
	auto_explore_capture_steps = 0
	auto_explore_capture_session = {
		"start": run_state.get("position", MapRules.START),
		"seen_before": run_state.get("map", {}).get("seen", {}).size(),
		"gold_before": _auto_explore_remaining_gold(run_state.get("map", {})),
	}
	_refresh_map_after_turn()


func _stop_auto_travel(message: String) -> void:
	var stop_reason := str(auto_travel_progress.get("stop_reason", ""))
	_finish_auto_explore_capture(stop_reason if not stop_reason.is_empty() else message)
	auto_travel_active = false
	auto_travel_path.clear()
	auto_travel_progress.clear()
	_clear_map_travel()
	if screen_name == "map":
		_flush_auto_travel_save()
		_refresh_map_after_turn()
		call_deferred("_focus_map_on_player")
	else:
		auto_travel_dirty_save = false


func _ensure_auto_explore_capture_seed() -> void:
	var seed_value := int(run_state.get("map_seed", -1))
	if seed_value == auto_explore_capture_seed:
		return
	_reset_auto_explore_capture(seed_value)


func _reset_auto_explore_capture(seed_value: int = -1) -> void:
	# This lifecycle reset is called for a new run, loading a run, or a new map seed.
	auto_explore_surveyed_rooms.clear()
	auto_explore_capture_history.clear()
	auto_explore_capture_session.clear()
	auto_explore_capture_steps = 0
	auto_explore_capture_seed = seed_value
	auto_explore_capture_written = false


func _auto_explore_remaining_gold(map_data: Dictionary) -> int:
	var total := 0
	for amount in RunEconomy.gold_piles(map_data).values():
		total += maxi(int(amount), 0)
	return total


func _finish_auto_explore_capture(stop_reason: String) -> void:
	if auto_explore_capture_session.is_empty() or run_state.is_empty():
		return
	var map_data: Dictionary = run_state.get("map", {})
	auto_explore_capture_session["end"] = run_state.get("position", MapRules.START)
	auto_explore_capture_session["steps"] = auto_explore_capture_steps
	auto_explore_capture_session["seen_after"] = map_data.get("seen", {}).size()
	auto_explore_capture_session["gold_after"] = _auto_explore_remaining_gold(map_data)
	auto_explore_capture_session["stop_reason"] = stop_reason
	auto_explore_capture_history.append(auto_explore_capture_session.duplicate(true))
	while auto_explore_capture_history.size() > 12:
		auto_explore_capture_history.pop_front()
	auto_explore_capture_session.clear()
	if auto_explore_capture_written or not _auto_explore_capture_has_stall_cycle():
		return
	var file := FileAccess.open(auto_explore_capture_path, FileAccess.WRITE)
	if file == null:
		push_warning("자동 탐사 반복 캡처 파일을 쓰지 못했습니다: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_var({"map_seed": auto_explore_capture_seed,
		"run_state": run_state.duplicate(true),
		"sessions": auto_explore_capture_history.duplicate(true)}, false)
	file.close()
	auto_explore_capture_written = true
	print("AUTO_EXPLORE_REPEAT_CAPTURE=" + ProjectSettings.globalize_path(auto_explore_capture_path))


func _auto_explore_session_made_no_progress(session: Dictionary) -> bool:
	return int(session.get("steps", 0)) > 0 \
		and int(session.get("seen_after", 0)) == int(session.get("seen_before", 0)) \
		and int(session.get("gold_after", 0)) == int(session.get("gold_before", 0))


func _auto_explore_capture_has_stall_cycle() -> bool:
	var count := auto_explore_capture_history.size()
	if count >= 2:
		var first: Dictionary = auto_explore_capture_history[count - 2]
		var second: Dictionary = auto_explore_capture_history[count - 1]
		if _auto_explore_session_made_no_progress(first) and _auto_explore_session_made_no_progress(second) \
			and first.get("start") == second.get("start") and first.get("end") == second.get("end"):
			return true
	if count >= 3:
		var cycle_first: Dictionary = auto_explore_capture_history[count - 3]
		var cycle_second: Dictionary = auto_explore_capture_history[count - 2]
		var cycle_third: Dictionary = auto_explore_capture_history[count - 1]
		if _auto_explore_session_made_no_progress(cycle_first) \
			and _auto_explore_session_made_no_progress(cycle_second) \
			and _auto_explore_session_made_no_progress(cycle_third) \
			and cycle_first.get("start") == cycle_third.get("start") \
			and cycle_first.get("end") == cycle_third.get("end") \
			and cycle_first.get("end") == cycle_second.get("start") \
			and cycle_second.get("end") == cycle_third.get("start"):
			return true
	return false


func _map_travel_route_still_valid(current: Vector2i) -> bool:
	if map_travel_path.size() < 2 or map_travel_path[0] != current or map_travel_path.back() != map_travel_target:
		return false
	var map_data: Dictionary = run_state.get("map", {})
	var seen: Dictionary = map_data.get("seen", {})
	var defeated: Array = run_state.get("defeated_enemies", [])
	var known_enemies: Dictionary = {}
	for enemy_pos in MapTravel._known_travel_enemy_positions(map_data, defeated):
		known_enemies[enemy_pos] = true
	for index in range(1, map_travel_path.size()):
		var cell: Vector2i = map_travel_path[index]
		if not seen.has(cell) or not MapRules.is_walkable(map_data, cell) or MapRules.is_closed_gate_tile(map_data, cell):
			return false
		if index < map_travel_path.size() - 1 and known_enemies.has(cell):
			return false
	return true


func _begin_map_travel(route: Array[Vector2i]) -> void:
	map_travel_active = true
	map_travel_path = route
	map_travel_target = route.back()
	_refresh_map_after_turn()


func _clear_map_travel() -> void:
	map_travel_active = false
	map_travel_path.clear()
	map_travel_target = Vector2i(-1, -1)
	map_travel_gate_request = {}


func _finish_map_travel(arrived: bool, moved: bool) -> void:
	var gate_request := map_travel_gate_request
	_clear_map_travel()
	_flush_auto_travel_save()
	if moved or not arrived:
		_refresh_map_after_turn()
		if moved:
			call_deferred("_focus_map_on_player")
	else:
		_refresh_map_travel_controls()
	if not gate_request.is_empty():
		if arrived:
			_resolve_gate_option(gate_request["position"], gate_request["option"])
		else:
			_show_gate_misfire()


func _process_map_travel(_delta: float) -> void:
	if not map_travel_active:
		return
	var targets := MapTravel.discovery_targets(run_state)
	var moved_this_frame := false
	while map_travel_active:
		var current: Vector2i = run_state["position"]
		if current == map_travel_target:
			_finish_map_travel(true, moved_this_frame)
			return
		if not moved_this_frame and not _map_travel_route_still_valid(current):
			var defeated: Array = run_state.get("defeated_enemies", [])
			if map_travel_gate_request.is_empty():
				map_travel_path = MapTravel.find_enemy_avoiding_route(run_state["map"], current, map_travel_target, defeated)
			else:
				map_travel_path = MapTravel.find_gate_approach_route(run_state["map"], current,
					map_travel_gate_request["position"], defeated)
				if map_travel_path.size() == 1:
					_finish_map_travel(true, moved_this_frame)
					return
				if not map_travel_path.is_empty():
					map_travel_target = map_travel_path.back()
		if map_travel_path.size() < 2 or _is_live_map_enemy(map_travel_path[1]) \
				or MapRules.is_closed_gate_tile(run_state["map"], map_travel_path[1]):
			_finish_map_travel(false, moved_this_frame)
			return
		var next_position: Vector2i = map_travel_path[1]
		map_travel_path.pop_front()
		map_travel_step_in_progress = true
		auto_travel_defer_commit = true
		_try_move(next_position)
		auto_travel_defer_commit = false
		map_travel_step_in_progress = false
		if run_state.get("position") != current:
			moved_this_frame = true
		if screen_name != "map":
			_clear_map_travel()
			auto_travel_dirty_save = false
			_refresh_map_travel_controls()
			return
		if MapTravel.discovered(run_state["map"], targets):
			map_travel_gate_request.clear()
			_finish_map_travel(false, moved_this_frame)
			return
		if run_state["position"] == map_travel_target:
			_finish_map_travel(true, moved_this_frame)
			return
		if run_state.get("position") == current:
			_finish_map_travel(false, moved_this_frame)
			return


func _refresh_map_travel_controls() -> void:
	var traveling := auto_travel_active or map_travel_active
	for control in [active_map_wait_button]:
		if is_instance_valid(control):
			control.disabled = traveling


func _install_theme() -> void:
	var game_theme := Theme.new()
	game_theme.default_font = WEB_UI_FONT
	game_theme.default_font_size = 16
	game_theme.set_font("font", "TooltipLabel", CardTypefaces.font("tooltip_body", 400))
	theme = game_theme
	var card_font: FontFile = preload("res://assets/fonts/PretendardVariable.woff2")
	# Godot ignores the string "wght" key; resolve the OpenType tag numerically.
	var card_font_weight_axis := TextServerManager.get_primary_interface().name_to_tag("wght")
	map_currency_font = FontVariation.new()
	map_currency_font.base_font = card_font
	map_currency_font.variation_opentype = {card_font_weight_axis: 700.0}
	map_health_font = _web_weight_font(card_font, card_font_weight_axis, 800)
	map_control_font = _web_weight_font(card_font, card_font_weight_axis, 700)
	battle_card_name_font = CardTypefaces.font("name", 700)
	battle_card_cost_font = _web_weight_font(card_font, card_font_weight_axis, 800)
	battle_card_body_font = CardTypefaces.font("body", 400)
	battle_card_emphasis_font = CardTypefaces.font("body", 600)
	deck_editor_card_name_font = _web_weight_font(card_font, card_font_weight_axis, 600)
	deck_editor_card_name_font.spacing_glyph = 0
	blue_tooltip_theme = Theme.new()
	var tooltip_style := StyleBoxFlat.new()
	tooltip_style.bg_color = Color("#174b70")
	tooltip_style.border_color = Color("#75b5dd")
	tooltip_style.set_border_width_all(1)
	tooltip_style.set_corner_radius_all(4)
	tooltip_style.content_margin_left = 10
	tooltip_style.content_margin_top = 7
	tooltip_style.content_margin_right = 10
	tooltip_style.content_margin_bottom = 7
	blue_tooltip_theme.set_stylebox("panel", "TooltipPanel", tooltip_style)
	blue_tooltip_theme.set_color("font_color", "TooltipLabel", Color("#f3f7fa"))
	blue_tooltip_theme.set_font_size("font_size", "TooltipLabel", 14)
	blue_tooltip_theme.set_font("font", "TooltipLabel", CardTypefaces.font("tooltip_body", 400))
	RenderingServer.set_default_clear_color(COLOR_BG)


func _web_weight_font(base_font: FontFile, weight_axis: int, weight: int) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = base_font
	font.variation_opentype = {weight_axis: float(weight)}
	return font


func _show_title() -> void:
	game_audio.music("title")
	screen_name = "title"
	_clear_screen()
	var title := TitleScreen.new()
	add_child(title)
	if FileAccess.file_exists(run_save_path):
		title.menu_item("이어하기", _leave_title.bind(_load_saved_run), true)
		var restart := title.menu_item("새 탐험", Callable())
		active_restart_progress = _hold_button_progress(restart, run_reset_hold)
	else:
		title.menu_item("탐험 시작", _leave_title.bind(_start_run), true)
	title.menu_item("설정", _open_map_settings)


func _restart_run() -> void:
	_clear_run_save()
	_start_run()


func _abandon_run() -> void:
	if title_transition_active:
		return
	title_transition_active = true
	run_reset_hold.cancel()
	battle_flee_hold.cancel()
	_clear_map_travel()
	_stop_background_map_generation()
	_reset_auto_explore_capture()
	map_debug_controller.reset()
	map_visual_motion_seed = -1
	pending_map_camera_duration_ms = 0.0
	map_encounter_generation += 1
	battle_session_generation += 1
	battle_turn_resolving = false
	battle_play_queue.reset()
	battle_card_presentation.invalidate()
	battle_draw_presentation.invalidate()
	battle_forge_presentation.on_view_cleared(self)
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	map_ping_position = Vector2i(-1, -1)
	map_ping_label = ""
	selected_battle_hand_card_id = -1
	pending_battle_deck_id = ""
	pending_battle_enemy_position = Vector2i(-1, -1)
	deck_editor_session_active = false
	deck_editor_selected_deck_id = ""
	deck_editor_origins_by_card_id.clear()
	deck_editor_high_rarity_return_area_by_card_id.clear()
	deck_editor_pending_removals.clear()
	_clear_run_save()
	var curtain := ColorRect.new()
	curtain.name = "TitleTransition"
	curtain.color = Color("#050609")
	curtain.modulate.a = 0.0
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	curtain.z_index = 4095
	add_child(curtain, false, Node.INTERNAL_MODE_BACK)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade_out := create_tween().set_trans(Tween.TRANS_SINE)
	fade_out.tween_property(curtain, "modulate:a", 1.0, 0.20)
	game_audio.fade_music(fade_out, false, 0.20)
	await fade_out.finished
	run_state = {}
	battle_state = {}
	_show_title()
	var fade_in := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade_in.tween_property(curtain, "modulate:a", 0.0, 0.36)
	game_audio.fade_music(fade_in, true, 0.36)
	await fade_in.finished
	curtain.queue_free()
	title_transition_active = false


func _ensure_floating_give_up_button() -> void:
	if is_instance_valid(active_floating_give_up_button):
		return
	var button := _map_restart_button()
	button.name = "FloatingGiveUpButton"
	button.focus_mode = Control.FOCUS_NONE
	button.z_index = 400
	add_child(button)
	var button_size := button.get_combined_minimum_size()
	button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	button.offset_top = 10.0
	button.offset_right = -14.0
	button.offset_left = button.offset_right - button_size.x
	button.offset_bottom = button.offset_top + button_size.y
	active_floating_give_up_button = button


func _leave_title(enter: Callable) -> void:
	if title_transition_active or screen_name != "title":
		return
	title_transition_active = true
	run_reset_hold.cancel()
	game_audio.effect("title_enter")
	var curtain := ColorRect.new()
	curtain.name = "TitleTransition"
	curtain.color = Color("#050609")
	curtain.modulate.a = 0.0
	curtain.z_index = 4095
	# Keep the curtain through the map's screen rebuild.
	add_child(curtain, false, Node.INTERNAL_MODE_BACK)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade_out := create_tween().set_trans(Tween.TRANS_SINE)
	fade_out.tween_property(curtain, "modulate:a", 1.0, 0.20)
	game_audio.fade_music(fade_out, false, 0.20)
	await fade_out.finished
	enter.call()
	var fade_in := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade_in.tween_property(curtain, "modulate:a", 0.0, 0.36)
	game_audio.fade_music(fade_in, true, 0.36)
	await fade_in.finished
	curtain.queue_free()
	title_transition_active = false


func _start_run() -> void:
	if screen_name == "runLoading":
		return
	_clear_map_travel()
	_stop_background_map_generation()
	_reset_auto_explore_capture()
	map_debug_controller.reset()
	map_visual_motion_seed = -1
	pending_map_camera_duration_ms = 0.0
	battle_session_generation += 1
	battle_turn_resolving = false
	battle_play_queue.reset()
	map_ping_position = Vector2i(-1, -1)
	map_ping_label = ""
	selected_battle_hand_card_id = -1
	deck_editor_session_active = false
	deck_editor_selected_deck_id = ""
	deck_editor_origins_by_card_id.clear()
	deck_editor_high_rarity_return_area_by_card_id.clear()
	deck_editor_pending_removals.clear()
	var seed_generator := RandomNumberGenerator.new()
	seed_generator.randomize()
	var map_seed := seed_generator.randi()
	var starter_rng := RandomNumberGenerator.new()
	starter_rng.seed = map_seed ^ 0x2b7e1516
	var initial_map := MapRules.create_empty_map(map_seed)
	var start_pos := MapRules.START
	var owned_decks_init: Array[Dictionary] = []
	var active_cards_init: Array[Dictionary] = []
	var next_card_id_init := 1
	var bg_start_region := 1

	if SKIP_REGION_ZERO:
		var deck_a_cards := CardCatalog.create_region_one_starter_deck_a(1, starter_rng)
		var deck_a_name := _random_deck_name(20)
		owned_decks_init = [
			{"id": "starter", "name": deck_a_name, "capacity": 20, "rare_slot_capacity": 0,
				"cards": deck_a_cards.duplicate(true), "editions": []},
		]
		active_cards_init = deck_a_cards
		next_card_id_init = deck_a_cards.size() + 1
		initial_map["generated_regions"][0] = true
		MapRules.generate_region(initial_map, 1, map_seed)
		start_pos = Vector2i(MapRules.START.x, 1 * MapRules.REGION_STRIDE)
		MapRules.ensure_enemy_states(initial_map)
		MapRules.reveal_visible(initial_map, start_pos)
		bg_start_region = 2
	else:
		var starter_deck := CardCatalog.create_starter_deck(starter_rng)
		var starter_deck_name := _random_deck_name(20)
		owned_decks_init = [{"id": "starter", "name": starter_deck_name, "capacity": 20,
			"rare_slot_capacity": 0, "cards": starter_deck.duplicate(true), "editions": []}]
		active_cards_init = starter_deck
		next_card_id_init = starter_deck.size() + 1
		MapRules.generate_region(initial_map, 0, map_seed)
		MapRules.finish_map(initial_map)

	var next_run_state := {
		"position": start_pos,
		"map_seed": map_seed,
		"map_turn": 0,
		"player_hp": RunSave.PLAYER_MAX_HP,
		"max_hp": RunSave.PLAYER_MAX_HP,
		"gods_lament_charges": 0,
		"region_battle_wins": 0,
		"gate_next_battle_debuffs": 0,
		"gate_next_battle_enemy_strength": 0,
		"gate_vision_penalty": 0,
		"gold": 0,
		"player_name": "탐험가",
		"player_avatar": PlayerTileArt.random_avatar_id(),
		"inventory_cards": [],
		"inventory_consumables": [],
		"floor_cards": [],
		"floor_deck_drops": [],
		"floor_consumable_drops": [],
		"deck": active_cards_init,
		"owned_decks": owned_decks_init,
		"active_deck_id": "starter",
		"next_card_id": next_card_id_init,
		"next_consumable_id": 1,
		"sticker_service_uses": {},
		"map": initial_map,
		"defeated_enemies": [],
		"defeated_enemy_counts": {},
		"leap_of_faith_uses_by_region": {},
	}
	run_state = next_run_state
	_materialize_pending_floor_decks()
	_materialize_pending_floor_cards()
	safe_area_unlock_pending_animation = false
	battle_state = {}
	map_camera_center = Vector2(start_pos) + Vector2(0.5, 0.5)
	map_zoom = 85.0
	screen_name = "map"
	_save_run()
	_show_map()
	call_deferred("_focus_map_on_player")
	_open_player_name_setup()
	_start_background_map_generation(map_seed, bg_start_region)


func _stop_background_map_generation() -> void:
	if run_map_generation_job != null:
		run_map_generation_job.cancel_and_wait()
		run_map_generation_job = null


func _start_background_map_generation(map_seed: int, start_region: int) -> void:
	_stop_background_map_generation()
	if start_region < 0 or start_region >= MapRules.REGION_COUNT:
		return
	var job := preload("res://scripts/run_map_generation_job.gd").new()
	if job.start(map_seed, start_region) == OK:
		run_map_generation_job = job


func _materialize_pending_floor_decks() -> bool:
	if run_state.is_empty():
		return false
	var map_data: Dictionary = run_state.get("map", {})
	var spawns: Array = map_data.get("floor_deck_spawn_positions", [])
	if spawns.is_empty():
		return false
	if not map_data.has("spawned_floor_deck_positions"):
		map_data["spawned_floor_deck_positions"] = {}
	var spawned: Dictionary = map_data["spawned_floor_deck_positions"]
	var pregen: Dictionary = map_data.get("pregenerated_floor_decks", {})
	var floor_decks: Array = run_state.get("floor_deck_drops", [])
	var next_card_id := int(run_state.get("next_card_id", run_state.get("deck", []).size() + 1))
	var added := false
	for raw_pos in spawns:
		if not (raw_pos is Vector2i):
			continue
		var pos: Vector2i = raw_pos
		var key := "%d,%d" % [pos.x, pos.y]
		if bool(spawned.get(key, false)):
			continue
		var deck: Dictionary
		var deck_first_id := next_card_id
		var region_index := MapRules.region_index_at(pos)
		if pregen.has(key):
			deck = pregen[key]
			pregen.erase(key)
			for card in deck.get("cards", []):
				card["id"] = next_card_id
				if str(card.get("rarity", "")) == "permanent":
					card["permanent_origin_id"] = next_card_id
				next_card_id += 1
		else:
			var generated := FloorDeckGeneration.generate(map_data, pos, next_card_id)
			deck = generated["deck"]
			next_card_id = int(generated["next_card_id"])
		deck["id"] = "found-r%d-%d-%d-%d" % [maxi(0, region_index), pos.x, pos.y, deck_first_id]
		floor_decks.append({"x": pos.x, "y": pos.y, "deck": deck})
		spawned[key] = true
		added = true
	if added:
		run_state["floor_deck_drops"] = floor_decks
		run_state["next_card_id"] = next_card_id
	return added


func _materialize_pending_floor_cards() -> bool:
	if run_state.is_empty():
		return false
	var map_data: Dictionary = run_state.get("map", {})
	var spawns: Array = map_data.get("floor_card_spawns", [])
	if spawns.is_empty():
		return false
	if not map_data.has("spawned_floor_card_regions"):
		map_data["spawned_floor_card_regions"] = {}
	var spawned_regions: Dictionary = map_data["spawned_floor_card_regions"]
	var by_region: Dictionary = {}
	for raw_spawn in spawns:
		if not (raw_spawn is Dictionary):
			continue
		var reg := int(raw_spawn.get("region", -1))
		if reg <= 0 or bool(spawned_regions.get(reg, false)):
			continue
		if not by_region.has(reg):
			by_region[reg] = []
		(by_region[reg] as Array).append(raw_spawn)
	if by_region.is_empty():
		return false
	var floor_cards: Array = run_state.get("floor_cards", [])
	var next_card_id := int(run_state.get("next_card_id", run_state["deck"].size() + 1))
	var map_seed := int(run_state.get("map_seed", map_data.get("seed", 0)))
	var region_keys: Array = by_region.keys()
	region_keys.sort()
	for reg_val in region_keys:
		var reg := int(reg_val)
		var rng := RandomNumberGenerator.new()
		rng.seed = (map_seed ^ (reg * 2654435761) ^ 0x51a7c3d9) & 0x7fffffffffffffff
		var generated := CardCatalog.materialize_field_card_spawns(by_region[reg], next_card_id, rng)
		for drop in generated.get("drops", []):
			floor_cards.append(drop)
		next_card_id = int(generated.get("next_card_id", next_card_id))
		spawned_regions[reg] = true
	run_state["floor_cards"] = floor_cards
	run_state["next_card_id"] = next_card_id
	return true


func _poll_background_map_generation() -> void:
	if run_map_generation_job == null or run_state.is_empty():
		return
	var in_time_room := bool(run_state.get("in_time_room", false))
	var map_data: Dictionary = run_state.get("overworld_map", {}) if in_time_room else run_state.get("map", {})
	if map_data.is_empty():
		return
	if run_map_generation_job.is_cooperative() and screen_name == "map" \
			and not map_travel_active and not auto_travel_active:
		run_map_generation_job.advance()
	var chunks: Array[Dictionary] = run_map_generation_job.poll_ready_chunks()
	var publish_started := Time.get_ticks_usec()
	for item in chunks:
		MapRules.merge_region_chunk(map_data, item["chunk"], int(item["region"]))
	var merged_at := Time.get_ticks_usec()
	var spawned_decks := false if in_time_room else _materialize_pending_floor_decks()
	var spawned_cards := false if in_time_room else _materialize_pending_floor_cards()
	var materialized_at := Time.get_ticks_usec()
	if run_map_generation_job.is_finished():
		run_map_generation_job.finish_if_done()
		run_map_generation_job = null
		_save_run()
	elif not chunks.is_empty() or spawned_decks or spawned_cards:
		_save_run()
	if OS.has_feature("web") and not chunks.is_empty():
		print("[Map publish] ", JSON.stringify({"merge_ms": (merged_at - publish_started) / 1000.0,
			"drops_ms": (materialized_at - merged_at) / 1000.0,
			"save_ms": (Time.get_ticks_usec() - materialized_at) / 1000.0}))


func _wait_for_region_and_enter_portal(target_region: int) -> void:
	if screen_name == "runLoading" or run_state.is_empty():
		return
	var wait_generation := battle_session_generation
	var run_tree := get_tree()
	var map_data: Dictionary = run_state["map"]
	if run_map_generation_job == null:
		var next_missing := MapRules.next_ungenerated_region(map_data)
		if next_missing >= 0:
			_start_background_map_generation(int(run_state.get("map_seed", 0)), next_missing)
	screen_name = "runLoading"
	var loading_progress := _show_run_loading()
	var loading_heading := loading_progress.get_parent().get_child(0) as Label
	while not MapRules.is_region_generated(run_state["map"], target_region):
		if not is_inside_tree() or wait_generation != battle_session_generation:
			return
		if run_map_generation_job != null and run_map_generation_job.is_cooperative():
			run_map_generation_job.advance()
		_poll_background_map_generation()
		if MapRules.is_region_generated(run_state["map"], target_region):
			break
		if run_map_generation_job == null:
			var missing := MapRules.next_ungenerated_region(run_state["map"])
			if missing >= 0:
				MapRules.generate_region(run_state["map"], missing, int(run_state.get("map_seed", 0)))
				MapRules.ensure_enemy_states(run_state["map"])
				_materialize_pending_floor_decks()
				_materialize_pending_floor_cards()
		loading_heading.text = "지역 %d 준비 중" % target_region + ".".repeat(1 + int(Time.get_ticks_msec() / 350) % 3)
		loading_progress.text = "지역 %d / %d" % [mini(target_region, MapRules.REGION_COUNT), MapRules.REGION_COUNT]
		await run_tree.process_frame
	if not is_inside_tree() or wait_generation != battle_session_generation:
		return
	run_state["position"] = Vector2i(MapRules.START.x, target_region * MapRules.REGION_STRIDE)
	safe_area_unlock_pending_animation = false
	run_state["gods_lament_charges"] = 0
	run_state["region_battle_wins"] = 0
	run_state["gate_vision_penalty"] = 0
	screen_name = "map"
	game_audio.effect("portal")
	_finish_map_tile_interaction()


func _show_run_loading() -> Label:
	_clear_screen()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	center.add_child(body)
	var heading := _label("지도를 불러오는 중…", 26, COLOR_TEXT)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(heading)
	var progress := _label("지역 0 / %d" % MapRules.REGION_COUNT, 16, COLOR_MUTED)
	progress.name = "RunMapLoadingProgress"
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(progress)
	return progress


func _open_player_name_setup() -> void:
	if is_instance_valid(player_name_setup_overlay):
		return
	player_name_setup_overlay = Control.new()
	player_name_setup_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player_name_setup_overlay.z_index = 100
	player_name_setup_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(player_name_setup_overlay)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.0, 0.0, 0.0, 0.74)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	player_name_setup_overlay.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_name_setup_overlay.add_child(center)

	var dialog := PanelContainer.new()
	dialog.custom_minimum_size = Vector2(360.0, 0.0)
	var dialog_style := StyleBoxFlat.new()
	dialog_style.bg_color = Color("#0c0d0c")
	dialog_style.border_color = Color("#db8a3d")
	dialog_style.set_border_width_all(1)
	dialog_style.set_corner_radius_all(6)
	dialog_style.content_margin_left = 26
	dialog_style.content_margin_top = 24
	dialog_style.content_margin_right = 26
	dialog_style.content_margin_bottom = 24
	dialog.add_theme_stylebox_override("panel", dialog_style)
	center.add_child(dialog)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	dialog.add_child(body)

	var state := {"avatar": PlayerTileArt.normalize_avatar_id(str(run_state.get("player_avatar", "")))}

	var preview_frame := PanelContainer.new()
	preview_frame.custom_minimum_size = Vector2(128.0, 128.0)
	preview_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var preview_style := StyleBoxFlat.new()
	preview_style.bg_color = Color("#16191c")
	preview_style.border_color = Color("#7a5c28")
	preview_style.set_border_width_all(1)
	preview_style.set_corner_radius_all(4)
	preview_style.content_margin_left = 14
	preview_style.content_margin_top = 14
	preview_style.content_margin_right = 14
	preview_style.content_margin_bottom = 14
	preview_frame.add_theme_stylebox_override("panel", preview_style)
	var preview_rect := TextureRect.new()
	preview_rect.texture = PlayerTileArt.texture_for(state["avatar"])
	preview_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_rect.custom_minimum_size = Vector2(96.0, 96.0)
	preview_frame.add_child(preview_rect)
	body.add_child(preview_frame)

	var reroll_button := Button.new()
	reroll_button.text = "↻"
	reroll_button.custom_minimum_size = Vector2(52.0, 40.0)
	reroll_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	reroll_button.add_theme_font_size_override("font_size", 22)
	reroll_button.add_theme_color_override("font_color", Color("#f3ece0"))
	var reroll_style := StyleBoxFlat.new()
	reroll_style.bg_color = Color("#3d3e38")
	reroll_style.border_color = Color("#877f6f")
	reroll_style.set_border_width_all(1)
	reroll_style.set_corner_radius_all(4)
	reroll_button.add_theme_stylebox_override("normal", reroll_style)
	var reroll_hover := reroll_style.duplicate() as StyleBoxFlat
	reroll_hover.bg_color = Color("#4d4f47")
	reroll_button.add_theme_stylebox_override("hover", reroll_hover)
	reroll_button.add_theme_stylebox_override("pressed", reroll_hover)
	reroll_button.pressed.connect(func() -> void:
		game_audio.effect("avatar_roll")
		state["avatar"] = PlayerTileArt.random_avatar_id(str(state["avatar"]))
		preview_rect.texture = PlayerTileArt.texture_for(str(state["avatar"]))
	)
	body.add_child(reroll_button)

	var start_button := Button.new()
	start_button.text = "탐험 시작"
	start_button.custom_minimum_size.y = 48
	start_button.add_theme_font_size_override("font_size", 19)
	start_button.add_theme_font_override("font", DeckEditorHeadingFont)
	start_button.add_theme_color_override("font_color", Color("#fff5e6"))
	var start_style := StyleBoxFlat.new()
	start_style.bg_color = Color("#6e4219")
	start_style.border_color = Color("#db8a3d")
	start_style.set_border_width_all(1)
	start_style.set_corner_radius_all(4)
	start_button.add_theme_stylebox_override("normal", start_style)
	var start_hover := start_style.duplicate() as StyleBoxFlat
	start_hover.bg_color = Color("#875220")
	start_button.add_theme_stylebox_override("hover", start_hover)
	start_button.add_theme_stylebox_override("pressed", start_hover)
	start_button.pressed.connect(func() -> void:
		run_state["player_avatar"] = str(state["avatar"])
		_save_run()
		if is_instance_valid(active_map_view):
			active_map_view.player_avatar = str(state["avatar"])
			active_map_view.queue_redraw()
		player_name_setup_overlay.queue_free()
		player_name_setup_overlay = null
	)
	body.add_child(start_button)
	start_button.call_deferred("grab_focus")


func _random_player_name() -> String:
	const SYLLABLES := [
		"아", "에", "이", "오", "우", "야", "예", "요", "유", "라", "레", "리", "로", "루",
		"카", "케", "키", "코", "쿠", "크", "타", "테", "티", "토", "투", "트", "파", "페",
		"피", "포", "푸", "프", "사", "세", "시", "소", "수", "스", "자", "제", "지", "조",
		"주", "즈", "나", "네", "니", "노", "누", "느", "마", "메", "미", "모", "무", "므",
		"바", "베", "비", "보", "부", "브", "다", "데", "디", "도", "두", "드", "하", "헤",
		"히", "호", "후", "흐", "엘", "알", "일", "올", "울", "벨", "델", "셀", "젤", "켈",
	]
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var name := ""
	for _index in range(rng.randi_range(2, 4)):
		name += SYLLABLES[rng.randi_range(0, SYLLABLES.size() - 1)]
	return name


func _random_deck_name(capacity: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var target_length := clampi(roundi(float(capacity) / 10.0) + rng.randi_range(-1, 1), 2, 12)
	var name := _random_player_name()
	while name.length() < target_length:
		name += _random_player_name().left(1)
	if name.length() > target_length:
		name = name.left(target_length)
	if name.length() > 2 and rng.randf() < 0.3:
		var space_at := rng.randi_range(1, name.length() - 1)
		name = name.left(space_at) + " " + name.substr(space_at)
	return name


func _load_saved_run() -> void:
	_stop_background_map_generation()
	var loaded := RunSave.read_saved_run(run_save_path)
	if not bool(loaded.get("ok", false)):
		_clear_run_save()
		_start_run()
		return
	map_debug_controller.reset()
	var saved_state: Dictionary = loaded["state"]
	_reset_auto_explore_capture(int(saved_state.get("map_seed", -1)))
	run_state = saved_state
	safe_area_unlock_pending_animation = false
	deck_editor_session_active = false
	deck_editor_selected_deck_id = ""
	deck_editor_origins_by_card_id.clear()
	deck_editor_high_rarity_return_area_by_card_id.clear()
	deck_editor_pending_removals.clear()
	RunSave.normalize_loaded_run(run_state, Callable(self, "_random_player_name"))
	if run_state.has("battle_retreat_position") or _is_live_map_enemy(run_state["position"]):
		var retreat := _find_battle_retreat_tile()
		if retreat.x >= 0:
			run_state["position"] = retreat
			MapRules.reveal_visible(run_state["map"], retreat, _player_vision_radius())
	run_state.erase("encounter_position")
	run_state.erase("battle_retreat_position")
	_materialize_pending_floor_decks()
	_materialize_pending_floor_cards()
	var next_ungenerated := MapRules.next_ungenerated_region(run_state["map"])
	if next_ungenerated >= 0:
		_start_background_map_generation(int(run_state.get("map_seed", 0)), next_ungenerated)
	map_camera_center = Vector2(run_state["position"]) + Vector2(0.5, 0.5)
	battle_state = {}
	_show_map()


func _highest_saved_card_id(saved: Dictionary) -> int:
	return RunSave.highest_saved_card_id(saved)


func _save_run() -> bool:
	if run_state.is_empty() or screen_name in ["title", "defeat", "runLoading", "battle", "battleDeckCheck", "battleFlee", "reward", "encounter"] \
			or deck_editor_session_active or is_instance_valid(player_name_setup_overlay):
		return false
	return _write_run_checkpoint()


func _write_run_checkpoint() -> bool:
	_sync_active_deck()
	return RunSave.write_run_save(run_save_path, map_debug_controller.session.snapshot_for_save(run_state))


func _sync_active_deck() -> void:
	RunSave.sync_active_deck(run_state)


func _select_deck_editor_target(deck_id: String) -> void:
	for deck in run_state.get("owned_decks", []):
		if str(deck.get("id", "")) != deck_id:
			continue
		deck_editor_selected_deck_id = deck_id
		_show_deck()
		return


func _activate_run_deck(deck_id: String) -> void:
	if not MapRules.is_safe_area_tile(run_state["map"], run_state["position"]):
		return
	_sync_active_deck()
	for deck in run_state.get("owned_decks", []):
		if str(deck.get("id", "")) != deck_id:
			continue
		run_state["active_deck_id"] = deck_id
		run_state["deck"] = deck.get("cards", []).duplicate(true)
		_save_run()
		_show_deck()
		return


func _select_map_deck(deck_id: String) -> void:
	if deck_id == str(run_state.get("active_deck_id", "starter")):
		return
	_sync_active_deck()
	for deck in run_state.get("owned_decks", []):
		if str(deck.get("id", "")) != deck_id:
			continue
		run_state["active_deck_id"] = deck_id
		run_state["deck"] = deck.get("cards", []).duplicate(true)
		_save_run()
		_show_map()
		return


func _clear_run_save() -> void:
	RunSave.clear_run_save(run_save_path)


func _map_layout_key() -> Array:
	return [int(run_state.get("map_seed", -1)), map_debug_controller.session.active,
		int(run_state.get("max_hp", RunSave.PLAYER_MAX_HP)), int(run_state.get("gods_lament_charges", 0)),
		MapRules.is_safe_area_tile(run_state.get("map", {}), run_state.get("position", MapRules.START))]


func _refresh_map_after_turn() -> void:
	if screen_name != "map" or not is_instance_valid(active_map_view) \
		or _map_hud.get("layout_key", []) != _map_layout_key():
		_show_map()
		return
	_clear_map_deck_preview()
	_hide_gate_hover_tooltip()
	var current: Vector2i = run_state["position"]
	var region := MapRules.region_index_at(current)
	active_map_view.player_avatar = str(run_state.get("player_avatar", "human"))
	active_map_view.time_room_entry_price = SpecialTerrainControllerScript.time_room_entry_price(run_state)
	active_map_view.configure(run_state["map"], current, run_state["defeated_enemies"], map_camera_center, map_zoom,
		run_state.get("floor_cards", []), run_state.get("floor_deck_drops", []),
		run_state.get("floor_consumable_drops", []), map_ping_position, map_ping_label,
		map_visual_motion, pending_map_camera_duration_ms)
	active_map_view.set_nonmodal_evals(_compute_nonmodal_terrain_evals())
	pending_map_camera_duration_ms = 0.0
	_map_hud.hp.value = clampi(int(run_state["player_hp"]), 0, int(_map_hud.hp.max_value))
	var low_hp := float(run_state["player_hp"]) <= float(run_state["max_hp"]) * 0.30
	MapHudStyle.style_hp_fill_only(_map_hud.hp, map_hud_theme, low_hp)
	_map_hud.hp_text.text = "%d / %d" % [run_state["player_hp"], run_state["max_hp"]]
	if RunEconomy.GOLD_ENABLED:
		_map_hud.gold.text = "%d" % int(run_state["gold"])
	_refresh_map_travel_controls()
	if gold_popup_pending > 0:
		active_map_view.show_gold_popup(gold_popup_pending)
		gold_popup_pending = 0


func _show_map() -> void:
	game_audio.map_music(run_state)
	if screen_name == "deck":
		if get_viewport().gui_is_dragging():
			get_viewport().gui_cancel_drag()
		_finish_deck_editor_session()
	var active_map_seed := int(run_state.get("map_seed", -1))
	if map_visual_motion_seed != active_map_seed:
		map_visual_motion.reset(map_camera_center, {})
		map_leap_altar_appearances.clear()
		map_visual_motion_seed = active_map_seed
	selected_battle_hand_card_id = -1
	extraction_ticket_mode = false
	screen_name = "map"
	battle_card_ledger_open = ""
	_clear_screen()
	var current_position: Vector2i = run_state["position"]
	var region_index := MapRules.region_index_at(current_position)
	var page := _new_page("", "")
	var page_margin := page.get_parent() as MarginContainer
	if is_instance_valid(page_margin):
		page_margin.add_theme_constant_override("margin_left", 0)
		page_margin.add_theme_constant_override("margin_top", 0)
		page_margin.add_theme_constant_override("margin_right", 0)
		page_margin.add_theme_constant_override("margin_bottom", 0)
	page.add_theme_constant_override("separation", 0)
	var page_heading := page.get_child(0)
	page.remove_child(page_heading)
	page_heading.queue_free()
	var toolbar_frame := _build_map_top_hud()
	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 18)
	page.add_child(content)

	var map_panel := VBoxContainer.new()
	map_panel.add_theme_constant_override("separation", 0)
	map_panel.custom_minimum_size = Vector2(0, 470)
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(map_panel)
	if map_debug_controller.session.active:
		map_panel.add_child(map_debug_controller.make_toolbar(self, page))
	var map_surface := Control.new()
	map_surface.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_surface.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_surface.clip_contents = true
	map_panel.add_child(map_surface)
	var map_viewport := Control.new()
	map_viewport.name = "MapViewport"
	map_viewport.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_viewport.anchor_left = 0.0
	map_viewport.anchor_right = 1.0
	map_viewport.offset_left = 0
	map_viewport.offset_right = 0
	map_viewport.clip_contents = true
	map_viewport.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_surface.add_child(map_viewport)
	var map_view := MapView.new()
	map_view.enemy_hover_rows_provider = _map_enemy_hover_rows
	map_view.debug_mode = map_debug_controller.session.active
	map_view.leap_altar_appearances = map_leap_altar_appearances
	map_view.player_avatar = str(run_state.get("player_avatar", "human"))
	map_view.time_room_entry_price = SpecialTerrainControllerScript.time_room_entry_price(run_state)
	active_map_view = map_view
	map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_view.configure(run_state["map"], current_position, run_state["defeated_enemies"], map_camera_center, map_zoom,
		run_state.get("floor_cards", []), run_state.get("floor_deck_drops", []),
		run_state.get("floor_consumable_drops", []), map_ping_position, map_ping_label,
		map_visual_motion, pending_map_camera_duration_ms)
	pending_map_camera_duration_ms = 0.0
	map_view.tile_pressed.connect(_on_map_tile_pressed)
	map_view.misfired.connect(game_audio.effect.bind("misfire"))
	map_view.floor_items_pressed.connect(_quick_pick_up_floor_items)
	map_view.camera_changed.connect(_on_map_camera_changed)
	map_view.ping_clear_requested.connect(_clear_map_ping)
	map_view.deck_preview_requested.connect(_schedule_map_deck_preview)
	map_view.deck_preview_clear_requested.connect(_request_map_deck_preview_clear)
	map_view.floor_card_hover_requested.connect(_show_map_card_hover_preview)
	map_view.floor_card_hover_clear_requested.connect(_hide_card_hover_preview)
	map_view.gate_hover_requested.connect(_show_map_gate_hover_tooltip)
	map_view.gate_hover_clear_requested.connect(_request_gate_hover_clear)
	map_view.touch_inspection_requested.connect(func(index: int, point: Vector2) -> void:
		_queue_touch_inspection(index, Callable(map_view, "show_touch_preview").bind(point))
	)
	map_view.set_nonmodal_evals(_compute_nonmodal_terrain_evals())
	map_viewport.add_child(map_view)
	active_map_top_hud = toolbar_frame
	map_surface.add_child(toolbar_frame)
	var top_right_badges := VBoxContainer.new()
	top_right_badges.name = "MapTopRightBadges"
	top_right_badges.add_theme_constant_override("separation", 8)
	top_right_badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_right_badges.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top_right_badges.offset_left = -70.0
	top_right_badges.offset_top = 96.0
	top_right_badges.offset_right = -24.0
	top_right_badges.offset_bottom = 330.0
	if MapRules.is_safe_area_tile(run_state["map"], current_position):
		var lock_badge := SafeAreaLockBadge.new()
		lock_badge.configure("safe_area", 0, "덱 편집 제한 해제", "현재 위치에서는 덱을 자유롭게 편집할 수 있습니다.")
		top_right_badges.add_child(lock_badge)
	var lament_charges := int(run_state.get("gods_lament_charges", 0))
	if lament_charges > 0:
		var lament_badge := SafeAreaLockBadge.new()
		lament_badge.configure("gods_lament", lament_charges, "신들의 비탄(%d)" % lament_charges, MapStatusBadges.LAMENT_DESCRIPTION)
		top_right_badges.add_child(lament_badge)
	var gate_debuffs := int(run_state.get("gate_next_battle_debuffs", 0))
	if gate_debuffs > 0:
		var debuff_badge := SafeAreaLockBadge.new()
		debuff_badge.configure("gate_debuff", gate_debuffs, "외상: 무작위 디버프(%d)" % gate_debuffs,
			"다음 전투 시작 시 무작위 디버프 2를 %d회 받습니다." % gate_debuffs)
		top_right_badges.add_child(debuff_badge)
	var gate_enemy_str := int(run_state.get("gate_next_battle_enemy_strength", 0))
	if gate_enemy_str > 0:
		var str_badge := SafeAreaLockBadge.new()
		str_badge.configure("gate_strength", gate_enemy_str, "외상: 적 힘 +%d" % gate_enemy_str,
			"다음 전투의 모든 적이 힘 +%d 상태로 시작합니다." % gate_enemy_str)
		top_right_badges.add_child(str_badge)
	var gate_vision_pen := int(run_state.get("gate_vision_penalty", 0))
	if gate_vision_pen > 0:
		var vis_badge := SafeAreaLockBadge.new()
		vis_badge.configure("gate_vision", gate_vision_pen, "외상: 시야 -%d" % gate_vision_pen,
			"다음 지역 포탈을 타기 전까지 시야 거리가 %d로 감소합니다. (최소 1)" % _player_vision_radius())
		top_right_badges.add_child(vis_badge)
	if top_right_badges.get_child_count() > 0:
		map_surface.add_child(top_right_badges)
	else:
		top_right_badges.free()
	active_map_surface = map_surface
	_configure_map_deck_selector()
	if gold_popup_pending > 0:
		map_view.show_gold_popup(gold_popup_pending)
		gold_popup_pending = 0
	call_deferred("_focus_map_on_player")


func _configure_map_deck_selector() -> void:
	var decks: Array = run_state.get("owned_decks", [])
	var active_id := str(run_state.get("active_deck_id", "starter"))
	var active_deck: Dictionary = {}
	for deck in decks:
		if str(deck.get("id", "")) == active_id:
			active_deck = deck
			break
	var active_cards: Array = run_state.get("deck", active_deck.get("cards", []))
	var capacity := int(active_deck.get("capacity", active_cards.size()))
	if not is_instance_valid(active_map_deck_selector_host):
		active_map_deck_selector_host = Control.new()
		active_map_deck_selector_host.name = "MapDeckSelectorHost"
		active_map_deck_selector_host.hide()
		active_map_deck_selector_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(active_map_deck_selector_host)
		var selector := MapDeckSelector.new()
		selector.name = "MapDeckSelector"
		active_map_deck_selector = selector
		# CSS: right 10%+16px, 82px trigger scaled 1.2 about center bottom.
		selector.anchor_left = 0.9
		selector.anchor_right = 0.9
		selector.anchor_top = 1.0
		selector.anchor_bottom = 1.0
		selector.offset_left = -106.2
		selector.offset_top = -110.4
		selector.offset_right = -7.8
		selector.offset_bottom = -12.0
		selector.z_index = 12
		selector.deck_picked.connect(_select_map_deck)
		selector.position_changed.connect(_on_map_deck_selector_position_changed)
		active_map_deck_selector_host.add_child(selector)
	active_map_deck_selector.call("configure", str(active_deck.get("name", "덱")),
		active_cards.size(), capacity, decks, _owned_deck_limit(), active_id,
		active_cards.size(), capacity)
	move_child(active_map_deck_selector_host, get_child_count() - 1)
	_update_map_deck_selector_host()


func _update_map_deck_selector_host() -> void:
	if not is_instance_valid(active_map_deck_selector_host):
		return
	# Container layout may still be zero-sized while the map view is being rebuilt.
	if not is_instance_valid(active_map_surface) or active_map_surface.size.x <= MapDeckSelector.SELECTOR_SIZE \
		or active_map_surface.size.y <= MapDeckSelector.SELECTOR_SIZE:
		active_map_deck_selector_host.hide()
		return
	var show_selector := screen_name == "map" and not is_instance_valid(map_settings_overlay) \
		and not is_instance_valid(player_name_setup_overlay)
	if not show_selector and active_map_deck_selector_host.visible:
		active_map_deck_selector.call("close_menu")
	if is_instance_valid(active_map_surface):
		active_map_deck_selector_host.global_position = active_map_surface.global_position
		active_map_deck_selector_host.size = active_map_surface.size
	if map_deck_selector_position_ratio.x >= 0.0 and not active_map_deck_selector.call("is_repositioning"):
		var bounds := (active_map_deck_selector_host.size - active_map_deck_selector.size).max(Vector2.ZERO)
		active_map_deck_selector.set_anchors_preset(Control.PRESET_TOP_LEFT)
		active_map_deck_selector.position = (bounds * map_deck_selector_position_ratio).round()
	active_map_deck_selector_host.visible = show_selector


func _on_map_deck_selector_position_changed(new_position: Vector2) -> void:
	var bounds := active_map_deck_selector_host.size - active_map_deck_selector.size
	map_deck_selector_position_ratio = Vector2(
		new_position.x / maxf(1.0, bounds.x), new_position.y / maxf(1.0, bounds.y)
	).clamp(Vector2.ZERO, Vector2.ONE)
	_save_settings()


func _show_inventory() -> void:
	screen_name = "inventory"
	_clear_screen()
	var page := _new_page("인벤토리", "%d / %d 사용 중" % [_inventory_item_count(), INVENTORY_CAPACITY])
	var inv_items: Array[String] = [
		"체력 %d / %d" % [run_state.get("player_hp", 0), run_state.get("max_hp", 0)],
	]
	if RunEconomy.GOLD_ENABLED:
		inv_items.append("GOLD:%d" % int(run_state.get("gold", 0)))
	var status := _status_row(inv_items)
	page.add_child(status)
	var content := ScrollContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(content)
	var sections := VBoxContainer.new()
	sections.add_theme_constant_override("separation", 18)
	content.add_child(sections)

	var cards: Array = run_state.get("inventory_cards", [])
	sections.add_child(_section_label("카드 · %d장" % cards.size(), COLOR_TEXT))
	if cards.is_empty():
		sections.add_child(_label("보유한 카드가 없습니다.", 14, COLOR_MUTED))
	else:
		var card_grid := GridContainer.new()
		card_grid.columns = clampi(floori((get_viewport_rect().size.x - 96.0) / 270.0), 1, 3)
		card_grid.add_theme_constant_override("h_separation", 12)
		card_grid.add_theme_constant_override("v_separation", 12)
		sections.add_child(card_grid)
		for card in cards:
			var entry := HBoxContainer.new()
			var card_slot := Control.new()
			card_slot.custom_minimum_size = Vector2(82, 82)
			card_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card_slot.add_child(CompactCardView.create(card, 1, Callable(), Callable(), Callable(),
				blue_tooltip_theme, false))
			entry.add_child(card_slot)
			card_grid.add_child(entry)

	var consumables: Array = run_state.get("inventory_consumables", [])
	sections.add_child(_section_label("아이템 · %d개" % consumables.size(), COLOR_TEXT))
	if consumables.is_empty():
		sections.add_child(_label("보유한 아이템이 없습니다.", 14, COLOR_MUTED))
	else:
		var item_grid := GridContainer.new()
		item_grid.columns = clampi(floori((get_viewport_rect().size.x - 96.0) / 232.0), 1, 4)
		item_grid.add_theme_constant_override("h_separation", 12)
		item_grid.add_theme_constant_override("v_separation", 12)
		sections.add_child(item_grid)
		for consumable in consumables:
			var item_panel := _panel(Vector2(220, 128))
			var item_body := VBoxContainer.new()
			item_body.add_theme_constant_override("separation", 8)
			item_body.add_child(_label(str(consumable.get("name", "아이템")), 18, COLOR_TEXT))
			item_body.add_child(_label(str(consumable.get("description", "")), 14, COLOR_MUTED))
			item_panel.add_child(item_body)
			item_grid.add_child(item_panel)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	page.add_child(actions)
	actions.add_child(_button("지도 복귀", Callable(self, "_show_map"), Vector2(180, 46)))


func _clear_map_ping() -> void:
	map_ping_position = Vector2i(-1, -1)
	map_ping_label = ""
	if is_instance_valid(active_map_view):
		active_map_view.call("set_ping", map_ping_position, map_ping_label)


func _on_map_camera_changed(center: Vector2, zoom: float) -> void:
	_clear_map_deck_preview()
	_hide_gate_hover_tooltip()
	map_camera_center = center
	map_zoom = zoom


func _schedule_map_deck_preview(position: Vector2i, anchor: Rect2) -> void:
	if screen_name != "map" or auto_travel_active or map_travel_active \
		or is_instance_valid(player_name_setup_overlay) or is_instance_valid(map_settings_overlay):
		_cancel_pending_map_deck_preview()
		return
	if is_instance_valid(active_map_view) and active_map_view.touch_preview_active:
		_show_map_deck_preview(position, anchor)
		return
	if is_instance_valid(active_map_deck_preview) and position == map_deck_preview_position:
		_cancel_pending_map_deck_preview()
		return
	if is_instance_valid(active_map_deck_preview):
		_clear_map_deck_preview()
	pending_map_deck_preview_position = position
	pending_map_deck_preview_anchor = anchor
	map_deck_preview_hover_remaining = MapView.HOVER_PREVIEW_DELAY


func _cancel_pending_map_deck_preview() -> void:
	pending_map_deck_preview_position = Vector2i(-1, -1)
	pending_map_deck_preview_anchor = Rect2()
	map_deck_preview_hover_remaining = -1.0


func _tick_map_deck_preview_hover(delta: float) -> void:
	if map_deck_preview_hover_remaining < 0.0:
		return
	if screen_name != "map" or auto_travel_active or map_travel_active \
		or is_instance_valid(player_name_setup_overlay) or is_instance_valid(map_settings_overlay) \
		or not pending_map_deck_preview_anchor.has_point(pointer_position):
		_cancel_pending_map_deck_preview()
		if is_instance_valid(active_map_view):
			active_map_view.call("_clear_deck_hover")
		return
	map_deck_preview_hover_remaining -= delta
	if map_deck_preview_hover_remaining <= 0.0:
		var pos := pending_map_deck_preview_position
		var anchor := pending_map_deck_preview_anchor
		_cancel_pending_map_deck_preview()
		_show_map_deck_preview(pos, anchor)


func _show_map_deck_preview(position: Vector2i, anchor: Rect2) -> void:
	if screen_name != "map" or auto_travel_active or map_travel_active \
		or is_instance_valid(player_name_setup_overlay) or is_instance_valid(map_settings_overlay):
		return
	if is_instance_valid(active_map_deck_preview) and position == map_deck_preview_position:
		return
	var deck: Dictionary = MapDeckPreviewData.resolve(run_state, position, map_debug_controller.session.active)
	if deck.is_empty():
		return
	_clear_map_deck_preview()
	active_map_deck_preview = MapDeckPreview.new()
	active_map_deck_preview.name = "MapDeckPreview"
	# Keep the existing full-card popup (z=128) above the deck panel.
	active_map_deck_preview.z_index = 120
	active_map_deck_preview.card_hover_requested.connect(_show_card_hover_preview.bind(false))
	active_map_deck_preview.card_hover_clear_requested.connect(_hide_card_hover_preview)
	active_map_deck_preview.preview_pointer_exited.connect(_request_map_deck_preview_clear)
	add_child(active_map_deck_preview)
	map_deck_preview_position = position
	map_deck_preview_anchor = anchor
	active_map_deck_preview.configure(deck, anchor)


func _request_map_deck_preview_clear() -> void:
	_cancel_pending_map_deck_preview()
	# Mouse exit precedes entry into the adjoining panel. Check after dispatch.
	_close_map_deck_preview_if_outside.call_deferred()


func _close_map_deck_preview_if_outside() -> void:
	if not is_instance_valid(active_map_deck_preview):
		return
	if is_instance_valid(active_map_view) and active_map_view.touch_preview_active:
		return
	var point := pointer_position
	if map_deck_preview_anchor.has_point(point) or active_map_deck_preview.contains_global_point(point):
		return
	if is_instance_valid(active_card_hover_preview) and active_card_hover_preview.get_global_rect().has_point(point):
		return
	_clear_map_deck_preview()


func _clear_map_deck_preview() -> void:
	_cancel_pending_map_deck_preview()
	if not is_instance_valid(active_map_deck_preview):
		return
	_hide_card_hover_preview()
	var preview := active_map_deck_preview
	active_map_deck_preview = null
	map_deck_preview_position = Vector2i(-1, -1)
	if preview.get_parent() == self:
		remove_child(preview)
	preview.queue_free()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_cancel_touch_inspection()
		_clear_touch_tooltip()
		card_info_tooltip.clear()
		_hide_card_hover_preview()
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_cancel_touch_inspection()
		_inspection_touches.clear()
		_clear_touch_tooltip()
		if is_instance_valid(active_map_view):
			active_map_view.reset_touch_input()
		card_info_tooltip.clear()
		run_reset_hold.cancel()
		battle_flee_hold.cancel()
		_clear_map_deck_preview()
		_hide_gate_hover_tooltip()
	elif what == NOTIFICATION_DRAG_BEGIN and screen_name == "battle":
		var payload: Variant = get_viewport().gui_get_drag_data()
		if payload is Dictionary and str(payload.get("kind", "")) == "battle-card" \
			and str(payload.get("source", "")) == "hand" and _is_valid_battle_drop(payload, "center", -1):
			battle_free_play_drop.begin(self)
	elif what == NOTIFICATION_DRAG_END:
		battle_free_play_drop.finish()


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if screen_name != "battle" or not battle_card_ledger_open.is_empty() or not data is Dictionary:
		return false
	return BattleFreePlayDrop.can_drop(pointer_position,
		active_battle_hand_area, battle_pile_widgets, data, Callable(self, "_is_valid_battle_drop"),
		_battle_enemy_drop_controls())


func _drop_data(at_position: Vector2, data: Variant) -> void:
	if _can_drop_data(at_position, data):
		_on_battle_card_dropped(data, "center", -1)


func _is_outside_battle_hand() -> bool:
	return BattleFreePlayDrop.in_play_band(active_battle_hand_area, pointer_position)


func _battle_enemy_drop_controls() -> Array[Control]:
	var controls: Array[Control] = []
	for enemy_widget in battle_enemy_widgets.values():
		if enemy_widget is Control:
			controls.append(enemy_widget)
	return controls


func _on_map_tile_pressed(destination: Vector2i) -> void:
	if screen_name != "map" or auto_travel_active or map_travel_active:
		return
	var map_data: Dictionary = run_state["map"]
	if MapRules.is_closed_gate_tile(map_data, destination):
		_interact_with_closed_gate(destination)
		return
	var current: Vector2i = run_state["position"]
	if destination == current and _floor_card_count_at(current) \
		+ _floor_consumable_drop_count_at(current) + _floor_deck_drop_count_at(current) > 0:
		var current_room_type := MapRules.room_type_at(run_state["map"], current)
		var room_has_click_action := current_room_type in ["stickerAltar", "tinkerer", "cardTransmuter",
			"demolitionSite", "leapOfFaith", "wayfinder", "timeRoomGate", "timeReturnPortal",
			"extractionShrine", "recoveryShrine", "vitalityShrine", "mindEyeShrine", "transformShrine",
			"treasureChest", "blessing", "portal", "safePortal", "heal"]
		if not room_has_click_action:
			_quick_pick_up_floor_items()
			return
	if map_debug_controller.session.active and maxi(absi(destination.x - current.x), absi(destination.y - current.y)) > 1 \
		and MapRules.is_in_map_bounds_for(run_state["map"], destination):
		map_debug_controller.teleport(self, destination)
		return
	_try_move(destination)


func _try_move(destination: Vector2i, confirm_gate: bool = false) -> void:
	var cancelled_travel := false
	if not auto_travel_step_in_progress and not map_travel_step_in_progress:
		cancelled_travel = auto_travel_active or map_travel_active
		auto_travel_active = false
		auto_travel_path.clear()
		_flush_auto_travel_save()
		_clear_map_travel()
	var origin: Vector2i = run_state["position"]
	if origin == destination:
		_use_current_map_tile()
		return
	var map_data: Dictionary = run_state["map"]
	if not MapRules.is_walkable(map_data, destination):
		if not (map_debug_controller.session.active and MapRules.is_in_map_bounds_for(map_data, destination)):
			if cancelled_travel:
				_refresh_map_travel_controls()
			return
	if MapRules.is_closed_gate_tile(map_data, destination):
		if confirm_gate:
			_interact_with_closed_gate(destination)
		else:
			_show_gate_panel_at(destination)
		if cancelled_travel:
			_refresh_map_travel_controls()
		return
	if maxi(absi(destination.x - origin.x), absi(destination.y - origin.y)) != 1:
		var route := MapTravel.find_enemy_avoiding_route(
			map_data, origin, destination, run_state.get("defeated_enemies", [])
		)
		if not route.is_empty() and _is_live_map_enemy(destination):
			route.pop_back()
		if route.size() < 2:
			if cancelled_travel:
				_refresh_map_travel_controls()
			return
		_begin_map_travel(route)
		return
	if MapRules.room_type_at(map_data, destination) == "mercury":
		if auto_travel_step_in_progress or map_travel_step_in_progress:
			return
		run_state.player_hp = maxi(0, int(run_state.player_hp) - MapRules.MERCURY_DAMAGE)
		game_audio.effect("player_hit")
		if is_instance_valid(active_map_view):
			active_map_view.flash_mercury_damage()
		if run_state.player_hp == 0:
			_show_defeat()
			return
	var enters_encounter := _is_live_map_enemy(destination)
	if enters_encounter:
		_save_run()
	_update_safe_area_unlock_animation(map_data, origin, destination)
	run_state["position"] = destination
	map_camera_center = Vector2(destination) + Vector2(0.5, 0.5)
	pending_map_camera_duration_ms = 0.0
	if destination == map_ping_position:
		map_ping_position = Vector2i(-1, -1)
		map_ping_label = ""
	MapRules.reveal_visible(map_data, destination, _player_vision_radius())
	var gold_piles := RunEconomy.gold_piles(map_data)
	if gold_piles.has(destination):
		var amount := int(gold_piles[destination])
		run_state["gold"] = int(run_state["gold"]) + amount
		gold_piles.erase(destination)
		gold_popup_pending += amount
	if enters_encounter:
		run_state["battle_retreat_position"] = origin
		_start_battle(destination)
		return
	run_state["map_turn"] = int(run_state.get("map_turn", 0)) + 1
	var enemy_collision := MapEnemies.move_toward_player(
		map_data,
		origin,
		destination,
		run_state.get("defeated_enemies", []),
		int(run_state.get("map_seed", 0)) + int(run_state["map_turn"]) * 104729
	)
	if enemy_collision.x >= 0:
		run_state["battle_retreat_position"] = origin
		_start_battle(enemy_collision)
		return
	if auto_travel_defer_commit:
		auto_travel_dirty_save = true
		return
	_save_run()
	_refresh_map_after_turn()
	call_deferred("_focus_map_on_player")


func _update_safe_area_unlock_animation(map_data: Dictionary, origin: Vector2i, destination: Vector2i) -> void:
	var was_in_safe_area := MapRules.is_safe_area_tile(map_data, origin)
	var enters_safe_area := MapRules.is_safe_area_tile(map_data, destination)
	if enters_safe_area and not was_in_safe_area:
		safe_area_unlock_pending_animation = true
	elif not enters_safe_area:
		safe_area_unlock_pending_animation = false


func _wait_on_map() -> void:
	if screen_name != "map" or run_state.is_empty() or auto_travel_active or map_travel_active:
		return
	var position: Vector2i = run_state["position"]
	var map_data: Dictionary = run_state["map"]
	run_state["map_turn"] = int(run_state.get("map_turn", 0)) + 1
	var enemy_collision := MapEnemies.move_toward_player(
		map_data,
		position,
		position,
		run_state.get("defeated_enemies", []),
		int(run_state.get("map_seed", 0)) + int(run_state["map_turn"]) * 104729
	)
	if enemy_collision.x >= 0:
		run_state["battle_retreat_position"] = position
		_start_battle(enemy_collision)
		_show_map_wait_notice()
		return
	_save_run()
	_refresh_map_after_turn()
	_show_map_wait_notice()


func _show_map_wait_notice() -> void:
	if is_instance_valid(active_map_wait_notice):
		active_map_wait_notice.queue_free()
	active_map_wait_notice = MapWaitNotice.new()
	active_map_wait_notice.name = "MapWaitNotice"
	active_map_wait_notice.configure(Vector2.ZERO)
	add_child(active_map_wait_notice)
	_update_map_wait_notice()
	active_map_wait_notice.play()


func _update_map_wait_notice() -> void:
	if screen_name not in ["map", "encounter"] or not is_instance_valid(active_map_wait_notice) \
		or not is_instance_valid(active_map_view):
		return
	var cell: Rect2 = active_map_view.call("_cell_rect", run_state["position"])
	var map_to_main := get_global_transform_with_canvas().affine_inverse() * active_map_view.get_global_transform_with_canvas()
	active_map_wait_notice.position = map_to_main * cell.get_center()
	active_map_wait_notice.scale = map_to_main.get_scale() * float(active_map_view.get("tile_size")) / 136.0


func _focus_map_on_player() -> void:
	if is_instance_valid(active_map_view):
		active_map_view.call("focus_if_player_left_view")


func _use_current_map_tile() -> void:
	if screen_name != "map" or run_state.is_empty():
		return
	auto_travel_active = false
	auto_travel_path.clear()
	_flush_auto_travel_save()
	if MirrorRoom.try_pickup(self):
		return
	var current: Vector2i = run_state["position"]
	var map_data: Dictionary = run_state["map"]
	var room_type := MapRules.room_type_at(map_data, current)
	var region_index := MapRules.region_index_at(current)
	if room_type == "safePortal" and region_index < MapRules.REGION_COUNT - 1 \
			and not bool(run_state.get("skip_safe_leave_warning", false)) and not pending_safe_leave_confirmed:
		pending_portal_type = room_type
		_show_safe_area_leave_warning()
		return
	pending_safe_leave_confirmed = false
	if NonmodalTerrainRules.is_nonmodal_kind(room_type):
		_try_execute_nonmodal_terrain(current)
		return
	if room_type == "heal":
		var altar: Dictionary = map_data.get("choice_altar_tiles", {}).get(current, {})
		if not altar.is_empty():
			DeckStorageService._consume_choice_group(self, altar.group_id)
		run_state["player_hp"] = int(run_state["max_hp"])
		map_data["room_types"][current] = "empty"
	elif room_type == "wayfinder":
		var targets := special_terrain_controller.use_wayfinder(self, current)
		game_audio.effect("wayfinder")
		_finish_map_tile_interaction()
		if is_instance_valid(active_map_view):
			active_map_view.play_wayfinder_reveal(current, targets)
		return
	elif room_type == "leapOfFaith":
		var appearance: Dictionary = map_leap_altar_appearances.get(current, {})
		var xom3_active := bool(appearance.get("on_screen", false)) and int(appearance.get("face", -1)) == 3
		var leap_dest := special_terrain_controller.use_leap_of_faith(self, current, xom3_active)
		if leap_dest.x >= 0:
			game_audio.effect("leap")
		_finish_map_tile_interaction()
		if leap_dest.x < 0 and is_instance_valid(active_map_view):
			active_map_view.show_misfire_question_popup()
		return
	elif room_type == "timeRoomGate":
		if not special_terrain_controller.enter_time_room(self, current):
			if is_instance_valid(active_map_view):
				var price := SpecialTerrainControllerScript.time_room_entry_price(run_state)
				if int(run_state.get("gold", 0)) < price:
					active_map_view.show_terrain_price_failure(current)
				else:
					active_map_view.show_misfire_question_popup()
			return
	elif room_type == "timeReturnPortal":
		special_terrain_controller.leave_time_room(self)
	elif room_type == "portal":
		var entries: Dictionary = map_data.get("safe_area_entries", {})
		var exit_closed := MapRules.is_region_exit_portal(map_data, current) and not RegionExit.can_enter(map_data, current)
		if exit_closed or not entries.has(region_index):
			if is_instance_valid(active_map_view):
				active_map_view.show_misfire_question_popup()
			return
		safe_area_unlock_pending_animation = false
		run_state["position"] = entries[region_index]
		run_state["gods_lament_charges"] = 0
		run_state["region_battle_wins"] = 0
	elif room_type == "safePortal":
		if region_index >= MapRules.REGION_COUNT - 1:
			if is_instance_valid(active_map_view):
				active_map_view.show_misfire_question_popup()
			return
		_poll_background_map_generation()
		var target_region := region_index + 1
		if not MapRules.is_region_generated(map_data, target_region):
			_wait_for_region_and_enter_portal(target_region)
			return
		run_state["position"] = Vector2i(MapRules.START.x, target_region * MapRules.REGION_STRIDE)
		safe_area_unlock_pending_animation = false
		run_state["gods_lament_charges"] = 0
		run_state["region_battle_wins"] = 0
		run_state["gate_vision_penalty"] = 0
	else:
		return
	game_audio.effect("heal" if room_type == "heal" else "portal")
	_finish_map_tile_interaction()


func _finish_map_tile_interaction() -> void:
	MapRules.reveal_visible(run_state["map"], run_state["position"], _player_vision_radius())
	map_camera_center = Vector2(run_state["position"]) + Vector2(0.5, 0.5)
	map_visual_motion.snap_camera(map_camera_center)
	pending_map_camera_duration_ms = 0.0
	_save_run()
	_show_map()


func _make_checkbox_icon(checked: bool) -> ImageTexture:
	var side := 16
	var img := Image.create(side, side, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var box_color := Color("#f3eee6")
	for y in range(1, side - 1):
		for x in range(1, side - 1):
			var is_corner := (x in [1, side - 2]) and (y in [1, side - 2])
			if not is_corner:
				img.set_pixel(x, y, box_color)
	if checked:
		var check_color := Color("#161816")
		var stroke_points: Array[Vector2i] = [
			Vector2i(4, 8), Vector2i(5, 9), Vector2i(6, 10), Vector2i(7, 11),
			Vector2i(8, 10), Vector2i(9, 9), Vector2i(10, 8), Vector2i(11, 7), Vector2i(12, 6),
		]
		for pt in stroke_points:
			for dy in range(0, 2):
				for dx in range(0, 2):
					var px := pt.x + dx
					var py := pt.y + dy
					if px >= 2 and px < side - 2 and py >= 2 and py < side - 2:
						img.set_pixel(px, py, check_color)
	return ImageTexture.create_from_image(img)


func _close_portal_warning_modal() -> void:
	if is_instance_valid(active_portal_warning_modal):
		active_portal_warning_modal.queue_free()
		active_portal_warning_modal = null


func _show_map_warning_modal(title_text: String, body_text: String, confirm_label: String,
		on_confirm: Callable, skip_state_key: String = "") -> void:
	_close_portal_warning_modal()
	screen_name = "portalWarning"
	var overlay := Control.new()
	overlay.name = "MapPortalWarningModal"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 120
	active_portal_warning_modal = overlay
	add_child(overlay)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(4.0 / 255.0, 8.0 / 255.0, 7.0 / 255.0, 0.72)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_cancel_map_warning_modal()
	)
	overlay.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(490, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#0c0d0c", 0.96)
	panel_style.border_color = Color("#db8a3d")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(5)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.48)
	panel_style.shadow_size = 12
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	panel.add_child(column)

	var header_margin := MarginContainer.new()
	for m in ["margin_left", "margin_right"]:
		header_margin.add_theme_constant_override(m, 22)
	for m in ["margin_top", "margin_bottom"]:
		header_margin.add_theme_constant_override(m, 16)
	var title := _label(title_text, 22, Color("#f7eee0"))
	title.add_theme_font_override("font", DeckEditorHeadingFont)
	header_margin.add_child(title)
	column.add_child(header_margin)

	var divider_top := ColorRect.new()
	divider_top.custom_minimum_size.y = 1
	divider_top.color = Color("#4c4538")
	column.add_child(divider_top)

	var body_margin := MarginContainer.new()
	for m in ["margin_left", "margin_right"]:
		body_margin.add_theme_constant_override(m, 22)
	for m in ["margin_top", "margin_bottom"]:
		body_margin.add_theme_constant_override(m, 20)
	var body_box := VBoxContainer.new()
	body_box.add_theme_constant_override("separation", 16)
	var body_label := _label(body_text, 17, Color("#e4dfd5"))
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_box.add_child(body_label)
	var skip_checkbox: CheckBox = null
	if not skip_state_key.is_empty():
		skip_checkbox = CheckBox.new()
		skip_checkbox.text = "이번 게임 동안 다시 보지 않기"
		skip_checkbox.add_theme_font_size_override("font_size", 15)
		skip_checkbox.add_theme_color_override("font_color", Color("#c7bfb0"))
		skip_checkbox.add_theme_color_override("font_hover_color", Color("#f7eee0"))
		skip_checkbox.add_theme_color_override("font_pressed_color", Color("#f7eee0"))
		skip_checkbox.add_theme_color_override("font_focus_color", Color("#f7eee0"))
		skip_checkbox.add_theme_constant_override("h_separation", 8)
		var unchecked_icon := _make_checkbox_icon(false)
		var checked_icon := _make_checkbox_icon(true)
		skip_checkbox.add_theme_icon_override("unchecked", unchecked_icon)
		skip_checkbox.add_theme_icon_override("checked", checked_icon)
		skip_checkbox.add_theme_icon_override("unchecked_disabled", unchecked_icon)
		skip_checkbox.add_theme_icon_override("checked_disabled", checked_icon)
		body_box.add_child(skip_checkbox)
	body_margin.add_child(body_box)
	column.add_child(body_margin)

	var divider_bottom := ColorRect.new()
	divider_bottom.custom_minimum_size.y = 1
	divider_bottom.color = Color("#4c4538")
	column.add_child(divider_bottom)

	var footer_margin := MarginContainer.new()
	for m in ["margin_left", "margin_right"]:
		footer_margin.add_theme_constant_override(m, 22)
	for m in ["margin_top", "margin_bottom"]:
		footer_margin.add_theme_constant_override(m, 16)
	var footer_row := HBoxContainer.new()
	footer_row.alignment = BoxContainer.ALIGNMENT_END
	footer_row.add_theme_constant_override("separation", 12)

	var cancel_btn := _button("취소", Callable(self, "_cancel_map_warning_modal"), Vector2(100, 44))
	var cancel_style := StyleBoxFlat.new()
	cancel_style.bg_color = Color("#484941")
	cancel_style.border_color = Color("#928b7a")
	cancel_style.set_border_width_all(1)
	cancel_style.set_corner_radius_all(3)
	var cancel_hover := cancel_style.duplicate() as StyleBoxFlat
	cancel_hover.bg_color = Color("#585a50")
	cancel_btn.add_theme_stylebox_override("normal", cancel_style)
	cancel_btn.add_theme_stylebox_override("hover", cancel_hover)
	cancel_btn.add_theme_stylebox_override("pressed", cancel_hover)
	cancel_btn.add_theme_color_override("font_color", Color("#f3ece0"))
	cancel_btn.add_theme_font_size_override("font_size", 16)
	footer_row.add_child(cancel_btn)

	var confirm_btn := _button(confirm_label, func() -> void:
		if is_instance_valid(skip_checkbox) and skip_checkbox.button_pressed and not skip_state_key.is_empty():
			run_state[skip_state_key] = true
		on_confirm.call()
	, Vector2(156, 44))
	var confirm_style := StyleBoxFlat.new()
	confirm_style.bg_color = Color("#6e4219")
	confirm_style.border_color = Color("#db8a3d")
	confirm_style.set_border_width_all(1)
	confirm_style.set_corner_radius_all(3)
	var confirm_hover := confirm_style.duplicate() as StyleBoxFlat
	confirm_hover.bg_color = Color("#875220")
	confirm_btn.add_theme_stylebox_override("normal", confirm_style)
	confirm_btn.add_theme_stylebox_override("hover", confirm_hover)
	confirm_btn.add_theme_stylebox_override("pressed", confirm_hover)
	confirm_btn.add_theme_color_override("font_color", Color("#fff5e6"))
	confirm_btn.add_theme_font_size_override("font_size", 16)
	footer_row.add_child(confirm_btn)

	footer_margin.add_child(footer_row)
	column.add_child(footer_margin)


func _show_safe_area_leave_warning() -> void:
	_show_map_warning_modal(
		"관문 이탈",
		"관문을 떠나면 다음 관문에 도착할 때까지\n덱을 자유롭게 편집할 수 없습니다.\n그래도 이동하시겠습니까?",
		"이동",
		Callable(self, "_confirm_safe_area_leave"),
		"skip_safe_leave_warning"
	)


func _cancel_map_warning_modal() -> void:
	pending_portal_type = ""
	pending_safe_leave_confirmed = false
	_close_portal_warning_modal()
	screen_name = "map"


func _confirm_safe_area_leave() -> void:
	var current: Vector2i = run_state.get("position", MapRules.START)
	_close_portal_warning_modal()
	if MapRules.room_type_at(run_state["map"], current) != "safePortal":
		pending_portal_type = ""
		pending_safe_leave_confirmed = false
		screen_name = "map"
		return
	pending_portal_type = ""
	pending_safe_leave_confirmed = true
	screen_name = "map"
	_use_current_map_tile()


func _owned_deck_id_exists(deck_id: String) -> bool:
	for deck in run_state.get("owned_decks", []):
		if str(deck.get("id", "")) == deck_id:
			return true
	return false


func _floor_deck_id_exists(deck_id: String) -> bool:
	for drop in run_state.get("floor_deck_drops", []):
		if str(drop.get("deck", {}).get("id", "")) == deck_id:
			return true
	return false


func _is_live_map_enemy(position: Vector2i) -> bool:
	return run_state["map"].get("enemy_positions", []).has(position) \
		and not run_state.get("defeated_enemies", []).has(position)


func _start_battle(enemy_position: Vector2i) -> void:
	if screen_name == "encounter":
		return
	auto_travel_active = false
	auto_travel_path.clear()
	_clear_map_travel()
	selected_battle_hand_card_id = -1
	run_state["encounter_position"] = enemy_position
	_show_map()
	screen_name = "encounter"
	game_audio.effect("encounter")
	var generation := map_encounter_generation
	var blocker := Control.new()
	blocker.name = "MapEncounterInputBlocker"
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(blocker)
	await get_tree().process_frame
	if generation != map_encounter_generation or screen_name != "encounter" or not is_instance_valid(active_map_view):
		return
	var cell := _encounter_banner_rect()
	var transition := MapEncounterTransition.new()
	transition.name = "MapEncounterTransition"
	transition.configure(cell.get_center(), cell.size.x / 136.0, Callable(self, "_encounter_banner_rect"))
	transition.finished.connect(_finish_map_encounter.bind(enemy_position, generation))
	active_map_view.add_child(transition)
	transition.play()


func _encounter_banner_rect() -> Rect2:
	if not is_instance_valid(active_map_view):
		return Rect2()
	# Browser MapEntityMarkers places the banner on the current player marker.
	return active_map_view.call("_cell_rect", active_map_view.player_position)


func _finish_map_encounter(enemy_position: Vector2i, generation: int) -> void:
	if generation != map_encounter_generation or screen_name != "encounter":
		return
	if battle_deck_check_enabled and run_state.get("owned_decks", []).size() >= 2:
		_prompt_for_battle_deck(enemy_position)
		return
	_start_battle_now(enemy_position)


func _prompt_for_battle_deck(enemy_position: Vector2i) -> void:
	pending_battle_enemy_position = enemy_position
	pending_battle_deck_id = str(run_state.get("active_deck_id", ""))
	_show_battle_deck_check()


func _deterministic_battle_seed(enemy_position: Vector2i, encounter_index: int) -> int:
	var map_data: Dictionary = run_state.get("map", {})
	var map_seed := int(run_state.get("map_seed", map_data.get("seed", 0)))
	var region_number := int(run_state.get("region_number", map_data.get("region_number", 1)))
	var enemy_slot_index := -1
	var enemy_positions: Array = map_data.get("enemy_positions", [])
	var enemy_states: Array = map_data.get("enemy_states", [])
	for index in range(enemy_positions.size()):
		var defeated := index < enemy_states.size() and bool(enemy_states[index].get("defeated", false))
		if not defeated and enemy_positions[index] == enemy_position:
			enemy_slot_index = index
			break
	var slot_key := enemy_slot_index if enemy_slot_index >= 0 else (enemy_position.x * 73856093 ^ enemy_position.y * 19349663)
	var seed_rng := RandomNumberGenerator.new()
	seed_rng.seed = (
		map_seed * 1000003
		+ region_number * 9176
		+ slot_key * 104729
		+ encounter_index * 7919
		+ int(run_state.get("region_battle_wins", 0)) * 65537
	) & 0x7fffffffffffffff
	var flee_count := int(map_data.get("battle_flee_counts", {}).get(enemy_position, 0))
	return (int(seed_rng.randi()) + flee_count * 104729) & 0xffffffff


func _prepare_map_encounter(enemy_position: Vector2i, encounter_rng: RandomNumberGenerator) -> Dictionary:
	var encounter_index := int(run_state["map"].get("enemy_encounters", {}).get(enemy_position, 0))
	var battle_seed := _deterministic_battle_seed(enemy_position, encounter_index)
	encounter_rng.seed = battle_seed ^ 0x5f3759df
	var region := MapRules.region_index_at(enemy_position)
	var encounter := EnemyCatalog.create_encounter(encounter_index, encounter_rng, region)
	var prepared := BattleSetup.prepare_encounter(encounter, int(run_state.get("gods_lament_charges", 0)),
		int(run_state.get("gate_next_battle_enemy_strength", 0)))
	prepared["battle_seed"] = battle_seed
	return prepared


func _map_enemy_hover_rows(enemy_position: Vector2i) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if screen_name != "map" or run_state.is_empty() or auto_travel_active or map_travel_active \
			or is_instance_valid(map_settings_overlay) or is_instance_valid(player_name_setup_overlay) \
			or is_instance_valid(active_gate_modal) or gate_hover_pinned:
		return rows
	if not _is_live_map_enemy(enemy_position):
		return rows
	var map_data: Dictionary = run_state["map"]
	var enemy_memory: Dictionary = map_data.get("enemy_memory", {})
	var is_remembered := MapRules.is_cell_seen_for_display(map_data, enemy_position) \
		and enemy_memory.find_key(enemy_position) != null
	if not MapRules.is_cell_visible_for_display(map_data, enemy_position) and not is_remembered:
		return rows
	var prepared := _prepare_map_encounter(enemy_position, RandomNumberGenerator.new())
	var enemies: Array = prepared["encounter"]["enemies"]
	for enemy: Dictionary in enemies:
		rows.append({
			"texture": EnemyTileArt.texture_for(enemy),
			"hp": int(enemy["hp"]),
			"max_hp": int(enemy["max_hp"]),
		})
	return rows


func _start_battle_now(enemy_position: Vector2i) -> void:
	game_audio.battle_music()
	battle_session_generation += 1
	battle_card_presentation.invalidate()
	battle_turn_resolving = false
	run_state["encounter_position"] = enemy_position
	run_state["battle_retreat_position"] = _find_battle_retreat_tile()
	RegionExit.on_battle_started(run_state["map"], enemy_position)
	_write_run_checkpoint()
	var active_deck: Dictionary = {}
	for deck in run_state.get("owned_decks", []):
		if str(deck.get("id", "")) == str(run_state.get("active_deck_id", "starter")):
			active_deck = deck
			break
	var active_editions: Array = active_deck.get("editions", [])
	var active_capacity := int(active_deck.get("capacity", run_state["deck"].size()))
	var encounter_rng := RandomNumberGenerator.new()
	var prepared := _prepare_map_encounter(enemy_position, encounter_rng)
	var gate_debuff_stacks := int(run_state.get("gate_next_battle_debuffs", 0))
	run_state["gods_lament_charges"] = prepared["remaining_lament_charges"]
	run_state["gate_next_battle_enemy_strength"] = 0
	run_state["gate_next_battle_debuffs"] = 0
	var confiscations: Array = []
	battle_state = BattleRules.start_battle(
		run_state["deck"], int(run_state["player_hp"]), prepared["encounter"],
		int(run_state["max_hp"]), active_editions, active_capacity, null, int(prepared["battle_seed"]), true, confiscations
	)
	if gate_debuff_stacks > 0:
		for _stack in range(gate_debuff_stacks):
			var debuff_key: String = MapGateRules.DEBUFF_KEYS[encounter_rng.randi_range(0, MapGateRules.DEBUFF_KEYS.size() - 1)]
			battle_state[debuff_key] = int(battle_state.get(debuff_key, 0)) + 2
	selected_source = {}
	if active_deck.is_empty():
		# The browser starts a defeat when there is no owned battle deck.
		battle_state["status"] = "lost"
		battle_state["player_hp"] = 0
		battle_state["message"] = "사용할 덱이 없어 쓰러졌습니다."
	if confiscations.is_empty() or battle_state.get("status") != "playing":
		_show_battle()
	else:
		battle_draw_presentation.begin_confiscations(self, confiscations, PILE_CARD_SCALE)


func _find_battle_retreat_tile() -> Vector2i:
	var current: Vector2i = run_state["position"]
	var previous: Vector2i = run_state.get("battle_retreat_position", Vector2i(-1, -1))
	var step := previous - current
	if maxi(absi(step.x), absi(step.y)) <= 1 and _is_safe_battle_retreat_tile(previous):
		return previous
	# Older saves at a live enemy tile may not have recorded the approach tile.
	for direction in MapRules.MOVE_EIGHT_DIRECTIONS:
		var neighbor := current + direction
		if _is_safe_battle_retreat_tile(neighbor):
			return neighbor
	return Vector2i(-1, -1)


func _is_safe_battle_retreat_tile(tile: Vector2i) -> bool:
	var map_data: Dictionary = run_state["map"]
	return MapRules.is_walkable(map_data, tile) and not MapRules.is_closed_gate_tile(map_data, tile) \
		and not _is_live_map_enemy(tile)


func _player_vision_radius() -> int:
	return maxi(1, MapRules.PLAYER_VISION_RADIUS - int(run_state.get("gate_vision_penalty", 0)))


func _close_gate_modal() -> void:
	if is_instance_valid(active_gate_modal):
		active_gate_modal.queue_free()
		active_gate_modal = null


func _interact_with_closed_gate(gate_pos: Vector2i) -> void:
	var map_data: Dictionary = run_state["map"]
	if not MapRules.is_cell_seen_for_display(map_data, gate_pos, map_debug_controller.session.active):
		return
	if is_instance_valid(active_gate_hover_tooltip) and gate_hover_position == gate_pos:
		var requirement := MapGateRules.single_kill_requirement(MapRules.gate_at(map_data, gate_pos))
		if not requirement.is_empty():
			_on_gate_option_selected(gate_pos, requirement)
			return
	_show_gate_panel_at(gate_pos)


func _show_gate_panel_at(gate_pos: Vector2i) -> void:
	if is_instance_valid(active_map_view) and MapRules.is_cell_seen_for_display(run_state["map"],
			gate_pos, map_debug_controller.session.active):
		_show_map_gate_hover_tooltip(gate_pos, active_map_view.gate_anchor_global_rect(gate_pos), true)


func _show_map_gate_hover_tooltip(gate_pos: Vector2i, anchor_rect: Rect2, pinned: bool = false) -> void:
	var touch: bool = is_instance_valid(active_map_view) and active_map_view.touch_preview_active
	if screen_name != "map" or is_instance_valid(active_gate_modal) or is_instance_valid(map_settings_overlay) \
			or auto_travel_active or map_travel_active or get_viewport().gui_is_dragging() \
			or (not touch and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		return
	pinned = pinned or touch
	var gate := MapRules.gate_at(run_state.get("map", {}), gate_pos)
	if gate.is_empty() or bool(gate.get("opened", false)):
		return
	if is_instance_valid(active_gate_hover_tooltip):
		if gate_hover_position == gate_pos and gate_hover_anchor == anchor_rect:
			gate_hover_pinned = gate_hover_pinned or pinned
			return
		if gate_hover_pinned and not pinned:
			return
	_hide_gate_hover_tooltip()
	_clear_map_deck_preview()
	var panel := _build_gate_panel(gate, gate_pos)
	panel.z_index = 140
	panel.mouse_exited.connect(_request_gate_hover_clear)
	add_child(panel)
	var preferred_size := panel.get_combined_minimum_size()
	var viewport_size := get_viewport_rect().size
	var margin := 10.0
	var x := anchor_rect.end.x - 1.0
	var y := anchor_rect.position.y
	if x + preferred_size.x > viewport_size.x - margin:
		x = anchor_rect.position.x + 1.0 - preferred_size.x
		if x < margin:
			x = anchor_rect.position.x
			y = anchor_rect.end.y - 1.0 if viewport_size.y - anchor_rect.end.y >= anchor_rect.position.y \
				else anchor_rect.position.y + 1.0 - preferred_size.y
	x = clampf(x, margin, maxf(margin, viewport_size.x - margin - preferred_size.x))
	y = clampf(y, margin, maxf(margin, viewport_size.y - margin - preferred_size.y))
	panel.position = Vector2(roundf(x), roundf(y))
	panel.size = preferred_size
	gate_hover_anchor = anchor_rect
	gate_hover_position = gate_pos
	gate_hover_pinned = pinned
	active_gate_hover_tooltip = panel


func _gate_hover_panel_contains(point: Vector2) -> bool:
	return is_instance_valid(active_gate_hover_tooltip) \
		and active_gate_hover_tooltip.mouse_filter != Control.MOUSE_FILTER_IGNORE \
		and active_gate_hover_tooltip.get_global_rect().has_point(point)


func _request_gate_hover_clear() -> void:
	_close_gate_hover_if_outside.call_deferred()


func _close_gate_hover_if_outside() -> void:
	if not gate_hover_pinned and not gate_hover_anchor.has_point(pointer_position) \
			and not _gate_hover_panel_contains(pointer_position):
		_hide_gate_hover_tooltip()


func _hide_gate_hover_tooltip() -> void:
	if is_instance_valid(active_gate_hover_tooltip):
		var tooltip := active_gate_hover_tooltip
		active_gate_hover_tooltip = null
		gate_hover_anchor = Rect2()
		gate_hover_position = Vector2i(-1, -1)
		gate_hover_pinned = false
		tooltip.hide()
		tooltip.queue_free()


func _can_open_gate_from_here(gate_pos: Vector2i) -> bool:
	if screen_name != "map" or run_state.is_empty() or auto_travel_active or map_travel_active:
		return false
	var offset: Vector2i = gate_pos - run_state["position"]
	return maxi(absi(offset.x), absi(offset.y)) == 1 and MapRules.is_closed_gate_tile(run_state["map"], gate_pos)


func _make_gate_glyph_control(icon_size: float) -> Control:
	var glyph := Control.new()
	glyph.custom_minimum_size = Vector2(icon_size, icon_size)
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.draw.connect(func() -> void:
		GateGlyphArt.draw(glyph, Rect2(Vector2.ZERO, glyph.size), COLOR_GOLD)
	)
	return glyph


func _build_gate_panel(gate: Dictionary, gate_pos: Vector2i) -> PanelContainer:
	var requirement := MapGateRules.single_kill_requirement(gate)
	var read_only := not requirement.is_empty()
	var region := int(gate.get("region", MapRules.region_index_at(gate_pos)))
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE if read_only else Control.MOUSE_FILTER_STOP
	var panel_style := _button_style(Color("#141415", 0.96), Color("#d09540"))
	panel_style.set_border_width_all(2)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	panel_style.shadow_size = 16
	panel_style.content_margin_left = 12
	panel_style.content_margin_top = 10
	panel_style.content_margin_right = 12
	panel_style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", panel_style)
	if read_only:
		var evaluation := MapGateRules.evaluate_option(run_state, requirement, region)
		panel.add_child(_gate_option_icons(requirement, evaluation))
		return panel

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 7)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(body)
	var glyph := _make_gate_glyph_control(32.0)
	glyph.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	body.add_child(glyph)

	for option in MapGateRules.ordered_options(gate):
		var evaluation := MapGateRules.evaluate_option(run_state, option, region)
		var eligible := bool(evaluation.get("ok", false))
		var line := _gate_option_icons(option, evaluation)
		var opt_btn := Button.new()
		opt_btn.custom_minimum_size = line.get_combined_minimum_size() + Vector2(24.0, 8.0)
		opt_btn.disabled = not eligible
		opt_btn.focus_mode = Control.FOCUS_NONE
		opt_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if eligible else Control.CURSOR_ARROW
		var normal_style := _button_style(Color("#2d2d30"), Color("#6c6c72")) if eligible else _button_style(Color("#1a1819"), Color("#562d30"))
		normal_style.set_border_width_all(1)
		var hover_style := _button_style(Color("#3e3e42"), Color.WHITE)
		hover_style.set_border_width_all(2)
		opt_btn.add_theme_stylebox_override("normal", normal_style)
		opt_btn.add_theme_stylebox_override("hover", hover_style)
		opt_btn.add_theme_stylebox_override("pressed", hover_style)
		opt_btn.add_theme_stylebox_override("disabled", normal_style)
		opt_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		if eligible:
			opt_btn.pressed.connect(_on_gate_option_selected.bind(gate_pos, option))
		body.add_child(opt_btn)
		opt_btn.add_child(line)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 12.0
		line.offset_right = -12.0
		line.offset_top = 4.0
		line.offset_bottom = -4.0
	return panel


func _gate_option_icons(option: Dictionary, evaluation: Dictionary) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 3)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kind := str(option.get("kind", ""))
	if kind == "proof_kill_enemy":
		var portrait := EnemyTileArt.texture_for({"name": option.get("enemy_name", "")})
		line.add_child(_gate_texture_icon(portrait, 40.0))
	if kind in ["proof_kill_enemy", "proof_region_wins"]:
		var current := int(evaluation.get("current_count", 0))
		for index in range(int(option.get("threshold", 2))):
			line.add_child(PortMapTileAppearance.make_victory_mark(32.0, index < current), true)
		return line

	_append_legacy_gate_icons(line, option)
	return line


func _gate_texture_icon(texture: Texture2D, icon_size := 30.0) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = Vector2.ONE * icon_size
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _append_legacy_gate_icons(line: HBoxContainer, option: Dictionary) -> void:
	var kind := str(option.get("kind", ""))
	var icon: Texture2D
	var count := int(option.get("amount", option.get("threshold", 1)))
	var pip_color := Color("#bdb2a7")
	match kind:
		"gold":
			line.add_child(CurrencyGlyphArt.make_control(30.0, Color("#f2cf69")))
			count /= MapGateRules.GOLD_COST_STEP
		"hp", "proof_low_hp":
			pip_color = Color("#d5757c")
			var heart := Control.new()
			heart.custom_minimum_size = Vector2(30.0, 30.0)
			heart.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
			heart.draw.connect(func() -> void:
				heart.draw_colored_polygon(PackedVector2Array([
					Vector2(15, 25), Vector2(5, 15), Vector2(5, 9), Vector2(10, 6),
					Vector2(15, 9), Vector2(20, 6), Vector2(25, 9), Vector2(25, 15),
				]), pip_color)
			)
			line.add_child(heart)
		"proof_leap_of_faith":
			icon = PortMapTileAppearance.room_art_texture("leapOfFaith")
		"inv_rare_card", "proof_deck_rare_count":
			icon = preload("res://scripts/deck_icon_art.gd").RARE
		"inv_specific_sticker_card":
			var sticker := StickerArtScript.new()
			sticker.configure(str(option.get("sticker_id", "")), 28.0)
			sticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_child(sticker)
		"inv_sticker_card", "proof_deck_sticker_count", "proof_deck_edition_count":
			icon = BattleIndicatorBadge.ICONS["edition"]
		"proof_deck_keyword":
			var keyword_icons := {"dice": "dice", "radiance": "edition_sharpLight", "forge": "edition_quickHammer", "rule": "rule"}
			icon = BattleIndicatorBadge.ICONS[keyword_icons.get(option.get("keyword", ""), "trait")]
		"debt_enemy_strength":
			icon = BattleIndicatorBadge.ICONS["buff"]
		"debt_random_debuff":
			icon = BattleIndicatorBadge.ICONS["confusion"]
		_:
			icon = BattleIndicatorBadge.ICONS["trait"]
	if icon != null:
		line.add_child(_gate_texture_icon(icon))
	if count > 1:
		for index in range(count):
			var pip := ColorRect.new()
			pip.custom_minimum_size = Vector2(4.0, 9.0 if index % 5 == 0 else 5.0)
			pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pip.color = pip_color
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_child(pip)


func _on_gate_option_selected(gate_pos: Vector2i, option: Dictionary) -> void:
	if screen_name != "map" or run_state.is_empty() or auto_travel_active or map_travel_active:
		return
	var map_data: Dictionary = run_state["map"]
	if not MapRules.is_closed_gate_tile(map_data, gate_pos):
		return
	if not bool(MapGateRules.evaluate_option(run_state, option, MapRules.region_index_at(gate_pos)).get("ok", false)):
		if option.get("kind") == "proof_kill_enemy":
			_show_gate_panel_at(gate_pos)
		else:
			_show_gate_misfire()
		return
	if _can_open_gate_from_here(gate_pos):
		_hide_gate_hover_tooltip()
		_resolve_gate_option(gate_pos, option)
		return
	var route := MapTravel.find_gate_approach_route(map_data, run_state["position"], gate_pos,
		run_state.get("defeated_enemies", []))
	if route.size() < 2:
		_show_gate_misfire()
		return
	_hide_gate_hover_tooltip()
	map_travel_gate_request = {"position": gate_pos, "option": option}
	_begin_map_travel(route)


func _resolve_gate_option(gate_pos: Vector2i, option: Dictionary) -> void:
	if not _can_open_gate_from_here(gate_pos):
		_show_gate_misfire()
		return
	if MapGateRules.requires_card_selection(option):
		_open_gate_card_picker(gate_pos, option)
		return
	_complete_gate_open(gate_pos, option, -1)


func _show_gate_misfire() -> void:
	if is_instance_valid(active_map_view):
		active_map_view.show_misfire_question_popup()


func _open_gate_card_picker(gate_pos: Vector2i, option: Dictionary) -> void:
	_close_gate_modal()
	var candidates := MapGateRules.matching_inventory_cards(run_state, option)
	if candidates.is_empty():
		_show_gate_misfire()
		return
	_hide_card_hover_preview()

	var overlay := Control.new()
	overlay.name = "GateCardPickerModal"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 120
	active_gate_modal = overlay
	add_child(overlay)

	var click_catcher := Control.new()
	click_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	click_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	click_catcher.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_close_gate_modal()
	)
	overlay.add_child(click_catcher)

	var panel := PanelContainer.new()
	var viewport_size := get_viewport_rect().size
	var panel_w := minf(760.0, viewport_size.x - 48.0)
	panel.custom_minimum_size = Vector2(panel_w, 0.0)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = -panel_w * 0.5
	panel.offset_right = panel_w * 0.5
	panel.offset_bottom = -26.0
	panel.offset_top = -26.0
	var panel_style: StyleBoxFlat = _button_style(Color("#141415", 0.96), Color("#d09540"))
	panel_style.set_border_width_all(2)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	panel_style.shadow_size = 16
	panel_style.content_margin_left = 22
	panel_style.content_margin_top = 18
	panel_style.content_margin_right = 22
	panel_style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", panel_style)
	overlay.add_child(panel)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	panel.add_child(body)

	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 10)
	heading.add_child(_make_gate_glyph_control(40.0))
	var header_spacer := Control.new()
	header_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(header_spacer)
	heading.add_child(_button("뒤로", func() -> void:
		_close_gate_modal()
		_show_gate_panel_at(gate_pos)
	, Vector2(84.0, 36.0)))
	body.add_child(heading)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, minf(340.0, viewport_size.y * 0.48))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)

	var grid := HFlowContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)

	for card in candidates:
		var card_id := int(card.get("id", -1))
		var holder := MarginContainer.new()
		holder.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var widget := _card_widget(card, false)
		widget.mouse_filter = Control.MOUSE_FILTER_PASS
		widget.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		widget.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				_complete_gate_open(gate_pos, option, card_id)
		)
		holder.add_child(widget)
		grid.add_child(holder)


func _complete_gate_open(gate_pos: Vector2i, option: Dictionary, selected_card_id: int) -> void:
	if not _can_open_gate_from_here(gate_pos):
		return
	if not MapGateRules.apply_option(run_state, option, selected_card_id, MapRules.region_index_at(gate_pos)):
		_show_gate_misfire()
		return
	var map_data: Dictionary = run_state.get("map", {})
	MapRules.open_gate_at(map_data, gate_pos)
	MapRules.reveal_visible(map_data, run_state["position"], _player_vision_radius())
	_close_gate_modal()
	_save_run()
	_refresh_map_after_turn()
	if is_instance_valid(active_map_view):
		active_map_view.play_gate_opening(gate_pos)


func _close_battle_deck_check_modal() -> void:
	if is_instance_valid(active_battle_deck_check_modal):
		active_battle_deck_check_modal.queue_free()
		active_battle_deck_check_modal = null


func _show_battle_deck_check() -> void:
	_close_battle_deck_check_modal()
	_clear_map_deck_preview()
	_hide_card_hover_preview()
	screen_name = "battleDeckCheck"
	var overlay := Control.new()
	overlay.name = "BattleDeckCheckModal"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 120
	active_battle_deck_check_modal = overlay
	add_child(overlay)

	var backdrop := ColorRect.new()
	backdrop.color = Color(4.0 / 255.0, 8.0 / 255.0, 7.0 / 255.0, 0.72)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var owned_decks: Array = run_state.get("owned_decks", [])
	var pending_deck_exists := false
	var active_deck_exists := false
	var active_deck_id := str(run_state.get("active_deck_id", ""))
	for deck in owned_decks:
		var deck_id := str(deck.get("id", ""))
		pending_deck_exists = pending_deck_exists or deck_id == pending_battle_deck_id
		active_deck_exists = active_deck_exists or deck_id == active_deck_id
	if not pending_deck_exists and not owned_decks.is_empty():
		pending_battle_deck_id = active_deck_id if active_deck_exists else str(owned_decks[0].get("id", ""))
	var selected_deck: Dictionary = {}
	for deck in owned_decks:
		if str(deck.get("id", "")) == pending_battle_deck_id:
			selected_deck = deck
			break
	if selected_deck.is_empty() and not owned_decks.is_empty():
		selected_deck = owned_decks[0]
		pending_battle_deck_id = str(selected_deck.get("id", ""))

	var grouped_cards := _group_deck_editor_cards(selected_deck.get("cards", []))

	var viewport_size := get_viewport_rect().size
	var panel_width := minf(780.0, viewport_size.x - 48.0)
	var avail_cards_w := maxf(240.0, panel_width - 48.0)
	var card_rows := 1
	var row_x := 0.0
	for group in grouped_cards:
		var cnt := (group.get("ids", []) as Array).size()
		var card_w := float(82 + mini(5, maxi(0, cnt - 1)) * 7)
		if row_x > 0.0 and row_x + 8.0 + card_w > avail_cards_w:
			card_rows += 1
			row_x = card_w
		else:
			row_x = card_w if row_x == 0.0 else row_x + 8.0 + card_w
	var cards_needed_h := float(card_rows) * 82.0 + float(maxi(0, card_rows - 1)) * 8.0 + 10.0
	var max_cards_h := maxf(120.0, viewport_size.y - 48.0 - 270.0)
	var needs_card_scroll := cards_needed_h > max_cards_h

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(panel_width, 0.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#0c0d0c")
	panel_style.border_color = Color("#db8a3d")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(6)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
	panel_style.shadow_size = 20
	panel_style.shadow_offset = Vector2(0, 6)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	panel.add_child(column)

	# Header
	var header_margin := MarginContainer.new()
	for m in ["margin_left", "margin_right"]:
		header_margin.add_theme_constant_override(m, 20)
	for m in ["margin_top", "margin_bottom"]:
		header_margin.add_theme_constant_override(m, 12)
	var title := _label("덱 선택", 20, Color("#f3ece0"))
	title.add_theme_font_override("font", DeckEditorHeadingFont)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_margin.add_child(title)
	column.add_child(header_margin)

	var divider_top := ColorRect.new()
	divider_top.custom_minimum_size.y = 1
	divider_top.color = Color("#4c4538")
	column.add_child(divider_top)

	# Body
	var body_margin := MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for m in ["margin_left", "margin_right"]:
		body_margin.add_theme_constant_override(m, 20)
	for m in ["margin_top", "margin_bottom"]:
		body_margin.add_theme_constant_override(m, 14)
	var body := VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	body_margin.add_child(body)
	column.add_child(body_margin)

	var deck_choices: Container
	if owned_decks.size() <= 3:
		var deck_row := HBoxContainer.new()
		deck_row.alignment = BoxContainer.ALIGNMENT_CENTER
		deck_row.add_theme_constant_override("separation", 12)
		deck_choices = deck_row
	else:
		var deck_flow := HFlowContainer.new()
		deck_flow.alignment = FlowContainer.ALIGNMENT_CENTER
		deck_flow.add_theme_constant_override("h_separation", 12)
		deck_flow.add_theme_constant_override("v_separation", 8)
		deck_choices = deck_flow
	body.add_child(deck_choices)
	var deck_btn_w := minf(226.0, floorf((panel_width - 44.0 - 24.0) / 3.0))
	for deck in owned_decks:
		var deck_id := str(deck.get("id", ""))
		var deck_cards: Array = deck.get("cards", [])
		var deck_button := _button("",
			Callable(self, "_select_battle_deck_preview").bind(deck_id), Vector2(deck_btn_w, 78))
		var deck_button_content := VBoxContainer.new()
		deck_button_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		deck_button_content.offset_left = 10
		deck_button_content.offset_right = -10
		deck_button_content.offset_top = 6
		deck_button_content.offset_bottom = -6
		deck_button_content.add_theme_constant_override("separation", 2)
		deck_button_content.alignment = BoxContainer.ALIGNMENT_CENTER
		deck_button_content.mouse_filter = Control.MOUSE_FILTER_PASS
		deck_button.add_child(deck_button_content)
		var deck_name := _label("덱 「%s」" % str(deck.get("name", "덱")), 15, Color("#f3ece0"))
		deck_name.add_theme_font_override("font", DeckEditorHeadingFont)
		deck_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		deck_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		deck_button_content.add_child(deck_name)
		if not (deck.get("editions", []) as Array).is_empty():
			var editions := DeckEditionList.build(deck.get("editions", []), deck.get("edition_colors", {}), DeckEditorHeadingFont, 13, Color("#d7caa8"), 5)
			editions.alignment = FlowContainer.ALIGNMENT_CENTER
			deck_button_content.add_child(editions)
		var deck_count := _label("%d / %d장" % [deck_cards.size(), int(deck.get("capacity", 25))], 13, Color("#c7bfb0"))
		deck_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		deck_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		deck_button_content.add_child(deck_count)
		var is_selected := deck_id == pending_battle_deck_id
		var btn_style := StyleBoxFlat.new()
		btn_style.bg_color = Color("#3a2716") if is_selected else Color("#181917")
		btn_style.border_color = Color("#db8a3d") if is_selected else Color("#4c4538")
		btn_style.set_border_width_all(2 if is_selected else 1)
		btn_style.set_corner_radius_all(4)
		var btn_hover := btn_style.duplicate() as StyleBoxFlat
		btn_hover.bg_color = Color("#4a321b") if is_selected else Color("#242420")
		btn_hover.border_color = Color("#db8a3d")
		deck_button.add_theme_stylebox_override("normal", btn_style)
		deck_button.add_theme_stylebox_override("hover", btn_hover)
		deck_button.add_theme_stylebox_override("pressed", btn_hover)
		deck_choices.add_child(deck_button)

	var selected_name := _label("덱 「%s」 구성" % str(selected_deck.get("name", "덱")), 15, Color("#e4dfd5"))
	selected_name.add_theme_font_override("font", DeckEditorHeadingFont)
	body.add_child(selected_name)

	var cards_scroll := ScrollContainer.new()
	cards_scroll.custom_minimum_size.y = minf(cards_needed_h, max_cards_h)
	cards_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cards_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if needs_card_scroll else ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(cards_scroll)
	var card_flow := HFlowContainer.new()
	card_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_flow.add_theme_constant_override("h_separation", 8)
	card_flow.add_theme_constant_override("v_separation", 8)
	card_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	cards_scroll.add_child(card_flow)
	for group in grouped_cards:
		var card: Dictionary = _deck_editor_group_representative(group)
		var group_ids: Array = group.get("ids", [])
		var count := group_ids.size()
		card_flow.add_child(_battle_deck_check_card_widget(card, count))

	var divider_bottom := ColorRect.new()
	divider_bottom.custom_minimum_size.y = 1
	divider_bottom.color = Color("#4c4538")
	column.add_child(divider_bottom)

	# Footer
	var footer_margin := MarginContainer.new()
	for m in ["margin_left", "margin_right"]:
		footer_margin.add_theme_constant_override(m, 20)
	for m in ["margin_top", "margin_bottom"]:
		footer_margin.add_theme_constant_override(m, 12)
	var footer_row := CenterContainer.new()
	var confirm := _button("전투 시작", Callable(self, "_confirm_battle_deck"), Vector2(180, 42))
	confirm.disabled = selected_deck.is_empty()
	var confirm_style := StyleBoxFlat.new()
	confirm_style.bg_color = Color("#6e4219")
	confirm_style.border_color = Color("#db8a3d")
	confirm_style.set_border_width_all(1)
	confirm_style.set_corner_radius_all(4)
	var confirm_hover := confirm_style.duplicate() as StyleBoxFlat
	confirm_hover.bg_color = Color("#875220")
	confirm.add_theme_stylebox_override("normal", confirm_style)
	confirm.add_theme_stylebox_override("hover", confirm_hover)
	confirm.add_theme_stylebox_override("pressed", confirm_hover)
	confirm.add_theme_color_override("font_color", Color("#fff5e6"))
	confirm.add_theme_font_override("font", DeckEditorHeadingFont)
	confirm.add_theme_font_size_override("font_size", 16)
	footer_row.add_child(confirm)
	footer_margin.add_child(footer_row)
	column.add_child(footer_margin)


func _select_battle_deck_preview(deck_id: String) -> void:
	pending_battle_deck_id = deck_id
	_show_battle_deck_check()


func _step_battle_deck_preview(delta: int) -> void:
	var owned_decks: Array = run_state.get("owned_decks", [])
	if owned_decks.size() <= 1:
		return
	var current_idx := 0
	for i in range(owned_decks.size()):
		if str(owned_decks[i].get("id", "")) == pending_battle_deck_id:
			current_idx = i
			break
	var next_idx := (current_idx + delta + owned_decks.size()) % owned_decks.size()
	_select_battle_deck_preview(str(owned_decks[next_idx].get("id", "")))


func _battle_deck_check_card_widget(card: Dictionary, count: int) -> Control:
	var stack_layers := mini(5, maxi(0, count - 1))
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(82 + stack_layers * 7, 82)
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	var card_view := CompactCardView.create(card, count,
		Callable(self, "_show_card_hover_preview"), Callable(self, "_hide_card_hover_preview"),
		Callable(self, "_hide_card_hover_preview"), blue_tooltip_theme, true)
	card_view.position.x = stack_layers * 7
	holder.add_child(card_view)
	return holder


func _confirm_battle_deck() -> void:
	_sync_active_deck()
	var selected_deck: Dictionary = {}
	for deck in run_state.get("owned_decks", []):
		if str(deck.get("id", "")) == pending_battle_deck_id:
			selected_deck = deck
			break
	if selected_deck.is_empty():
		return
	_close_battle_deck_check_modal()
	run_state["active_deck_id"] = pending_battle_deck_id
	run_state["deck"] = selected_deck.get("cards", []).duplicate(true)
	var encounter_position := pending_battle_enemy_position
	pending_battle_deck_id = ""
	pending_battle_enemy_position = Vector2i(-1, -1)
	_start_battle_now(encounter_position)


func _show_battle(keep_draw_phase: bool = false) -> void:
	if screen_name in ["battleFlee", "reward"]:
		return
	battle_draw_presentation.prepare_rebuild(self, keep_draw_phase)
	screen_name = "battle"
	battle_hand_card_widgets.clear()
	battle_pile_widgets.clear()
	battle_piles_scroll = null
	_clear_screen()
	if battle_state.get("status") == "lost":
		_show_defeat()
		return
	var battlefield_background := ColorRect.new()
	battlefield_background.color = COLOR_BATTLE_FELT
	battlefield_background.z_index = -10
	battlefield_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	battlefield_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(battlefield_background)
	move_child(battlefield_background, 0)
	var board = BattleBoardLayoutScript.new()
	active_battle_play_area = board
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.offset_left = 13
	board.offset_top = 13
	board.offset_right = -13
	board.offset_bottom = -13
	add_child(board)
	var battle_hud_overlay := Control.new()
	battle_hud_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	battle_hud_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battle_hud_overlay.z_index = 20
	add_child(battle_hud_overlay)
	var flee_button := _button("도주 (체력 -%d)" % BATTLE_FLEE_HP_COST, Callable())
	flee_button.name = "BattleFleeButton"
	battle_hud_overlay.add_child(flee_button)
	MapHudStyle.style_action_button(flee_button, map_hud_theme, "restart", map_control_font)
	var flee_size := flee_button.get_combined_minimum_size()
	flee_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	flee_button.offset_top = 8.0
	flee_button.offset_right = -14.0
	flee_button.offset_left = flee_button.offset_right - flee_size.x
	flee_button.offset_bottom = flee_button.offset_top + flee_size.y
	flee_button.focus_mode = Control.FOCUS_NONE
	active_battle_flee_button = flee_button
	active_battle_flee_progress = _hold_button_progress(flee_button, battle_flee_hold)
	_update_battle_flee_button()
	var give_up_button := _map_restart_button()
	give_up_button.name = "BattleGiveUpButton"
	give_up_button.focus_mode = Control.FOCUS_NONE
	battle_hud_overlay.add_child(give_up_button)
	var give_up_size := give_up_button.get_combined_minimum_size()
	give_up_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	give_up_button.offset_top = flee_button.offset_top
	give_up_button.offset_right = flee_button.offset_left - 8.0
	give_up_button.offset_left = give_up_button.offset_right - give_up_size.x
	give_up_button.offset_bottom = give_up_button.offset_top + give_up_size.y
	active_battle_give_up_button = give_up_button
	if map_debug_controller.session.active:
		var debug_kill_button := _button("적 즉시 처치", Callable(self, "_debug_kill_all_enemies"), Vector2(114, 34))
		debug_kill_button.name = "DebugKillEnemiesButton"
		debug_kill_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		debug_kill_button.offset_left = -128.0
		debug_kill_button.offset_top = flee_button.offset_bottom + 4.0
		debug_kill_button.offset_right = -14.0
		debug_kill_button.offset_bottom = debug_kill_button.offset_top + 34.0
		debug_kill_button.add_theme_font_size_override("font_size", 13)
		var kill_normal := _button_style(Color("#7a2d28"), Color("#c95a50"))
		kill_normal.content_margin_top = 4
		kill_normal.content_margin_bottom = 4
		var kill_hover := _button_style(Color("#963832"), Color("#f08074"))
		kill_hover.content_margin_top = 4
		kill_hover.content_margin_bottom = 4
		debug_kill_button.add_theme_stylebox_override("normal", kill_normal)
		debug_kill_button.add_theme_stylebox_override("hover", kill_hover)
		debug_kill_button.add_theme_stylebox_override("pressed", kill_normal)
		battle_hud_overlay.add_child(debug_kill_button)
	var player_column := VBoxContainer.new()
	player_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(player_column)
	board.player = player_column
	var files_margin := MarginContainer.new()
	files_margin.add_theme_constant_override("margin_left", 22)
	files_margin.add_theme_constant_override("margin_right", 22)
	files_margin.add_theme_constant_override("margin_top", 10)
	files_margin.add_theme_constant_override("margin_bottom", 10)
	board.add_child(files_margin)
	board.files = files_margin
	var center_files := VBoxContainer.new()
	center_files.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_files.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_files.add_theme_constant_override("separation", 4)
	files_margin.add_child(center_files)
	var center_drop = BattleDropButtonScript.new()
	_style_button(center_drop, "", Callable(), Vector2(0, 112))
	center_drop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_drop.target_kind = "center"
	center_drop.target_index = -1
	center_drop.accepts_battle_drops = _battle_drop_available()
	center_drop.drop_validator = Callable(self, "_is_valid_battle_drop")
	center_drop.drop_point_validator = Callable(self, "_is_outside_battle_hand")
	center_drop.card_dropped.connect(_on_battle_card_dropped)
	var center_drop_style := StyleBoxFlat.new()
	center_drop_style.bg_color = Color(1, 1, 1, 0)
	center_drop_style.set_border_width_all(0)
	center_drop_style.content_margin_left = 0
	center_drop_style.content_margin_top = 0
	center_drop_style.content_margin_right = 0
	center_drop_style.content_margin_bottom = 0
	for style_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		center_drop.add_theme_stylebox_override(style_name, center_drop_style)
	board.add_child(center_drop)
	board.center = center_drop
	var enemy_column := BattleEnemyLayout.new()
	board.add_child(enemy_column)
	board.enemies = enemy_column
	var resource_cluster := _battle_resource_cluster()
	battle_hud_overlay.add_child(resource_cluster)
	resource_cluster.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	resource_cluster.offset_left = -168
	resource_cluster.offset_top = -224
	resource_cluster.offset_right = -44
	resource_cluster.offset_bottom = -100
	var player_panel := VBoxContainer.new()
	player_panel.name = "BattlePlayerPanel"
	player_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_panel.add_theme_constant_override("separation", 6)
	player_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	player_column.add_child(player_panel)
	player_panel.add_child(_battle_player_identity())
	var player_indicator_flow := HFlowContainer.new()
	player_indicator_flow.name = "BattlePlayerIndicators"
	player_indicator_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player_indicator_flow.add_theme_constant_override("h_separation", 6)
	player_indicator_flow.add_theme_constant_override("v_separation", 6)
	player_panel.add_child(player_indicator_flow)
	enemy_column.vertical_reference = player_panel.find_child("PlayerPortrait", true, false)
	enemy_column.vertical_reference.item_rect_changed.connect(enemy_column._arrange, CONNECT_DEFERRED)
	player_column.item_rect_changed.connect(enemy_column._arrange, CONNECT_DEFERRED)
	_populate_battle_player_indicators(player_indicator_flow)
	var battle_content := center_files
	var encounter_enemies: Array = battle_state.get("enemies", [])
	if not encounter_enemies.is_empty():
		var crowded_enemies := encounter_enemies.size() > 2
		for enemy_index in range(encounter_enemies.size()):
			var enemy: Dictionary = encounter_enemies[enemy_index]
			if int(enemy.get("hp", 0)) <= 0 and not battle_card_presentation.dying.has(enemy_index):
				continue
			var target_button = BattleDropButtonScript.new()
			target_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_build_enemy_target_button(target_button, enemy, enemy_index)
			target_button.target_kind = "enemy"
			target_button.target_index = enemy_index
			target_button.accepts_battle_drops = _battle_drop_available()
			target_button.drop_validator = Callable(self, "_is_valid_battle_drop")
			target_button.card_dropped.connect(_on_battle_card_dropped)
			target_button.disabled = int(enemy.get("hp", 0)) <= 0
			if target_button.disabled:
				target_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
			enemy_column.add_child(target_button)
			battle_enemy_widgets[enemy_index] = target_button
	_bind_battle_player_effects(player_panel)

	var piles_scroll := ScrollContainer.new()
	piles_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	piles_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	piles_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	piles_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	piles_scroll.scroll_horizontal_by_default = true
	battle_piles_scroll = piles_scroll
	battle_content.add_child(piles_scroll)
	var file_vertical_bar := piles_scroll.get_v_scroll_bar()
	var balance_file_margins := func() -> void:
		if not files_margin.is_inside_tree():
			return
		# Files use a fixed left inset; scrollbar visibility must not shift the group.
		files_margin.add_theme_constant_override("margin_left", 22)
	file_vertical_bar.visibility_changed.connect(balance_file_margins, CONNECT_DEFERRED)
	file_vertical_bar.resized.connect(balance_file_margins, CONNECT_DEFERRED)
	balance_file_margins.call_deferred()
	var piles_row := HBoxContainer.new()
	enemy_column.files_reference = piles_row
	piles_row.add_theme_constant_override("separation", 12)
	piles_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	piles_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var piles_layout := BattleFilesLayoutScript.new()
	piles_layout.layout_changed.connect(enemy_column._arrange, CONNECT_DEFERRED)
	piles_layout.row = piles_row
	piles_layout.add_child(piles_row)
	piles_scroll.add_child(piles_layout)
	for pile_index in range(battle_state["piles"].size()):
		var pile_widget := _pile_button(pile_index)
		battle_pile_widgets.append(pile_widget)
		piles_row.add_child(pile_widget)
	var draw_files: Array = battle_state.get("refill_draw_files", [])
	if battle_state.get("opening_draw_pending", false) and not battle_draw_presentation.active:
		draw_files = BattleRules.unsealed_file_indexes(battle_state)
	battle_draw_presentation.show_file_lights(self, draw_files)

	# The file scroll's empty lower area must not intercept player portrait hover.
	# Hand cards are added afterwards and retain input priority in their own area.
	board.move_child(player_column, board.get_child_count() - 1)
	var hand_fan := BattleHandFanScript.new()
	hand_fan.reveal_queued_for_choice = int(battle_state.get("pending_discard_count", 0)) > 0
	active_battle_hand_area = hand_fan
	hand_fan.z_index = 6
	board.add_child(hand_fan)
	board.hand = hand_fan
	piles_layout.center_reference = hand_fan
	hand_fan.item_rect_changed.connect(piles_layout._queue_layout, CONNECT_DEFERRED)
	hand_fan.layout_height_changed.connect(func(height: float) -> void:
		board.hand_height = height
		board.arrange()
	)
	var hand_cards: Array[Control] = []
	var pending_play_card_id := int(battle_state.get("pending_play_card_id", -1))
	for card in battle_state["hand"]:
		if int(card.get("id", -1)) == pending_play_card_id:
			continue
		var card_widget := _card_widget(card)
		battle_draw_presentation.prepare_hand_widget(int(card.get("id", -1)), card_widget)
		battle_hand_card_widgets[int(card.get("id", -1))] = card_widget
		hand_cards.append(card_widget)
	hand_fan.set_cards(hand_cards)
	battle_draw_presentation.lock_hand_input(hand_fan)
	for pile_widget in battle_pile_widgets:
		var exclusions: Array[Control] = []
		for hand_widget in battle_hand_card_widgets.values():
			if hand_widget is Control:
				exclusions.append(hand_widget)
		for enemy_widget in _battle_enemy_drop_controls():
			exclusions.append(enemy_widget)
		pile_widget.drop_exclusion_controls = exclusions

	var hand_draw_pending := BattleRules.has_pending_hand_draw(battle_state)
	var advance_label := "%d턴 종료" % int(battle_state.get("turn", 1))
	if hand_draw_pending:
		advance_label = "첫 손패 뽑기" if battle_state.get("opening_draw_pending", false) else "카드 뽑기"
	var end_button := _button(advance_label, Callable(self, "_end_turn"), Vector2(164, 60))
	active_battle_end_button = end_button
	if battle_turn_resolving:
		end_button.text = "턴 진행 중"
	end_button.tooltip_text = ""
	end_button.disabled = battle_play_queue.busy or not battle_play_queue.entries.is_empty() or battle_turn_resolving or battle_draw_presentation.active or int(battle_state.get("pending_draws", 0)) > 0 \
		or int(battle_state.get("pending_pile_draw_count", 0)) > 0 \
		or int(battle_state.get("pending_discard_count", 0)) > 0 \
		or int(battle_state.get("pending_play_card_id", -1)) >= 0 \
		or str(battle_state.get("pending_pile_operation", "")) != ""
	battle_hud_overlay.add_child(end_button)
	end_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	end_button.offset_left = -188
	end_button.offset_top = -84
	end_button.offset_right = -24
	end_button.offset_bottom = -24
	end_button.add_theme_font_size_override("font_size", 18)
	var end_turn_font := FontVariation.new()
	end_turn_font.base_font = preload("res://assets/fonts/PretendardVariable.woff2")
	end_turn_font.variation_opentype = {
		TextServerManager.get_primary_interface().name_to_tag("wght"): 700.0
	}
	end_button.add_theme_font_override("font", end_turn_font)
	end_button.add_theme_color_override("font_color", Color("#252525"))
	end_button.add_theme_color_override("font_hover_color", Color("#b52d29"))
	end_button.add_theme_color_override("font_pressed_color", Color("#b52d29"))
	var end_turn_style := _button_style(Color("#d7d2c6"), Color("#a5a396"))
	var end_turn_hover_style := _button_style(Color("#f4ead6"), Color("#a5a396"))
	end_button.add_theme_stylebox_override("normal", end_turn_style)
	end_button.add_theme_stylebox_override("hover", end_turn_hover_style)
	end_button.add_theme_stylebox_override("pressed", end_turn_hover_style)
	board.arrange.call_deferred()
	if not battle_card_ledger_open.is_empty():
		_show_battle_card_ledger()
	battle_forge_presentation.on_view_built(self)
	if battle_state.get("status") == "won":
		_finish_battle_win()
	else:
		var hold_guide := BattleHoldGuide.new()
		hold_guide.name = "BattleHoldGuide"
		hold_guide.game_ref = weakref(self)
		add_child(hold_guide)
		if hand_draw_pending:
			var draw_focus := BattleChoiceFocus.new()
			draw_focus.name = "BattleChoiceFocus"
			draw_focus.configure([], [piles_scroll, end_button, resource_cluster, flee_button], "", false, [], false)
			add_child(draw_focus)
		else:
			_add_battle_choice_focus()


func _add_battle_choice_focus() -> void:
	var focus_controls: Array[Control] = []
	var focus_visuals: Array[Control] = []
	var prompt := ""
	var prompt_above_focus := false
	var file_choice := false
	var pending_draws := int(battle_state.get("pending_draws", 0))
	var pending_file_draws := int(battle_state.get("pending_pile_draw_count", 0))
	var pending_discards := int(battle_state.get("pending_discard_count", 0))
	var pile_operation := str(battle_state.get("pending_pile_operation", ""))
	if pending_draws > 0 or pending_file_draws > 0:
		file_choice = true
		var remaining := pending_draws if pending_draws > 0 else 1
		prompt = "드로우할 파일을 선택하세요. (남은 %d회)" % remaining
		for index in range(battle_pile_widgets.size()):
			if BattleRules.can_draw_from_file(battle_state, index):
				focus_controls.append(battle_pile_widgets[index])
	elif pending_discards > 0:
		prompt = "버릴 카드를 선택하세요. (남은 %d장)" % pending_discards
		prompt_above_focus = true
		for card_id in battle_hand_card_widgets:
			var widget: Control = battle_hand_card_widgets[card_id]
			if int(card_id) != int(battle_state.get("pending_play_card_id", -1)):
				focus_controls.append(widget)
		if not focus_controls.is_empty() and is_instance_valid(active_battle_hand_area):
			focus_visuals.append(active_battle_hand_area)
	elif pile_operation != "":
		file_choice = true
		var operation_name := "버릴" if pile_operation == "discardTop" else "옮길"
		prompt = "%s 파일을 선택하세요. (남은 1회)" % operation_name
		for index in range(battle_pile_widgets.size()):
			if not battle_state["piles"][index].is_empty():
				focus_controls.append(battle_pile_widgets[index])
	if file_choice:
		for control in focus_controls:
			var previews: Variant = control.get("file_drag_previews")
			if previews is Dictionary:
				for preview in previews.values():
					if preview is Control:
						focus_visuals.append(preview)
	if prompt.is_empty():
		return
	var obstacles: Array[Control] = []
	for pile_widget in battle_pile_widgets:
		obstacles.append(pile_widget)
	for hand_widget in battle_hand_card_widgets.values():
		if hand_widget is Control:
			obstacles.append(hand_widget)
	var focus := BattleChoiceFocus.new()
	focus.name = "BattleChoiceFocus"
	focus.pointer_provider = func() -> Vector2: return pointer_position
	focus_visuals.append(active_battle_flee_button)
	obstacles.append(active_battle_flee_button)
	focus.configure(focus_controls, focus_visuals, prompt, prompt_above_focus, obstacles, true, active_battle_flee_button)
	add_child(focus)


func _toggle_battle_card_ledger(view_id: String) -> void:
	battle_card_ledger_open = "" if battle_card_ledger_open == view_id else view_id
	_show_battle()


func _show_battle_card_ledger() -> void:
	var cards: Array = []
	var title := "현재 덱"
	match battle_card_ledger_open:
		"deck":
			cards = run_state.get("deck", [])
		"piles":
			title = "파일에 존재하는 카드"
			for pile in battle_state.get("piles", []):
				cards.append_array(pile)
		"discard":
			title = "버린 카드"
			cards = battle_state.get("discard", [])
	var panel := PanelContainer.new()
	panel.position = Vector2(26, 70)
	panel.size = Vector2(420, 260)
	panel.custom_minimum_size = panel.size
	panel.z_index = 40
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#080e0b")
	panel_style.border_color = Color(1, 1, 1, 0.42)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(5)
	panel_style.content_margin_left = 10
	panel_style.content_margin_top = 10
	panel_style.content_margin_right = 10
	panel_style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	panel.add_child(body)
	var header := HBoxContainer.new()
	var title_label := _label(title, 15, COLOR_TEXT)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	var close_button := _button("닫기", Callable(self, "_toggle_battle_card_ledger").bind(battle_card_ledger_open), Vector2(56, 30))
	header.add_child(close_button)
	body.add_child(header)
	var cards_scroll := ScrollContainer.new()
	cards_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(cards_scroll)
	var cards_flow := HFlowContainer.new()
	cards_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_flow.add_theme_constant_override("h_separation", 6)
	cards_flow.add_theme_constant_override("v_separation", 6)
	cards_scroll.add_child(cards_flow)
	var grouped_cards: Array = CardGrouping.group_cards(cards)
	if grouped_cards.is_empty():
		cards_flow.add_child(_label("카드 없음", 12, COLOR_MUTED))
	else:
		for group in grouped_cards:
			var card_count := int(group["count"])
			var card_view: Control = CompactCardView.create(
				group["card"], card_count,
				Callable(self, "_show_card_hover_preview"),
				Callable(self, "_hide_card_hover_preview"),
				Callable(self, "_hide_card_hover_preview"),
				blue_tooltip_theme
			)
			var stack_margin := float(mini(5, maxi(0, card_count - 1)) * 7)
			if stack_margin > 0.0:
				var card_holder := Control.new()
				card_holder.custom_minimum_size = Vector2(
					card_view.custom_minimum_size.x + stack_margin, card_view.custom_minimum_size.y)
				card_holder.mouse_filter = Control.MOUSE_FILTER_PASS
				card_view.position.x = stack_margin
				card_holder.add_child(card_view)
				cards_flow.add_child(card_holder)
			else:
				cards_flow.add_child(card_view)


func _battle_state_for_card_play() -> Dictionary:
	return battle_draw_presentation.pending_final_state if battle_play_queue.accepting(self) else battle_state


func _can_begin_card_play(card: Dictionary) -> bool:
	var state := _battle_state_for_card_play()
	return _battle_drop_available() and not BattleRules.has_pending_hand_draw(state) \
		and battle_card_ledger_open.is_empty() and CardUse.is_playable(card) \
		and not battle_play_queue.contains(int(card.get("id", -1))) \
		and BattleRules._hand_card_index(state.get("hand", []), int(card.get("id", -1))) >= 0 \
		and not BattleRules.StatusRules.card_limit_reached(state) \
		and BattleRules.has_play_resources(state, card) \
		and BattleRules.can_pay_card_cost(state, card) \
		and state.get("hand", []).size() - 1 >= int(card.get("discard_cost", 0))


func _battle_drop_available() -> bool:
	if battle_play_queue.accepting(self):
		return true
	return not battle_turn_resolving and not battle_draw_presentation.active and battle_play_queue.ready(battle_state)


func _build_enemy_target_button(target_button: Button, enemy: Dictionary, enemy_index: int) -> void:
	var intent_state := battle_state.duplicate(true)
	BattleRules._load_enemy_aliases(intent_state, enemy_index)
	BattleRules._refresh_enemy_intent(intent_state)
	var statuses: Array = []
	for status_text in _enemy_status_text(enemy).split(" · ", false):
		statuses.append(BattleIndicatorBadge.status(status_text, _enemy_status_tooltip(enemy, status_text), true))
	BattleEnemyView.populate(target_button, enemy, intent_state, statuses,
		Callable(self, "_select_enemy_target").bind(enemy_index), _enemy_trait_tooltip(enemy),
		battle_state.get("enemies", []).size() > 2,
		selected_battle_hand_card_id >= 0 and _card_can_target_enemy(_battle_hand_card(selected_battle_hand_card_id)))
	BattleEnemyView.set_display_hp(target_button, battle_card_presentation.view_hp(enemy_index, int(enemy.get("hp", 0))), false)


func _refresh_battle_enemy_presentation(enemy_index: int) -> void:
	var enemies: Array = battle_state.get("enemies", [])
	var widget: Control = battle_enemy_widgets.get(enemy_index)
	if is_instance_valid(widget) and enemy_index >= 0 and enemy_index < enemies.size():
		BattleEnemyView.set_display_hp(widget,
			battle_card_presentation.view_hp(enemy_index, int(enemies[enemy_index].get("hp", 0))),
			not battle_draw_presentation._reduced_motion())


func _populate_battle_player_indicators(player_indicator_flow: HFlowContainer) -> void:
	BattleRules.sync_hand_stats(battle_state)
	var player_statuses: Array[String] = []
	if int(battle_state.get("player_weak", 0)) > 0:
		player_statuses.append("약화 %d" % int(battle_state["player_weak"]))
	if int(battle_state.get("player_vulnerable", 0)) > 0:
		player_statuses.append("취약 %d" % int(battle_state["player_vulnerable"]))
	for kind in ["corrosion", "paralysis", "confusion"]:
		if int(battle_state.get("player_" + kind, 0)) > 0:
			player_statuses.append("%s %d" % [BattleRules.StatusRules.LABELS[kind], battle_state["player_" + kind]])
	var displayed_strength := int(battle_state.get("strength", 0))
	if displayed_strength != 0:
		player_statuses.append("힘 %d" % displayed_strength)
	var displayed_agility := int(battle_state.get("agility", 0))
	if displayed_agility != 0:
		player_statuses.append("강인함 %d" % displayed_agility)
	if int(battle_state.get("player_invulnerability_turns", 0)) > 0:
		player_statuses.append("무적 %d" % int(battle_state["player_invulnerability_turns"]))
	if bool(battle_state.get("repeat_next_attack", false)):
		player_statuses.append("다음 공격 ×2")
	if bool(battle_state.get("double_next_attack_damage", false)):
		player_statuses.append("다음 공격 피해 ×2")
	if int(battle_state.get("next_card_echo_triggers", 0)) > 1:
		player_statuses.append("다음 카드 ×3")
	if not player_statuses.is_empty():
		for status_text in player_statuses:
			player_indicator_flow.add_child(BattleIndicatorBadge.create(
				BattleIndicatorBadge.status(status_text, _battle_status_tooltip(status_text))))
	var dice_entries := BattleRules.DiceRules.sorted_display_entries(battle_state)
	if not dice_entries.is_empty():
		for die_entry in dice_entries:
			var eff_val := int(die_entry.get("effective", 0))
			player_indicator_flow.add_child(BattleIndicatorBadge.create({
				"id": "dice",
				"category": "buff",
				"text": "주사위 %d" % eff_val,
				"title": "주사위 %d" % eff_val,
				"number": str(eff_val),
				"tooltip": "",
				"tooltip_kind": "status",
			}))
	var expiring_bonuses := PackedStringArray()
	var pending_strength_loss := int(battle_state.get("pending_strength_loss", 0))
	if pending_strength_loss > 0:
		expiring_bonuses.append("턴 종료 시 힘을 %d 잃습니다." % pending_strength_loss)
	var pending_resistance_loss := int(battle_state.get("pending_magic_resistance_loss", 0))
	if pending_resistance_loss > 0:
		expiring_bonuses.append("턴 종료 시 마법 저항을 %d 잃습니다." % pending_resistance_loss)
	if not expiring_bonuses.is_empty():
		player_indicator_flow.add_child(BattleIndicatorBadge.create({
			"id": "expiry", "category": "status", "title": "턴 종료 시 감소",
			"tooltip": "\n".join(expiring_bonuses), "tooltip_kind": "status",
		}))
	var battle_edition_ids: Array = battle_state.get("deck_editions", [])
	if not battle_edition_ids.is_empty():
		for edition_value in battle_edition_ids:
			var edition_id := str(edition_value)
			if not DeckEditions.PERSISTENT_BATTLE_IDS.has(edition_id):
				continue
			player_indicator_flow.add_child(BattleIndicatorBadge.create({
				"id": "edition", "category": "edition", "text": DeckEditions.label(edition_id),
				"color": DeckEditions.COLORS.get(edition_id, "#d7caa8"),
				"tooltip_kind": "edition", "edition_id": edition_id,
			}, 12))
	var active_rules: Array = battle_state.get("active_rule_cards", [])
	if not active_rules.is_empty():
		for active_rule in active_rules:
			player_indicator_flow.add_child(BattleIndicatorBadge.create({
				"id": "rule", "category": "rule", "text": str(active_rule.get("name", "룰")),
				"tooltip_kind": "card", "card": active_rule,
			}))


func _refresh_battle_step_effects(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	# Render the recorded step without advancing the authoritative battle state.
	var saved := battle_state
	battle_state = snapshot
	var flow := find_child("BattlePlayerIndicators", true, false) as HFlowContainer
	if is_instance_valid(flow):
		for child in flow.get_children():
			flow.remove_child(child)
			child.queue_free()
		_populate_battle_player_indicators(flow)
		_bind_battle_player_effects(flow.get_parent())
	var enemies: Array = snapshot.get("enemies", [])
	for index in enemies.size():
		var widget: Control = battle_enemy_widgets.get(index)
		if not is_instance_valid(widget):
			continue
		BattleEnemyView.set_display_hp(widget, int(enemies[index]["hp"]), false)
		var statuses: Array = []
		for text in _enemy_status_text(enemies[index]).split(" · ", false):
			statuses.append(BattleIndicatorBadge.status(text, _enemy_status_tooltip(enemies[index], text), true))
		BattleEnemyView.refresh_statuses(widget, statuses)
	battle_state = saved


func _battle_enemy_visual(enemy_index: int) -> Button:
	var button := Button.new()
	var enemies: Array = battle_state.get("enemies", [])
	if enemy_index >= 0 and enemy_index < enemies.size():
		_build_enemy_target_button(button, enemies[enemy_index], enemy_index)
		var source: Control = battle_enemy_widgets.get(enemy_index)
		if is_instance_valid(source):
			BattleEnemyView.set_consumed_attack_hits(button, int(source.get_meta("consumed_attack_hits", 0)))
			if source.has_meta("remaining_intent_description"):
				BattleEnemyView.set_effect_description(button, str(source.get_meta("remaining_intent_description")))
			BattleEnemyView.consume_intent(button, bool(source.get_meta("attack_done", false)), bool(source.get_meta("effects_done", false)))
	return button


func _enemy_self_destruct_countdown(enemy: Dictionary) -> int:
	return BattleStatusText.enemy_self_destruct_countdown(enemy)


func _enemy_status_text(enemy: Dictionary) -> String:
	return BattleStatusText.enemy_status_text(enemy, battle_state)


func _enemy_status_tooltip(enemy: Dictionary, status_text: String) -> String:
	return BattleStatusText.enemy_status_tooltip(enemy, status_text)


func _enemy_trait_tooltip(enemy: Dictionary) -> String:
	return BattleStatusText.enemy_trait_tooltip(enemy)


func _battle_status_tooltip(status_text: String) -> String:
	return BattleStatusText.battle_status_tooltip(status_text)


func _pile_button(pile_index: int) -> Button:
	var pile: Array = battle_state["piles"][pile_index]
	var pending_pile_operation := str(battle_state.get("pending_pile_operation", ""))
	var discard_target_count := _discard_target_count_for_file(pile_index)
	var sealed := BattleRules.sealed_file_indexes(battle_state).has(pile_index)
	var button = BattleDropButtonScript.new()
	var empty_label := "+" if pile.is_empty() else ""
	_style_button(button, empty_label, Callable(self, "_on_pile_pressed").bind(pile_index), Vector2(PILE_CARD_WIDTH, PILE_CARD_HEIGHT))
	button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	button.target_kind = "file"
	button.target_index = pile_index
	button.accepts_battle_drops = _battle_drop_available()
	button.drop_validator = Callable(self, "_is_valid_battle_drop")
	button.drop_style_resolver = Callable(self, "_battle_drop_style")
	button.card_dropped.connect(_on_battle_card_dropped)
	button.file_drag_cards = pile.duplicate(true)
	button.file_stack_offset = PILE_STACK_OFFSET
	var empty_frame := _pile_target_style(Color("#777d77"))
	var frame := empty_frame if pile.is_empty() else _pile_target_style(Color.TRANSPARENT)
	button.add_theme_stylebox_override("pressed", _pile_target_style(COLOR_GOLD))
	if not pile.is_empty():
		var visible_stack_count := pile.size() - 1
		for stack_index in range(visible_stack_count):
			var stacked_card: Dictionary = pile[stack_index]
			var card_position := Vector2(0, float(stack_index) * PILE_STACK_OFFSET)
			if bool(stacked_card.get("revealed", false)):
				var stack_preview := _card_widget(stacked_card, false, false)
				stack_preview.position = card_position
				stack_preview.custom_minimum_size = Vector2(PILE_CARD_WIDTH, PILE_CARD_HEIGHT)
				stack_preview.size = stack_preview.custom_minimum_size
				CardVisualScale.apply(stack_preview, PILE_CARD_SCALE)
				stack_preview.pivot_offset = Vector2.ZERO
				button.add_child(stack_preview)
				stack_preview.set_deferred("size", CardVisualScale.BASE_SIZE)
				button.file_drag_previews[stack_index] = stack_preview
			else:
				var card_back := _battle_card_back()
				card_back.custom_minimum_size = Vector2(PILE_CARD_WIDTH, PILE_CARD_HEIGHT)
				card_back.size = Vector2(PILE_CARD_WIDTH, PILE_CARD_HEIGHT)
				card_back.position = card_position
				card_back.mouse_filter = Control.MOUSE_FILTER_PASS
				button.add_child(card_back)
				button.file_drag_previews[stack_index] = card_back
		var top_card: Dictionary = pile.back()
		var top_card_y := float(visible_stack_count) * PILE_STACK_OFFSET
		if bool(top_card.get("revealed", false)):
			var preview := _card_widget(top_card, false, false)
			preview.position = Vector2(0, top_card_y)
			preview.custom_minimum_size = Vector2(PILE_CARD_WIDTH, PILE_CARD_HEIGHT)
			preview.size = preview.custom_minimum_size
			CardVisualScale.apply(preview, PILE_CARD_SCALE)
			preview.pivot_offset = Vector2.ZERO
			button.add_child(preview)
			preview.set_deferred("size", CardVisualScale.BASE_SIZE)
			button.set("drag_preview_widget", preview)
			button.file_drag_previews[visible_stack_count] = preview
		else:
			var card_back := _battle_card_back()
			card_back.custom_minimum_size = Vector2(PILE_CARD_WIDTH, PILE_CARD_HEIGHT)
			card_back.size = Vector2(PILE_CARD_WIDTH, PILE_CARD_HEIGHT)
			card_back.position = Vector2(0, top_card_y)
			card_back.mouse_filter = Control.MOUSE_FILTER_PASS
			button.add_child(card_back)
			button.file_drag_previews[visible_stack_count] = card_back
		button.custom_minimum_size.y = maxf(PILE_CARD_HEIGHT, top_card_y + PILE_CARD_HEIGHT)
	if not pile.is_empty() and _battle_drop_available():
		button.drag_payload = {
			"kind": "battle-card",
			"source": "file",
			"source_index": pile_index,
		}
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if selected_source.get("type") == "pile" and selected_source.get("pile_index") == pile_index:
		button.add_theme_color_override("font_color", COLOR_GOLD)
		frame = _pile_target_style(COLOR_GOLD)
	elif pending_pile_operation != "" and not pile.is_empty():
		button.add_theme_color_override("font_color", COLOR_ORANGE)
		frame = _pile_target_style(COLOR_ORANGE)
	elif str(battle_state.get("pending_pile_operation", "")) == "" and BattleRules.can_draw_from_file(battle_state, pile_index):
		button.add_theme_color_override("font_color", COLOR_ORANGE)
		frame = _pile_target_style(COLOR_ORANGE)
	elif discard_target_count > 0:
		button.add_theme_color_override("font_color", COLOR_RED)
		var discard_style := _pile_target_style(COLOR_RED)
		discard_style.bg_color = Color("#b92727")
		discard_style.bg_color.a = 0.13
		frame = discard_style
	button.set_file_frame_styles(frame, empty_frame)
	if discard_target_count > 0 or sealed:
		var discard_warning = BattleFileDiscardWarning.new()
		discard_warning.name = "BattleFileDiscardWarning"
		discard_warning.configure(discard_target_count, sealed)
		discard_warning.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		discard_warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(discard_warning)
		button.track_file_frame(discard_warning)
	return button


func _battle_card_back() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#fbfaf5")
	style.border_color = Color("#454545")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	panel.add_theme_stylebox_override("panel", style)
	panel.clip_contents = true
	var pattern := TextureRect.new()
	pattern.texture = CardBackTexture
	pattern.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pattern.stretch_mode = TextureRect.STRETCH_SCALE
	pattern.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(pattern)
	return panel


func _pile_target_style(outline: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = outline
	style.set_border_width_all(1 if outline.a > 0.0 else 0)
	style.set_corner_radius_all(0)
	style.content_margin_left = 0
	style.content_margin_top = 0
	style.content_margin_right = 0
	style.content_margin_bottom = 0
	return style


func _on_battle_card_dropped(payload: Dictionary, target_kind: String, target_index: int) -> void:
	if not _battle_drop_available() or str(payload.get("kind", "")) != "battle-card":
		return
	var source := str(payload.get("source", ""))
	if not payload.has("card_id"):
		return
	var card_id := int(payload.get("card_id", -1))
	if target_kind == "center" and source == "hand":
		_play_card(card_id, payload.get("held_origin", {}))
		return
	elif target_kind == "file":
		if battle_play_queue.busy or not battle_play_queue.entries.is_empty():
			return
		var moving_card := _battle_hand_card(card_id)
		var next_state := BattleRules.move_cards_to_file(battle_state, payload, target_index)
		var placed := _is_plain_placement(battle_state, next_state)
		var held_origin: Dictionary = payload.get("held_origin", {})
		if source == "hand" and held_origin.has("pose") and not moving_card.is_empty() \
				and BattleRules._hand_card_index(next_state.get("hand", []), card_id) < 0 \
				and target_index >= 0 and target_index < battle_pile_widgets.size():
			var items: Array = [{"card": moving_card, "origin": held_origin}]
			# A taller pile or smaller hand can change the fitted file scale. Lay out
			# the final state first and hide its new top card while the held card flies.
			battle_draw_presentation.active = true
			battle_draw_presentation.pending_final_state = next_state
			battle_state = next_state
			_show_battle(true)
			var landing_card: Control = battle_pile_widgets[target_index].drag_preview_widget
			if is_instance_valid(landing_card):
				landing_card.modulate.a = 0.0
				var layout_ticket := battle_draw_presentation.generation
				await get_tree().process_frame
				await get_tree().process_frame
				if screen_name != "battle" or layout_ticket != battle_draw_presentation.generation \
						or not is_instance_valid(landing_card):
					return
				var destination := landing_card.get_global_rect()
				var ticket := await battle_draw_presentation.play_departures(self, items, next_state, "place", destination)
				if ticket < 0:
					return
			else:
				battle_draw_presentation.active = false
		if placed:
			game_audio.effect("place")
		battle_state = next_state
	elif target_kind == "enemy" and source == "hand":
		battle_play_queue.submit(self, card_id, target_index, payload.get("held_origin", {}))
		return
	else:
		return
	selected_source = {}
	selected_battle_hand_card_id = -1
	_show_battle()


func _discard_target_count_for_file(pile_index: int) -> int:
	var count := 0
	for enemy in battle_state.get("enemies", []):
		if int(enemy.get("hp", 0)) <= 0 or int(enemy.get("discard_pile_index", -1)) != pile_index:
			continue
		var actions: Array = enemy.get("actions", [])
		var action_index := int(enemy.get("action_index", 0))
		if action_index >= 0 and action_index < actions.size():
			var action: Dictionary = actions[action_index]
			count += maxi(0, int(action.get("discard_count", 0)) + int(enemy.get("action_discard_count", 0)))
	return count


func _card_widget(card: Dictionary, interactive: bool = true, sticker_tooltips: bool = true,
		keyword_tooltips: bool = true, use_battle_context: bool = true) -> Control:
	var panel = BattleCardDragSourceScript.new()
	panel.oversampling_with_scale = CanvasItem.OVERSAMPLING_WITH_SCALE_ENABLED
	panel.custom_minimum_size = Vector2(149.6, 210.1)
	# Full cards keep fixed dimensions, even inside a taller row.
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _card_style(card,
		interactive and screen_name == "battle" and int(card.get("id", -1)) == selected_battle_hand_card_id))
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.set_meta("targeted_card", CardUse.requires_target(card))
	if interactive and screen_name == "battle" and _battle_drop_available():
		panel.drag_payload = {
			"kind": "battle-card",
			"source": "hand",
			"card_id": int(card.get("id", -1)),
			"card_name": str(card.get("name", "카드")),
		}
	if interactive and screen_name == "battle" and battle_play_queue.contains(int(card.get("id", -1))):
		panel.drag_payload = {}
		panel.modulate.a = 1.0 if int(battle_state.get("pending_discard_count", 0)) > 0 else 0.0
		panel.set_meta("card_use_queued", true)
	if interactive and screen_name == "battle":
		panel.gui_input.connect(_on_battle_card_gui_input.bind(int(card.get("id", -1))))
	var body := Control.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(body)
	var header_panel := CompactCardView.RoleMark.new(card, CompactCardView.RoleMark.FULL_WIDTH, 4.0)
	header_panel.custom_minimum_size.y = 37
	header_panel.anchor_left = 0.0
	header_panel.anchor_top = 0.0
	header_panel.anchor_right = 1.0
	header_panel.anchor_bottom = 0.0
	header_panel.offset_left = 0.0
	header_panel.offset_top = 0.0
	header_panel.offset_right = 0.0
	header_panel.offset_bottom = 37.0
	header_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	header_panel.add_theme_stylebox_override("panel", _card_header_style(card))
	var cost: Label
	if card.has("cost") and CardUse.is_playable(card):
		var shown_cost = BattleRules.effective_card_cost(battle_state, card) \
			if screen_name == "battle" and use_battle_context else CardStickers.card_energy_cost(card)
		cost = _label(str(shown_cost), 22, Color.WHITE)
		cost.add_theme_font_override("font", battle_card_cost_font)
		cost.mouse_filter = Control.MOUSE_FILTER_PASS
	var title := _label(str(card.get("name", "카드")), CardTypefaces.NAME_SIZE, Color.WHITE)
	title.add_theme_font_override("font", battle_card_name_font)
	header_panel.add_title(title, cost, panel.custom_minimum_size.x - 4.0, CardTypefaces.NAME_SIZE)
	body.add_child(header_panel)
	var description := RichTextLabel.new()
	description.name = "BattleCardDescription"
	description.bbcode_enabled = true
	description.fit_content = false
	description.scroll_active = false
	description.add_theme_font_override("normal_font", battle_card_body_font)
	description.add_theme_font_size_override("normal_font_size", 14)
	description.add_theme_font_size_override("bold_font_size", 14)
	description.add_theme_font_size_override("italics_font_size", 14)
	description.add_theme_font_size_override("bold_italics_font_size", 14)
	description.add_theme_font_override("bold_font", battle_card_emphasis_font)
	description.add_theme_color_override("default_color", Color("#292b28"))
	description.language = "ko"
	description.add_theme_constant_override("line_separation", 3)
	var marked_description := _card_description(card, use_battle_context)
	description.text = CardDescriptionText.for_card(marked_description)
	for font_key in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
		description.add_theme_font_size_override(font_key, CardTypefaces.BODY_SIZE)
	description.set_meta("card_description_bbcode", description.text)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD
	if keyword_tooltips:
		TooltipBindings.bind_card(panel, card, marked_description)
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	description.mouse_filter = Control.MOUSE_FILTER_PASS
	var description_margin := MarginContainer.new()
	description_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	description_margin.offset_left = 4.0
	description_margin.offset_top = 30.0
	description_margin.offset_right = -4.0
	description_margin.offset_bottom = -14.0
	description_margin.add_theme_constant_override("margin_left", 1)
	description_margin.add_theme_constant_override("margin_top", 4)
	description_margin.add_theme_constant_override("margin_right", 1)
	description_margin.add_theme_constant_override("margin_bottom", 4)
	description_margin.mouse_filter = Control.MOUSE_FILTER_PASS
	description_margin.add_child(description)
	body.add_child(description_margin)
	var sticker_ids := CardStickers.card_sticker_ids(card)
	if not sticker_ids.is_empty():
		var sticker_row := HBoxContainer.new()
		sticker_row.add_theme_constant_override("separation", 0)
		sticker_row.anchor_left = 0.0
		sticker_row.anchor_top = 1.0
		sticker_row.anchor_right = 0.0
		sticker_row.anchor_bottom = 1.0
		sticker_row.offset_left = 4.0
		sticker_row.offset_top = -39.0
		sticker_row.offset_right = 4.0 + 35.0 * sticker_ids.size()
		sticker_row.offset_bottom = -4.0
		# Keep stickers in their card's draw order so the next file card covers them.
		sticker_row.z_index = 0
		sticker_row.mouse_filter = Control.MOUSE_FILTER_PASS
		for sticker_id in sticker_ids:
			var icon = StickerArtScript.new()
			icon.name = "Sticker_%s" % sticker_id
			icon.configure(sticker_id, 35.0)
			icon.set_meta("card_sticker_id", sticker_id)
			icon.theme = blue_tooltip_theme
			icon.mouse_filter = Control.MOUSE_FILTER_PASS
			if sticker_tooltips:
				TooltipBindings.bind_sticker(icon, sticker_id)
			sticker_row.add_child(icon)
		body.add_child(sticker_row)
	return panel


func _card_description(card: Dictionary, use_battle_context: bool = true) -> String:
	return CardDescriptionFormatter.format_markup(card, battle_state, screen_name == "battle" and use_battle_context)


func _play_card(card_id: int, held_origin: Dictionary = {}) -> void:
	battle_play_queue.submit(self, card_id, int(battle_state.get("target_enemy_index", 0)), held_origin)


func _execute_card_play(card_id: int, held_origin: Dictionary = {}) -> void:
	if battle_turn_resolving or battle_draw_presentation.active:
		return
	var played_card := _battle_hand_card(card_id)
	if CardUse.is_playable(played_card) and not BattleRules.can_pay_card_cost(battle_state, played_card):
		_reject_card_play(played_card)
		return
	var source_rect := Rect2()
	var source_widget: Control = battle_hand_card_widgets.get(card_id)
	if is_instance_valid(source_widget):
		source_rect = source_widget.get_global_rect()
	var origins := battle_draw_presentation.capture_origins(self)
	var play_view: Dictionary = {}
	var resolved := BattleRules.play_card(battle_state, card_id, play_view)
	RunSave.consume_permanent_cards(run_state, resolved.get("permanent_consumed", {}), battle_state.get("permanent_consumed", {}))
	var next_state := battle_card_presentation.prepare_action(self, battle_state, resolved, play_view)
	selected_source = {}
	selected_battle_hand_card_id = -1
	var parachute_target_file := -1
	if not played_card.is_empty() and CardStickers.has_sticker(played_card, "parachute"):
		for file_index in range(next_state.get("piles", []).size()):
			for file_card in next_state["piles"][file_index]:
				if int(file_card.get("id", -1)) == card_id:
					parachute_target_file = file_index
					break
			if parachute_target_file >= 0:
				break
	if not played_card.is_empty() and (BattleRules._hand_card_index(next_state.get("hand", []), card_id) < 0 \
			or int(next_state.get("pending_play_card_id", -1)) == card_id):
		# Attack sounds follow individual impacts, including attacks waiting for a discard.
		if not CardUse.is_attack(played_card) or (play_view.get("hits", []).is_empty() and int(next_state.get("pending_play_card_id", -1)) != card_id):
			game_audio.play_card(played_card)
		var destination := active_battle_play_area.get_global_rect() if is_instance_valid(active_battle_play_area) else get_viewport_rect()
		if CardUse.requires_target(played_card):
			var enemy_target: Control = battle_enemy_widgets.get(int(battle_state.get("target_enemy_index", 0)))
			if is_instance_valid(enemy_target):
				destination = enemy_target.get_global_rect()
		var departure_origin := held_origin
		if is_instance_valid(battle_play_queue.view):
			departure_origin = battle_play_queue.view.begin(card_id)
		var items: Array = [{"card": played_card, "source": source_widget, "origin": departure_origin,
			"exit_center": get_viewport_rect().end + Vector2(70, 70)}]
		var mode := "play" if CardUse.requires_target(played_card) else "staged_play"
		var phase_ticket := await battle_draw_presentation.play_departures(self, items, next_state, mode, destination)
		if phase_ticket < 0:
			return
	# Keep a newly held card alive until release; rebuilding would destroy its drag.
	var session := battle_session_generation
	while get_viewport().gui_is_dragging() and screen_name == "battle" and session == battle_session_generation:
		await get_tree().process_frame
	if screen_name != "battle" or session != battle_session_generation:
		return
	battle_card_presentation.commit_queued(self)
	await battle_draw_presentation.apply_state(self, next_state, origins)
	if session == battle_session_generation and parachute_target_file >= 0 and source_rect.size.x > 0.0:
		_animate_parachute_card_to_file(played_card, source_rect, parachute_target_file)


func _animate_parachute_card_to_file(card: Dictionary, source_rect: Rect2, target_file: int) -> void:
	var session := battle_session_generation
	await get_tree().process_frame
	if screen_name != "battle" or session != battle_session_generation \
			or target_file < 0 or target_file >= battle_pile_widgets.size():
		return
	var target_pile := battle_pile_widgets[target_file]
	var target_widget: Control = target_pile.get("drag_preview_widget")
	var target_rect := target_widget.get_global_rect() if is_instance_valid(target_widget) else target_pile.get_global_rect()
	if is_instance_valid(target_widget) and is_instance_valid(battle_piles_scroll) \
		and not battle_piles_scroll.get_global_rect().has_point(target_rect.get_center()):
		battle_piles_scroll.ensure_control_visible(target_widget)
		await get_tree().process_frame
		if screen_name != "battle" or session != battle_session_generation or not is_instance_valid(target_widget):
			return
		target_rect = target_widget.get_global_rect()
	var target_modulate := Color.WHITE
	if is_instance_valid(target_widget):
		target_modulate = target_widget.modulate
		var hidden_modulate := target_modulate
		hidden_modulate.a = 0.0
		target_widget.modulate = hidden_modulate
	var animation_layer := Control.new()
	animation_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	animation_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	animation_layer.z_index = 100
	add_child(animation_layer)
	var moving_card := _card_widget(card, false, false, false)
	moving_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_child_controls_mouse_ignored(moving_card)
	animation_layer.add_child(moving_card)
	CardVisualScale.apply(moving_card, source_rect.size.x / CardVisualScale.BASE_SIZE.x)
	moving_card.global_position = source_rect.position
	var tween := create_tween().set_speed_scale(BattleSpeed.multiplier())
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(moving_card, "global_position", target_rect.position, 0.28)
	tween.parallel().tween_property(moving_card, "scale", Vector2.ONE * (target_rect.size.x / CardVisualScale.BASE_SIZE.x), 0.28)
	tween.tween_callback(func() -> void:
		if is_instance_valid(target_widget):
			target_widget.modulate = target_modulate
		animation_layer.queue_free()
	)


func _on_battle_card_gui_input(event: InputEvent, card_id: int) -> void:
	if battle_turn_resolving or battle_draw_presentation.active:
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event == null or mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return
	if int(battle_state.get("pending_discard_count", 0)) > 0:
		get_viewport().set_input_as_handled()
		_discard_for_pending_play(card_id)


func _card_can_target_enemy(card: Dictionary) -> bool:
	return CardUse.requires_target(card)


func _is_valid_battle_drop(payload: Dictionary, drop_kind: String, target_index: int) -> bool:
	if not _battle_drop_available():
		return false
	var source := str(payload.get("source", ""))
	if drop_kind == "file":
		if battle_play_queue.busy or not battle_play_queue.entries.is_empty():
			return false
		return SolitaireRules.move_error(battle_state, payload, target_index) == ""
	var state := _battle_state_for_card_play()
	if source != "hand" or BattleRules.has_pending_hand_draw(state):
		return false
	var card := _battle_hand_card(int(payload.get("card_id", -1)))
	if card.is_empty() or battle_play_queue.contains(int(card.get("id", -1))):
		return false
	if not CardUse.is_playable(card) or not BattleRules.has_play_resources(state, card):
		return false
	if drop_kind == "center":
		return not _card_can_target_enemy(card)
	if drop_kind == "enemy":
		var enemies: Array = battle_state.get("enemies", [])
		if target_index < 0 or target_index >= enemies.size() or int(enemies[target_index].get("hp", 0)) <= 0:
			return false
		if str(card.get("effect", "")) == "death_sentence":
			return BattleRules.can_execute_enemy(battle_state, target_index)
		# Releasing any playable card on an enemy completes the drag-to-use gesture.
		return true
	return false


func _battle_drop_style(payload: Dictionary, target_kind: String, target_index: int) -> String:
	if not _is_valid_battle_drop(payload, target_kind, target_index):
		return "none"
	return BattleDropStyle.resolve(battle_state, payload, target_kind, target_index)


func _battle_hand_card(card_id: int) -> Dictionary:
	for card in battle_state.get("hand", []):
		if int(card.get("id", -1)) == card_id:
			return card
	return {}


func _update_battle_drag_card_damage_preview(card_id: int, enemy_index: int) -> void:
	if screen_name != "battle":
		return
	var card := _battle_hand_card(card_id)
	if card.is_empty() or not _card_can_target_enemy(card):
		return
	var source: Control = battle_hand_card_widgets.get(card_id)
	if not is_instance_valid(source):
		return
	var active_preview := source.get("active_drag_preview") as Control
	if not is_instance_valid(active_preview) or active_preview.get_child_count() == 0:
		return
	var visual := active_preview.get_child(0) as Control
	var description := visual.find_child("BattleCardDescription", true, false) as RichTextLabel
	if not is_instance_valid(description):
		return
	var enemies: Array = battle_state.get("enemies", [])
	var preview_text: String
	if enemy_index >= 0 and enemy_index < enemies.size():
		preview_text = BattleCardPreview.describe(card, _card_description(card, false), battle_state, enemy_index)
	else:
		preview_text = _card_description(card, true)
	description.text = CardDescriptionText.for_card(preview_text)
	description.set_meta("card_description_bbcode", description.text)


func _select_enemy_target(enemy_index: int) -> void:
	if battle_turn_resolving or battle_draw_presentation.active:
		return
	battle_state = BattleRules.select_enemy_target(battle_state, enemy_index)
	battle_state.erase("preview_target_enemy_index")
	if selected_battle_hand_card_id >= 0:
		var selected_card := _battle_hand_card(selected_battle_hand_card_id)
		if not selected_card.is_empty() and CardUse.is_playable(selected_card) \
				and _card_can_target_enemy(selected_card) and _battle_drop_available():
			var selected_card_id := selected_battle_hand_card_id
			selected_battle_hand_card_id = -1
			_play_card(selected_card_id)
			return
	_show_battle()


func _discard_for_pending_play(card_id: int) -> void:
	if battle_turn_resolving or battle_draw_presentation.active:
		return
	var origins := battle_draw_presentation.capture_origins(self)
	var play_view: Dictionary = {}
	var resolved := BattleRules.discard_hand_card_for_pending_play(battle_state, card_id, play_view)
	RunSave.consume_permanent_cards(run_state, resolved.get("permanent_consumed", {}), battle_state.get("permanent_consumed", {}))
	if BattleRules._hand_card_index(battle_state.hand, card_id) >= 0 and BattleRules._hand_card_index(resolved.hand, card_id) < 0:
		game_audio.effect("discard")
	var next_state := battle_card_presentation.prepare_action(self, battle_state, resolved, play_view)
	selected_source = {}
	selected_battle_hand_card_id = -1
	battle_card_presentation.commit_queued(self)
	battle_draw_presentation.apply_state(self, next_state, origins)


func _on_pile_pressed(pile_index: int) -> void:
	if battle_turn_resolving or battle_draw_presentation.active:
		return
	var has_pile_operation := str(battle_state.get("pending_pile_operation", "")) != ""
	if has_pile_operation or int(battle_state.get("pending_draws", 0)) > 0 or int(battle_state.get("pending_pile_draw_count", 0)) > 0:
		if not has_pile_operation:
			selected_source = {}
		var origins := battle_draw_presentation.capture_origins(self)
		var resolved := BattleRules.resolve_pile_operation(battle_state, pile_index) if has_pile_operation \
			else BattleRules.draw_from_file(battle_state, pile_index)
		var next_state := battle_card_presentation.prepare_action(self, battle_state, resolved, {})
		battle_card_presentation.commit_queued(self)
		battle_draw_presentation.apply_state(self, next_state, origins)
		return
	if selected_source.is_empty():
		if battle_state["piles"][pile_index].is_empty():
			battle_state["message"] = "비어 있는 파일입니다."
		else:
			selected_source = {"type": "pile", "pile_index": pile_index}
			var top_card: Dictionary = battle_state["piles"][pile_index].back()
			var star_cost := SolitaireRules.solitaire_star_cost(battle_state, top_card)
			battle_state["message"] = "카드를 옮길 목적지 파일을 선택하세요. 무료 솔리테어 행동입니다." if star_cost == 0 else "카드를 옮길 목적지 파일을 선택하세요. ★ %d개를 사용합니다." % star_cost
			_show_battle()
		return
	var before_move := battle_state
	if selected_source["type"] == "hand":
		battle_state = BattleRules.move_hand_card_to_file(battle_state, int(selected_source["card_id"]), pile_index)
	else:
		battle_state = BattleRules.move_top_between_files(battle_state, int(selected_source["pile_index"]), pile_index)
	if _is_plain_placement(before_move, battle_state):
		game_audio.effect("place")
	selected_source = {}
	_show_battle()


func _is_plain_placement(before: Dictionary, after: Dictionary) -> bool:
	return before.get("forge_count", 0) == after.get("forge_count", 0) and before.piles != after.piles


func _end_turn() -> void:
	if screen_name != "battle" or not _battle_drop_available() or battle_play_queue.busy \
			or not battle_play_queue.entries.is_empty() or not battle_card_ledger_open.is_empty():
		return
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	if BattleRules.has_pending_hand_draw(battle_state):
		var hand_draw_view: Dictionary = {}
		var opening := bool(battle_state.get("opening_draw_pending", false))
		var drawn_state := BattleRules.draw_opening_hand(battle_state, hand_draw_view) if opening \
			else BattleRules.draw_refilled_hand(battle_state, hand_draw_view)
		selected_source = {}
		selected_battle_hand_card_id = -1
		battle_draw_presentation.begin_hand_draw(self, hand_draw_view, drawn_state)
		return
	battle_turn_resolving = true
	var draw_view: Dictionary = {}
	var turn_view: Dictionary = {}
	var next_state := BattleRules.end_turn(battle_state, draw_view, turn_view)
	if int(next_state.get("turn", 0)) > int(battle_state.get("turn", 0)) or not turn_view.is_empty():
		battle_temporary_stars_hidden_for_turn = {"session": battle_session_generation,
			"turn": int(battle_state.get("turn", 0))}
		if is_instance_valid(active_battle_stars_container):
			_render_battle_stars(active_battle_stars_container, 0)
	selected_source = {}
	selected_battle_hand_card_id = -1
	battle_turn_presentation.present(self, battle_state, next_state, draw_view, turn_view)


func _battle_state_for_flee() -> Dictionary:
	var pending := battle_draw_presentation.pending_final_state
	return battle_state if pending.is_empty() else pending


func _can_flee_battle(state: Dictionary) -> bool:
	return screen_name == "battle" and state.get("status") == "playing" \
		and not battle_card_presentation.has_pending_victory() \
		and int(state.get("player_hp", 0)) > BATTLE_FLEE_HP_COST \
		and run_state.get("battle_retreat_position", Vector2i(-1, -1)) != Vector2i(-1, -1)


func _update_battle_flee_button() -> void:
	if not is_instance_valid(active_battle_flee_button):
		return
	active_battle_flee_button.disabled = not _can_flee_battle(_battle_state_for_flee())
	if active_battle_flee_button.disabled:
		battle_flee_hold.cancel()


func _flee_battle() -> void:
	var state := _battle_state_for_flee()
	if not _can_flee_battle(state):
		return
	screen_name = "battleFlee"
	_update_battle_flee_button()
	if is_instance_valid(active_battle_end_button):
		active_battle_end_button.disabled = true
	if is_instance_valid(active_battle_give_up_button):
		active_battle_give_up_button.disabled = true
	run_reset_hold.cancel()
	var return_tile: Vector2i = run_state["battle_retreat_position"]
	var encounter: Vector2i = run_state["encounter_position"]
	var map_data: Dictionary = run_state["map"]
	var flee_counts: Dictionary = map_data.get("battle_flee_counts", {})
	flee_counts[encounter] = int(flee_counts.get(encounter, 0)) + 1
	map_data["battle_flee_counts"] = flee_counts
	var previous_hp := int(state["player_hp"])
	var remaining_hp := previous_hp - BATTLE_FLEE_HP_COST
	run_state["player_hp"] = remaining_hp
	_update_safe_area_unlock_animation(map_data, run_state["position"], return_tile)
	run_state["position"] = return_tile
	run_state.erase("encounter_position")
	run_state.erase("battle_retreat_position")
	MapRules.reveal_visible(map_data, return_tile, _player_vision_radius())
	map_camera_center = Vector2(return_tile) + Vector2(0.5, 0.5)
	map_visual_motion.snap_camera(map_camera_center)
	pending_map_camera_duration_ms = 0.0
	battle_session_generation += 1
	battle_turn_resolving = false
	battle_play_queue.reset()
	battle_card_presentation.invalidate()
	battle_draw_presentation.invalidate()
	battle_forge_presentation.on_view_cleared(self)
	if get_viewport().gui_is_dragging():
		get_viewport().gui_cancel_drag()
	battle_state = {}
	# Commit the retreat before its animation so closing the game keeps the cost and reroll.
	var saved := _write_run_checkpoint()
	await battle_turn_presentation.present_flee(self, previous_hp, remaining_hp)
	if screen_name != "battleFlee":
		return
	_show_battle_result("도주!", not saved)


func _debug_kill_all_enemies() -> void:
	if screen_name != "battle" or battle_state.is_empty():
		return
	battle_session_generation += 1
	battle_turn_resolving = false
	battle_play_queue.reset()
	battle_card_presentation.invalidate()
	for enemy in battle_state.get("enemies", []):
		if enemy is Dictionary:
			enemy["hp"] = 0
			enemy["defense"] = 0
	battle_state["status"] = "won"
	_finish_battle_win()


func _finish_battle_win() -> void:
	if screen_name == "reward":
		return
	var position: Vector2i = run_state["encounter_position"]
	if not run_state["defeated_enemies"].has(position):
		run_state["defeated_enemies"].append(position)
		run_state["region_battle_wins"] = int(run_state.get("region_battle_wins", 0)) + 1
		var enemy_counts: Dictionary = run_state.get("defeated_enemy_counts", {})
		for e in battle_state.get("enemies", []):
			if e is Dictionary:
				var ename := str((e as Dictionary).get("name", ""))
				if not ename.is_empty():
					enemy_counts[ename] = int(enemy_counts.get(ename, 0)) + 1
		run_state["defeated_enemy_counts"] = enemy_counts
		MapRules.mark_enemy_defeated(run_state["map"], position)
		RegionExit.on_victory(run_state, position)
		run_state["player_hp"] = int(battle_state["player_hp"])
	run_state.erase("encounter_position")
	run_state.erase("battle_retreat_position")
	_write_run_checkpoint()
	_show_battle_result("승리!")


func _show_battle_result(title_text: String, save_on_close: bool = true) -> void:
	screen_name = "reward"
	_sync_build_stamp_visibility()
	var won := title_text == "승리!"
	if won:
		game_audio.effect("victory")
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.z_index = 200
	backdrop.color = Color(28.0 / 255.0, 30.0 / 255.0, 27.0 / 255.0, 0.62)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.z_index = 201
	center.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(center)
	var result_panel := PanelContainer.new()
	result_panel.custom_minimum_size.x = 340
	var result_style := StyleBoxFlat.new()
	result_style.bg_color = Color.BLACK if won else Color("#f7f5ef")
	result_style.border_color = Color("#5b574f")
	result_style.set_border_width_all(1)
	result_style.set_corner_radius_all(4)
	result_style.shadow_color = Color(0, 0, 0, 0.24)
	result_style.shadow_size = 24
	result_style.shadow_offset = Vector2(0, 8)
	result_panel.add_theme_stylebox_override("panel", result_style)
	center.add_child(result_panel)
	var inset := MarginContainer.new()
	for margin_name in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		inset.add_theme_constant_override(margin_name, 34)
	result_panel.add_child(inset)
	var body := HBoxContainer.new()
	var title_color := PortMapTileAppearance.VICTORY_GOLD if won else Color("#24241f")
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_theme_constant_override("separation", 2 if won else 8)
	inset.add_child(body)
	if won:
		body.add_child(PortMapTileAppearance.make_victory_mark(58.0, true))
	var title := _label("!" if won else title_text, 46 if won else 32, title_color)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", DeckEditorHeadingFont)
	body.add_child(title)
	var result_generation := battle_session_generation
	var close_timer := Timer.new()
	close_timer.one_shot = true
	close_timer.ignore_time_scale = true
	close_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	close_timer.timeout.connect(_on_battle_result_auto_close.bind(result_generation, save_on_close))
	center.add_child(close_timer)
	close_timer.start(0.5)


func _on_battle_result_auto_close(result_generation: int, save_on_close: bool) -> void:
	if screen_name != "reward" or result_generation != battle_session_generation:
		return
	selected_source = {}
	_show_map()
	if save_on_close:
		_save_run()


func _floor_card_count_at(position: Vector2i) -> int:
	return DeckStorageService.floor_card_count_at(run_state, position)


func _inventory_item_count() -> int:
	return DeckStorageService.inventory_item_count(run_state)


func _inventory_space_available() -> int:
	return DeckStorageService.inventory_space_available(self)


func _quick_pick_up_floor_items() -> void:
	if MirrorRoom.try_pickup(self):
		return
	DeckStorageService.quick_pick_up_floor_items(self)


func _collect_floor_cards() -> void:
	DeckStorageService.collect_floor_cards(self)


func _floor_deck_drop_count_at(position: Vector2i) -> int:
	return DeckStorageService.floor_deck_drop_count_at(run_state, position)


func _floor_consumable_drop_count_at(position: Vector2i) -> int:
	return DeckStorageService.floor_consumable_drop_count_at(run_state, position)


func _collect_floor_deck_drops() -> void:
	DeckStorageService.collect_floor_deck_drops(self)


func _collect_floor_consumable_drops() -> void:
	DeckStorageService.collect_floor_consumable_drops(self)


func _is_rare_slot_card(card: Dictionary) -> bool:
	return DeckStorageService.is_rare_slot_card(card)


func _register_acquired_deck_origins(deck: Dictionary) -> void:
	DeckStorageService.register_acquired_deck_origins(self, deck)


func _begin_deck_editor_session() -> void:
	DeckStorageService.begin_session(self)


func _finish_deck_editor_session() -> void:
	DeckStorageService.finish_session(self)


func _origin_deck_id_for_card(card_id: int) -> String:
	return DeckStorageService.origin_deck_id_for_card(self, card_id)


func _apply_pending_deck_add_effect(view: Control, card_ids: Array) -> void:
	DeckEditorView._apply_pending_deck_add_effect(self, view, card_ids)


func _configure_run_card_drag(widget: Control, card: Dictionary, source_area: String,
		source_deck_id: String = "", target_area: String = "", target_deck_id: String = "") -> void:
	DeckEditorView.configure_run_card_drag(self, widget, card, source_area, source_deck_id, target_area, target_deck_id)


func _deck_add_error(card: Dictionary, deck_id: String) -> String:
	return DeckStorageService.deck_add_error(run_state, card, deck_id)


func _can_remove_deck_card(card: Dictionary, safe_area: bool, deck_id: String = "") -> bool:
	return DeckStorageService.can_remove_deck_card(self, card, safe_area, deck_id)


func _can_transfer_deck_card(card: Dictionary, safe_area: bool, deck_id: String = "") -> bool:
	return DeckStorageService.can_transfer_deck_card(self, card, safe_area, deck_id)


func _move_floor_card_to_deck(card_id: int, deck_id: String = "") -> void:
	DeckStorageService.move_external_card_to_deck(self, card_id, "floor", deck_id)


func _move_external_card_to_deck(card_id: int, source_area: String, requested_deck_id: String) -> void:
	DeckStorageService.move_external_card_to_deck(self, card_id, source_area, requested_deck_id)


func _move_inventory_card_to_floor(card_id: int) -> void:
	DeckStorageService.move_inventory_card_to_floor(self, card_id)


func _move_floor_card_to_inventory(card_id: int) -> void:
	DeckStorageService.move_floor_card_to_inventory(self, card_id)


func _move_deck_card_to_floor(card_id: int, source_deck_id: String) -> void:
	DeckStorageService.move_deck_card_to_floor(self, card_id, source_deck_id)


func _move_inventory_consumable_to_floor(consumable_id: String) -> void:
	DeckStorageService.move_inventory_consumable_to_floor(self, consumable_id)


func _move_floor_consumable_to_inventory(consumable_id: String) -> void:
	DeckStorageService.move_floor_consumable_to_inventory(self, consumable_id)


func _move_deck_card_to_inventory(card_id: int, requested_deck_id: String = "") -> void:
	DeckStorageService.move_deck_card_to_inventory(self, card_id, requested_deck_id)


func _on_run_card_dropped(target: Dictionary, data: Dictionary) -> void:
	DeckStorageService.on_run_card_dropped(target, data, self)


func _move_card_between_decks_by_id(card_id: int, source_deck_id: String, target_deck_id: String) -> void:
	DeckStorageService.move_card_between_decks_by_id(self, card_id, source_deck_id, target_deck_id)


func _owned_deck_limit() -> int:
	return DeckStorageService.owned_deck_limit(self)


func _pick_up_floor_deck(deck_id: String) -> void:
	DeckStorageService.pick_up_floor_deck(self, deck_id)


func _drop_owned_deck(deck_id: String) -> void:
	DeckStorageService.drop_owned_deck(self, deck_id)


func _can_drop_extract_ticket(target: Dictionary, data: Dictionary) -> bool:
	return DeckStorageService.can_drop_extract_ticket(target, data, self)


func _extract_owned_deck_card(deck_id: String, card_id: int) -> void:
	DeckStorageService.extract_owned_deck_card(self, deck_id, card_id)


func _show_deck() -> void:
	DeckEditorView.show(self)


func _group_deck_editor_cards(cards: Array) -> Array[Dictionary]:
	return DeckStorageService.group_cards(cards)


func _deck_editor_group_representative(group: Dictionary) -> Dictionary:
	return DeckStorageService.group_representative(group)


func _deck_editor_consumable_widget(consumable: Dictionary, area: String, count: int = 1) -> Control:
	return DeckEditorView.consumable_widget(self, consumable, area, count)


func _deck_editor_card_widget(card: Dictionary, count: int = 1) -> BattleCardDragSourceScript:
	return DeckEditorView.card_widget(self, card, count)


func _show_card_hover_preview(source: Control, card: Dictionary, show_keywords := true, touch := false) -> void:
	_hide_card_hover_preview()
	if get_viewport().gui_is_dragging() or not is_instance_valid(source) or card.is_empty():
		return
	_open_card_hover_frame(source.get_global_rect(), card)
	if show_keywords:
		if touch:
			_present_info_tooltip("keyword", card, source, true)
		else:
			_request_info_tooltip("keyword", card, source)


func _show_map_card_hover_preview(anchor_rect: Rect2, card: Dictionary) -> void:
	_hide_card_hover_preview()
	if screen_name != "map" or get_viewport().gui_is_dragging() or card.is_empty() or not is_instance_valid(active_map_view):
		return
	_open_card_hover_frame(anchor_rect, card)


func _open_card_hover_frame(anchor_rect: Rect2, card: Dictionary) -> void:
	var preview := _card_widget(card, false, false, false, false)
	var frame := CardHoverPreview.create(preview)
	add_child(frame)
	var viewport_size := get_viewport_rect().size
	var place_left := anchor_rect.end.x + 18.0 + CardHoverPreview.FRAME_SIZE.x > viewport_size.x - 12.0
	frame.global_position = CardHoverPreview.position_for(anchor_rect, viewport_size, "left" if place_left else "right")
	active_card_hover_preview = frame


func _compute_nonmodal_terrain_evals() -> Dictionary:
	var evals: Dictionary = {}
	var map_data: Dictionary = run_state.get("map", {})
	var room_types: Dictionary = map_data.get("room_types", {})
	for raw_pos in room_types.keys():
		if not (raw_pos is Vector2i):
			continue
		var pos: Vector2i = raw_pos
		var rt := str(room_types[pos])
		if NonmodalTerrainRules.is_nonmodal_kind(rt):
			evals[pos] = NonmodalTerrainRules.evaluate_terrain(run_state, pos)
	return evals


func _try_execute_nonmodal_terrain(terrain_pos: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var res := NonmodalTerrainRules.execute_terrain(run_state, terrain_pos, rng)
	if not bool(res.get("ok", false)):
		if is_instance_valid(active_map_view):
			if bool(res.get("insufficient_gold", false)):
				active_map_view.show_terrain_price_failure(terrain_pos)
			else:
				active_map_view.show_misfire_question_popup()
		return
	var destruction: Dictionary = res.get("destruction", {})
	game_audio.effect("transmute" if destruction.is_empty() else "lightning")
	_hide_card_hover_preview()
	_save_run()
	_refresh_map_after_turn()
	if is_instance_valid(active_map_view):
		if destruction.is_empty():
			active_map_view.trigger_nonmodal_flash(res.get("affected_positions", [terrain_pos]))
		else:
			active_map_view.start_destruction_strike(destruction)


func _hide_card_hover_preview() -> void:
	if card_info_tooltip.current_kind == "keyword":
		card_info_tooltip.clear()
	if is_instance_valid(active_card_hover_preview):
		active_card_hover_preview.queue_free()
	active_card_hover_preview = null


func _request_info_tooltip(kind: String, payload: Variant, anchor: Control) -> void:
	_present_info_tooltip(kind, payload, anchor, false)


func _present_info_tooltip(kind: String, payload: Variant, anchor: Control, touch: bool) -> void:
	if not is_instance_valid(anchor) or get_viewport().gui_is_dragging() \
			or (not touch and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		return
	var placement_anchor := anchor
	if kind == "sticker":
		_hide_card_hover_preview()
	elif kind == "keyword":
		if payload is Dictionary and not payload.has("tooltip_display_description"):
			payload = payload.duplicate(true)
			payload["tooltip_display_description"] = _card_description(payload, false)
		if is_instance_valid(active_card_hover_preview) and not active_card_hover_preview.is_queued_for_deletion():
			placement_anchor = active_card_hover_preview
	card_info_tooltip.request(self, kind, payload, anchor, placement_anchor,
		Callable(self, "_tooltip_preview_card"), touch)


func _clear_info_tooltip(anchor: Control) -> void:
	if is_instance_valid(anchor) and _touch_tooltip_anchor != null \
			and _touch_tooltip_anchor.get_ref() == anchor and not anchor.is_queued_for_deletion():
		return
	card_info_tooltip.clear_for(anchor)


func _tooltip_preview_card(section: Dictionary) -> Control:
	if str(section.get("preview", "")) == "radiance":
		return _card_widget(CardCatalog.create_radiance_card(-1), false, false, false, false)
	return null


func _set_child_controls_mouse_ignored(parent: Control) -> void:
	for child in parent.get_children():
		if child is Control:
			var control := child as Control
			control.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_set_child_controls_mouse_ignored(control)


func _show_defeat() -> void:
	game_audio.music()
	screen_name = "defeat"
	_stop_background_map_generation()
	_clear_map_travel()
	_clear_run_save()
	run_state = {}
	battle_state = {}
	_clear_screen()
	var screen := TitleScreen.new()
	screen.defeat = true
	add_child(screen)
	var retry := _button("다시 시작", _start_run, Vector2(190, 48))
	retry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry.add_theme_font_override("font", TitleScreen.TYPEFACE)
	retry.add_theme_font_size_override("font_size", 19)
	retry.add_theme_stylebox_override("normal", _button_style(Color("#201b1b"), Color("#80554e")))
	retry.add_theme_stylebox_override("hover", _button_style(Color("#342321"), Color("#e39883")))
	retry.add_theme_stylebox_override("pressed", _button_style(Color("#170f10"), Color("#e39883")))
	retry.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	screen.menu.add_child(retry)


func _new_page(title_text: String, subtitle_text: String) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	margin.add_child(page)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 16)
	page.add_child(heading)
	var title := _label(title_text, 29, COLOR_TEXT)
	heading.add_child(title)
	var subtitle := _label(subtitle_text, 15, COLOR_MUTED)
	subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	heading.add_child(subtitle)
	return page


func _status_row(values: Array) -> PanelContainer:
	var panel := _panel(Vector2(0, 50))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	panel.add_child(row)
	for value in values:
		var text_val := str(value)
		if text_val.begins_with("GOLD:"):
			var gold_box := HBoxContainer.new()
			gold_box.add_theme_constant_override("separation", 6)
			gold_box.add_child(CurrencyGlyphArt.make_control(22.0, Color("#f2cf69")))
			gold_box.add_child(_label(text_val.substr(5), 16, COLOR_GOLD))
			row.add_child(gold_box)
		else:
			var label := _label(text_val, 16, COLOR_TEXT)
			row.add_child(label)
	return panel


func _battle_player_identity() -> VBoxContainer:
	var row := VBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 5)
	var avatar_tex := TextureRect.new()
	avatar_tex.name = "PlayerPortrait"
	avatar_tex.texture = PlayerTileArt.texture_for(str(run_state.get("player_avatar", "human")))
	avatar_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	avatar_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar_tex.custom_minimum_size = Vector2(96, 96)
	avatar_tex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	avatar_tex.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(avatar_tex)
	var details := VBoxContainer.new()
	details.custom_minimum_size.x = 190
	details.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	details.add_theme_constant_override("separation", 4)
	var hp_row := HBoxContainer.new()
	hp_row.custom_minimum_size.x = details.custom_minimum_size.x * 1.2
	hp_row.add_theme_constant_override("separation", 5)
	hp_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var hp_value := int(battle_state.get("player_hp", 0))
	var hp_max := maxi(1, int(run_state.get("max_hp", 1)))
	var hp_bar := ProgressBar.new()
	active_battle_player_hp = hp_bar
	hp_bar.min_value = 0
	hp_bar.max_value = hp_max
	hp_bar.value = clampi(hp_value, 0, hp_max)
	hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_bar.custom_minimum_size.y = 28
	hp_row.add_child(hp_bar)
	var hp_text := _label("%d / %d" % [hp_value, hp_max], 15, Color.WHITE)
	active_battle_player_hp_text = hp_text
	BattleHPBar.apply_map_style(hp_bar, hp_text)
	hp_bar.add_child(hp_text)
	details.add_child(hp_row)
	active_battle_defense_strip = _battle_resource_strip()
	hp_bar.add_child(active_battle_defense_strip)
	active_battle_defense_strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	active_battle_defense_strip.offset_left = -16
	active_battle_defense_strip.offset_right = 132
	active_battle_defense_strip.offset_top = -44
	active_battle_defense_strip.offset_bottom = 44
	active_battle_defense_strip.grow_horizontal = Control.GROW_DIRECTION_END
	active_battle_defense_strip.z_index = 1
	row.add_child(details)
	return row


func _battle_resource_strip() -> HBoxContainer:
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 2)
	var physical_block := int(battle_state.get("player_block", 0))
	if physical_block > 0:
		var physical_shield = BattleDefenseShieldScript.new()
		physical_shield.configure("physical", physical_block)
		TooltipBindings.bind_status(physical_shield, "방어 %d" % physical_block,
			"받는 공격 피해를 먼저 흡수합니다.", "shield")
		strip.add_child(physical_shield)
	var magic_resistance := int(battle_state.get("magic_resistance", 0))
	if magic_resistance > 0:
		var magic_shield = BattleDefenseShieldScript.new()
		magic_shield.configure("magic", magic_resistance)
		TooltipBindings.bind_status(magic_shield, "마법 저항 %d" % magic_resistance,
			BattleRules.StatusRules.DESCRIPTIONS.magic_resistance, "magic_resistance")
		strip.add_child(magic_shield)
	return strip


func _bind_battle_player_effects(player_panel: Control) -> void:
	var avatar := player_panel.find_child("PlayerPortrait", true, false) as Control
	if not is_instance_valid(avatar):
		return
	var effects := TooltipBindings.collect_effects(player_panel)
	var future_draws := int(battle_state.get("pending_foresight_draws", 0))
	if future_draws > 0:
		effects.append({"kind": "status", "payload": {"name": "예지", "icon_id": "rule",
			"description": "다음 턴 시작 시 카드를 %d장 뽑습니다." % future_draws}})
	var future_battery := int(battle_state.get("pending_battery_energy", 0))
	if future_battery > 0:
		effects.append({"kind": "status", "payload": {"name": "축전지", "icon_id": "rule",
			"description": "다음 턴 시작 시 에너지를 %d 얻습니다." % future_battery}})
	var extra_turns := int(battle_state.get("pending_extra_turns", 0))
	if extra_turns > 0:
		effects.append({"kind": "status", "payload": {"name": "호롤로지움", "icon_id": "rule",
			"description": "이 턴이 끝나면 추가 턴을 %d번 얻습니다." % extra_turns}})
	for pending in battle_state.get("pending_iron_song", []):
		effects.append({"kind": "status", "payload": {"name": "철의 노래", "icon_id": "rule",
			"description": "앞으로 %d번의 내 턴 시작 시 기본 방어를 %d 얻습니다." % [pending.get("turns", 0), pending.get("amount", 0)]}})
	for pending in battle_state.get("pending_radiance", []):
		effects.append({"kind": "status", "payload": {"name": "광행시간", "icon_id": "rule",
			"description": "%d턴 뒤 턴 시작 시 광채 %d장을 얻습니다." % [pending.get("turns", 0), pending.get("count", 0)]}})
	TooltipBindings.bind_effects(avatar, effects)


func _reject_card_play(card: Dictionary) -> void:
	game_audio.effect("denied")
	if CardUse.is_playable(card) and not BattleRules.can_pay_card_cost(_battle_state_for_card_play(), card) \
			and is_instance_valid(active_battle_energy_orb):
		active_battle_energy_orb.flash_shortage()


func _battle_resource_cluster() -> Control:
	var cluster := Control.new()
	cluster.custom_minimum_size = Vector2(124, 124)
	cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cluster.anchor_left = 0.0
	cluster.anchor_right = 0.0
	cluster.anchor_top = 0.0
	cluster.anchor_bottom = 0.0
	cluster.offset_left = 4.0
	cluster.offset_top = -16.0
	cluster.offset_right = 128.0
	cluster.offset_bottom = 108.0
	var energy_orb = BattleEnergyOrbScript.new()
	energy_orb.configure(int(battle_state.get("energy", 0)), int(battle_state.get("max_energy", 0)))
	energy_orb.position = Vector2(18, 0)
	energy_orb.custom_minimum_size = Vector2(88, 88)
	energy_orb.size = Vector2(88, 88)
	active_battle_energy_orb = energy_orb
	cluster.add_child(energy_orb)
	var stars_container := Control.new()
	stars_container.position = Vector2(0, 94)
	stars_container.size = Vector2(124, 24)
	stars_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cluster.add_child(stars_container)
	active_battle_stars_container = stars_container
	var temporary_count := maxi(0, int(battle_state.get("temporary_solitaire_actions", 0)))
	if int(battle_temporary_stars_hidden_for_turn.get("session", -1)) == battle_session_generation \
			and int(battle_temporary_stars_hidden_for_turn.get("turn", -1)) == int(battle_state.get("turn", 0)):
		temporary_count = 0
	_render_battle_stars(stars_container, temporary_count)
	return cluster


func _render_battle_stars(container: Control, temporary_count: int) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
	var star_count := maxi(0, int(battle_state.get("stars", 0)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 2)
	container.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var compact := star_count + temporary_count > 7
	_add_battle_stars(row, temporary_count, true, compact and temporary_count > 2)
	_add_battle_stars(row, star_count, false, compact and star_count > 2)


func _add_battle_stars(row: HBoxContainer, count: int, temporary: bool, compact: bool) -> void:
	if not compact:
		for _index in range(count):
			row.add_child(_battle_star_icon(temporary))
		return
	var group := HBoxContainer.new()
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_theme_constant_override("separation", 1)
	group.add_child(_battle_star_icon(temporary))
	var amount := _label("×%d" % count, 14, Color("#ff70bd") if temporary else COLOR_GOLD)
	amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(amount)
	row.add_child(group)


func _battle_star_icon(temporary: bool) -> Label:
	var icon := _label("★", 18, COLOR_GOLD)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if temporary:
		icon.add_theme_color_override("font_color", Color("#ff70bd"))
	return icon


func _section_label(text: String, color: Color) -> Label:
	return _label(text, 18, color)


func _message_label(text: String) -> Label:
	var label := _label(text, 15, COLOR_GOLD if text.begins_with("+") else COLOR_MUTED)
	label.custom_minimum_size.y = 24
	return label


func _room_name(room_type: String) -> String:
	var names := {
		"empty": "탐험 지형",
		"safeArea": "안전 구역",
		"portal": "안전 구역 포탈",
		"safePortal": "다음 지역 포탈",
		"safeEntry": "안전 구역",
		"heal": "회복 지형",
		"stickerAltar": "제단",
		"tinkerer": "땜장이",
		"cardTransmuter": "변환기",
		"wayfinder": "길잡이",
		"demolitionSite": "파괴소",
		"leapOfFaith": "신뢰의 도약",
		"timeRoomGate": "시간의 방 관문",
		"choiceRoomEntrance": "25택 1의 방",
		"timeReturnPortal": "귀환 포탈",
		"boss": "보스",
	}
	return str(names.get(room_type, "탐험 지형"))


func _deck_edition_labels(editions: Array) -> String:
	var labels := PackedStringArray()
	for edition in editions:
		labels.append(DeckEditions.label(str(edition)))
	return " · ".join(labels)


func _deck_edition_tooltip(editions: Array) -> String:
	var descriptions := PackedStringArray()
	for edition in editions:
		var edition_id := str(edition)
		descriptions.append("%s: %s" % [DeckEditions.label(edition_id), DeckEditions.description(edition_id)])
	return "\n".join(descriptions)


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String, callback: Callable, minimum_size: Vector2 = Vector2(140, 44)) -> Button:
	var button := Button.new()
	_style_button(button, text, callback, minimum_size)
	return button


func _build_map_top_hud() -> Control:
	var tid := MapHudStyle.normalize_theme(map_hud_theme)
	var toolbar_frame := MarginContainer.new()
	toolbar_frame.name = "MapTopHudOverlay"
	toolbar_frame.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toolbar_frame.offset_left = 20.0
	toolbar_frame.offset_top = 14.0
	toolbar_frame.offset_right = -20.0
	toolbar_frame.offset_bottom = 86.0
	toolbar_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 8)
	toolbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toolbar_frame.add_child(toolbar)
	var run_stats_margin := MarginContainer.new()
	run_stats_margin.add_theme_constant_override("margin_top", 4 if tid == "classic" else 2)
	run_stats_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toolbar.add_child(run_stats_margin)
	var run_stats := VBoxContainer.new()
	run_stats.add_theme_constant_override("separation", 5 if tid != "classic" else 4)
	run_stats.custom_minimum_size.x = 205
	run_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	run_stats_margin.add_child(run_stats)
	var health_width := 170.0 * minf(2.0, maxf(1.0, float(run_state["max_hp"]) / 100.0))
	var health_panel := PanelContainer.new()
	health_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	health_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var health_overlay := Control.new()
	health_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	health_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var health_bar := ProgressBar.new()
	health_bar.min_value = 0
	health_bar.max_value = maxi(1, int(run_state["max_hp"]))
	health_bar.value = clampi(int(run_state["player_hp"]), 0, int(health_bar.max_value))
	health_bar.show_percentage = false
	health_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health_overlay.add_child(health_bar)
	var health_label := _label("%d / %d" % [run_state["player_hp"], run_state["max_hp"]], 15, Color.WHITE)
	health_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	health_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	health_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health_overlay.add_child(health_label)
	health_panel.add_child(health_overlay)
	var low_hp_now := float(run_state["player_hp"]) <= float(run_state["max_hp"]) * 0.30
	MapHudStyle.style_hp_panel(health_panel, health_bar, health_label, tid, health_width, low_hp_now, map_health_font)
	run_stats.add_child(health_panel)
	_map_hud = {"hp": health_bar, "hp_text": health_label, "layout_key": _map_layout_key()}
	var activate_debug := func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			map_debug_controller.count_activation(self)
	if RunEconomy.GOLD_ENABLED:
		var gold_pill := PanelContainer.new()
		gold_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		gold_pill.mouse_filter = Control.MOUSE_FILTER_STOP
		gold_pill.gui_input.connect(activate_debug)
		var gold_row := HBoxContainer.new()
		gold_row.add_theme_constant_override("separation", 6)
		gold_row.alignment = BoxContainer.ALIGNMENT_CENTER
		gold_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gold_row.add_child(CurrencyGlyphArt.make_control(22.0, Color("#f2cf69")))
		var gold_label := _label("%d" % int(run_state["gold"]), 16, Color("#f2cf69"))
		gold_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gold_row.add_child(gold_label)
		gold_pill.add_child(gold_row)
		MapHudStyle.style_gold_container(gold_pill, gold_label, tid, map_currency_font)
		_map_hud["gold"] = gold_label
		run_stats.add_child(gold_pill)
	else:
		health_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		health_panel.gui_input.connect(activate_debug)
	var toolbar_spacer := Control.new()
	toolbar_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toolbar.add_child(toolbar_spacer)
	var actions_box := HBoxContainer.new()
	actions_box.add_theme_constant_override("separation", MapHudStyle.button_separation(tid))
	actions_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	actions_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toolbar.add_child(actions_box)
	actions_box.add_child(_map_restart_button())
	var inventory_button := _button("인벤토리", Callable(self, "_show_deck"), MapHudStyle.button_size(tid, "inventory"))
	MapHudStyle.style_action_button(inventory_button, tid, "inventory", map_control_font)
	actions_box.add_child(inventory_button)
	var settings_button := _button("설정", Callable(self, "_open_map_settings"), MapHudStyle.button_size(tid, "settings"))
	MapHudStyle.style_action_button(settings_button, tid, "settings", map_control_font)
	actions_box.add_child(settings_button)
	return toolbar_frame


func _rebuild_map_top_hud() -> void:
	if screen_name != "map" or run_state.is_empty() or not is_instance_valid(active_map_surface):
		return
	var target_index := active_map_surface.get_child_count()
	if is_instance_valid(active_map_top_hud):
		target_index = active_map_top_hud.get_index()
		active_map_surface.remove_child(active_map_top_hud)
		active_map_top_hud.queue_free()
	var next_hud := _build_map_top_hud()
	active_map_top_hud = next_hud
	active_map_surface.add_child(next_hud)
	active_map_surface.move_child(next_hud, clampi(target_index, 0, active_map_surface.get_child_count() - 1))


func _map_restart_button() -> Button:
	var tid := MapHudStyle.normalize_theme(map_hud_theme)
	var button := _button("포기하기", Callable(), MapHudStyle.button_size(tid, "restart"))
	MapHudStyle.style_action_button(button, tid, "restart", map_control_font)
	button.focus_mode = Control.FOCUS_ALL
	active_restart_progress = _hold_button_progress(button, run_reset_hold)
	return button


func _hold_button_progress(button: Button, hold: RunResetHoldScript) -> MapHudStyle.HoldProgress:
	var progress := MapHudStyle.HoldProgress.new(button)
	button.gui_input.connect(func(event: InputEvent) -> void:
		if button.disabled:
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				hold.start("pointer")
			else:
				hold.stop("pointer")
		elif event is InputEventKey and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			if event.pressed and not event.echo:
				hold.start("buttonKeyboard")
			elif not event.pressed:
				hold.stop("buttonKeyboard")
	)
	button.mouse_exited.connect(func() -> void: hold.stop("pointer"))
	button.focus_exited.connect(func() -> void: hold.stop("buttonKeyboard"))
	return progress


func _style_button(button: Button, text: String, callback: Callable, minimum_size: Vector2) -> void:
	button.text = text
	button.custom_minimum_size = minimum_size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", COLOR_TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", _button_style(COLOR_PANEL_HIGHLIGHT, COLOR_BORDER))
	button.add_theme_stylebox_override("hover", _button_style(Color("#333a35"), COLOR_ORANGE))
	button.add_theme_stylebox_override("pressed", _button_style(Color("#171b18"), COLOR_ORANGE))
	if callback.is_valid():
		button.pressed.connect(callback)


func _style_map_control_button(button: Button, background: Color, border: Color, text_color: Color) -> void:
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_font_override("font", map_control_font)
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)
	button.add_theme_color_override("font_disabled_color", Color(text_color, 0.56))
	var normal := _button_style(background, border)
	var hover := _button_style(Color.WHITE if background == Color("#e2edd8") else background, border)
	var pressed := _button_style(hover.bg_color, border)
	var disabled := _button_style(Color(background, 0.56), Color(border, 0.56))
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)


func _style_option_button(option: OptionButton) -> void:
	option.focus_mode = Control.FOCUS_NONE
	option.add_theme_font_size_override("font_size", 14)
	option.add_theme_color_override("font_color", COLOR_TEXT)
	option.add_theme_color_override("font_hover_color", Color.WHITE)
	var normal := _button_style(COLOR_PANEL_HIGHLIGHT, COLOR_BORDER)
	normal.content_margin_top = 4
	normal.content_margin_bottom = 4
	var hover := _button_style(Color("#333a35"), COLOR_ORANGE)
	hover.content_margin_top = 4
	hover.content_margin_bottom = 4
	option.add_theme_stylebox_override("normal", normal)
	option.add_theme_stylebox_override("hover", hover)
	option.add_theme_stylebox_override("pressed", _button_style(Color("#171b18"), COLOR_ORANGE))


func _panel(minimum_size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = minimum_size
	panel.add_theme_stylebox_override("panel", _button_style(COLOR_PANEL, COLOR_BORDER))
	return panel


func _button_style(background: Color, outline: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = outline
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 12
	style.content_margin_top = 10
	style.content_margin_right = 12
	style.content_margin_bottom = 10
	return style


func _tile_style(background: Color, outline: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = outline
	style.set_border_width_all(1)
	style.content_margin_left = 0
	style.content_margin_top = 0
	style.content_margin_right = 0
	style.content_margin_bottom = 0
	return style


func _card_style(card: Dictionary, highlighted := false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_CARD
	var high_rarity: bool = card.get("rarity", "") in ["rare", "legendary"]
	style.border_color = CompactCardView.rarity_frame_color(card) if high_rarity else Color("#111111")
	var border_width := 2 if high_rarity else 1
	if highlighted:
		style.border_color = COLOR_GOLD
		border_width = 4
	elif CompactCardView.is_native_token(card):
		style.border_color = CompactCardView.NATIVE_TOKEN_COLOR
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(6)
	style.content_margin_left = border_width
	style.content_margin_top = border_width
	style.content_margin_right = border_width
	style.content_margin_bottom = border_width
	return style


func _card_header_style(card: Dictionary) -> StyleBoxFlat:
	var rarity := str(card.get("rarity", "starter"))
	var style := StyleBoxFlat.new()
	style.bg_color = CompactCardView.rarity_band_color(rarity, CompactCardView.is_native_token(card))
	style.set_border_width_all(0)
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 0
	style.corner_radius_bottom_right = 0
	style.content_margin_left = 0
	style.content_margin_top = 3
	style.content_margin_right = 0
	style.content_margin_bottom = 3
	return style


func _clear_screen() -> void:
	_sync_build_stamp_visibility()
	_cancel_touch_inspection()
	_clear_touch_tooltip()
	if screen_name != "deck":
		deck_editor_effect_started_usec = -1
	card_info_tooltip.clear()
	battle_draw_presentation.on_view_cleared(self)
	battle_card_presentation.on_view_cleared(self)
	battle_forge_presentation.on_view_cleared(self)
	battle_turn_presentation.on_view_cleared(self)
	map_debug_controller.on_view_cleared()
	battle_free_play_drop.finish()
	active_battle_hand_area = null
	active_battle_play_area = null
	active_battle_end_button = null
	active_battle_flee_button = null
	active_battle_flee_progress = null
	active_battle_give_up_button = null
	active_floating_give_up_button = null
	if screen_name != "battle":
		battle_flee_hold.cancel()
	active_battle_player_hp = null
	active_battle_player_hp_text = null
	active_battle_energy_orb = null
	active_battle_stars_container = null
	active_battle_defense_strip = null
	battle_enemy_widgets.clear()
	_clear_map_deck_preview()
	_close_gate_modal()
	_hide_gate_hover_tooltip()
	map_encounter_generation += 1
	_hide_card_hover_preview()
	active_map_view = null
	_map_hud.clear()
	active_map_surface = null
	active_map_top_hud = null
	active_map_wait_button = null
	active_restart_progress = null
	map_settings_overlay = null
	player_name_setup_overlay = null
	deck_editor_overlay = null
	sticker_service_controller.on_view_cleared()
	special_terrain_controller.on_view_cleared()
	for child in get_children():
		if map_debug_controller.owns_persistent_control(child) or child == _ui_glyph_warm_box:
			continue
		if screen_name == "map" and child in [active_map_wait_notice, active_map_deck_selector_host]:
			continue
		if screen_name == "battle" and (child == battle_turn_presentation.popup_host \
				or child == battle_forge_presentation._host or child == battle_play_queue.view):
			continue
		remove_child(child)
		child.queue_free()
	if screen_name != "map":
		active_map_deck_selector_host = null
		active_map_deck_selector = null
		active_map_wait_notice = null


func _sync_build_stamp_visibility() -> void:
	var build_info := get_node_or_null("/root/GameBuildInfo")
	if build_info != null and build_info.has_method("set_stamp_visible"):
		build_info.call("set_stamp_visible", not (screen_name in ["battle", "battleFlee", "reward"]))
