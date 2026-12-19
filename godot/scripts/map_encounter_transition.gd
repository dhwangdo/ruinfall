extends Control

signal finished

const TOTAL_DURATION_SECONDS := 0.26

const CORE_COLOR := Color("#fff5dc")
const SLASH_CRIMSON := Color("#d93b32")
const VIGNETTE_COLOR := Color(0.06, 0.02, 0.025, 1.0)

var _anchor_point := Vector2.ZERO
var _anchor_provider: Callable
var _tile_size := 64.0
var _elapsed := 0.0
var _playing := false
var _finished_emitted := false
var shown_at_usec := -1
var finished_at_usec := -1


func configure(anchor_point: Vector2, visual_scale: float = 1.0, anchor_provider: Callable = Callable()) -> void:
	_anchor_point = anchor_point
	_anchor_provider = anchor_provider
	_tile_size = maxf(16.0, visual_scale * 136.0)
	queue_redraw()


func play() -> void:
	if _playing or _finished_emitted or not is_inside_tree():
		return
	_playing = true
	_elapsed = 0.0
	shown_at_usec = Time.get_ticks_usec()
	finished_at_usec = -1
	visible = true
	_sync_bounds_and_anchor()
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 16
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sync_bounds_and_anchor()


func _sync_bounds_and_anchor() -> void:
	var parent_ctrl := get_parent() as Control
	if parent_ctrl != null:
		position = Vector2.ZERO
		size = parent_ctrl.size
	if _anchor_provider.is_valid():
		var current = _anchor_provider.call()
		if current is Rect2 and current.size.x > 0.0:
			_anchor_point = current.get_center()
			_tile_size = maxf(16.0, current.size.x)


func _process(_delta: float) -> void:
	if not _playing:
		return
	_sync_bounds_and_anchor()
	_elapsed = float(Time.get_ticks_usec() - shown_at_usec) / 1_000_000.0
	if _elapsed >= TOTAL_DURATION_SECONDS:
		_playing = false
		finished_at_usec = Time.get_ticks_usec()
		visible = false
		if not _finished_emitted:
			_finished_emitted = true
			finished.emit()
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if not _playing:
		return
	var t := clampf(_elapsed / TOTAL_DURATION_SECONDS, 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - t, 3.0)
	var center := _anchor_point
	var ts := _tile_size

	# 1. Subtle dark-crimson vignette bands along viewport edges (tactile hit without full blackout).
	var vig_strength := sin(minf(t / 0.55, 1.0) * PI * 0.5) * (1.0 - t * 0.55)
	if size.x > 1.0 and size.y > 1.0 and vig_strength > 0.005:
		var band_y := size.y * 0.14
		var band_x := size.x * 0.08
		var edge_a := 0.36 * vig_strength
		var mid_a := 0.14 * vig_strength
		var c_edge := Color(VIGNETTE_COLOR.r, VIGNETTE_COLOR.g, VIGNETTE_COLOR.b, edge_a)
		var c_mid := Color(VIGNETTE_COLOR.r, VIGNETTE_COLOR.g, VIGNETTE_COLOR.b, mid_a)
		draw_rect(Rect2(0.0, 0.0, size.x, band_y * 0.45), c_edge)
		draw_rect(Rect2(0.0, band_y * 0.45, size.x, band_y * 0.55), c_mid)
		draw_rect(Rect2(0.0, size.y - band_y * 0.45, size.x, band_y * 0.45), c_edge)
		draw_rect(Rect2(0.0, size.y - band_y, size.x, band_y * 0.55), c_mid)
		draw_rect(Rect2(0.0, band_y, band_x * 0.5, size.y - band_y * 2.0), c_mid)
		draw_rect(Rect2(size.x - band_x * 0.5, band_y, band_x * 0.5, size.y - band_y * 2.0), c_mid)

	# 2. Brief crimson tile flash on initial collision (0..0.45).
	var flash_a := clampf(1.0 - t / 0.45, 0.0, 1.0)
	if flash_a > 0.01:
		var half := ts * (0.50 + 0.06 * ease_out)
		var tile_rect := Rect2(center - Vector2(half, half), Vector2(half * 2.0, half * 2.0))
		draw_rect(tile_rect, Color(SLASH_CRIMSON.r, SLASH_CRIMSON.g, SLASH_CRIMSON.b, 0.34 * flash_a))
		draw_rect(tile_rect, Color(CORE_COLOR.r, CORE_COLOR.g, CORE_COLOR.b, 0.85 * flash_a), false, maxf(1.5, ts * 0.03))
