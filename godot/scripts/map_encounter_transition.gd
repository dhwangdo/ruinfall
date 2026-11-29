extends Control

signal finished

const TOTAL_DURATION_SECONDS := 0.26
const FLASH_PEAK_T := 0.26

const CORE_COLOR := Color("#fff5dc")
const SLASH_CRIMSON := Color("#d93b32")
const RING_GOLD := Color("#e5c27b")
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
	var fade_out := clampf(1.0 - maxf(0.0, (t - 0.30) / 0.70), 0.0, 1.0)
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

	# 3. Crisp expanding rotated diamond shockwave around the encounter tile.
	var ring_r := ts * (0.42 + 0.88 * ease_out)
	var ring_a := pow(1.0 - t, 1.35)
	if ring_a > 0.01:
		var pts := PackedVector2Array([
			center + Vector2(0.0, -ring_r),
			center + Vector2(ring_r, 0.0),
			center + Vector2(0.0, ring_r),
			center + Vector2(-ring_r, 0.0),
			center + Vector2(0.0, -ring_r),
		])
		draw_polyline(pts, Color(SLASH_CRIMSON.r, SLASH_CRIMSON.g, SLASH_CRIMSON.b, 0.55 * ring_a), maxf(2.0, ts * 0.055), true)
		draw_polyline(pts, Color(RING_GOLD.r, RING_GOLD.g, RING_GOLD.b, 0.90 * ring_a), maxf(1.2, ts * 0.025), true)

	# 4. Razor-sharp crossed clash blades (tapered diamond-slashes — no rounded UI box, no text).
	var slash_grow := clampf(t / FLASH_PEAK_T, 0.0, 1.0)
	var slash_len := ts * (0.28 + 0.78 * (1.0 - pow(1.0 - slash_grow, 3.0)))
	var slash_w := ts * 0.095 * (1.0 - 0.65 * t)
	if fade_out > 0.01 and slash_w > 0.4:
		var outer_col := Color(SLASH_CRIMSON.r, SLASH_CRIMSON.g, SLASH_CRIMSON.b, 0.92 * fade_out)
		var core_col := Color(CORE_COLOR.r, CORE_COLOR.g, CORE_COLOR.b, 0.96 * fade_out)
		# Primary diagonal slash (NW -> SE)
		_draw_tapered_slash(center, Vector2(0.76, 0.65).normalized(), slash_len, slash_w * 1.45, outer_col)
		_draw_tapered_slash(center, Vector2(0.76, 0.65).normalized(), slash_len * 0.92, slash_w * 0.62, core_col)
		# Secondary counter-slash (NE -> SW, slightly staggered by 0.08t)
		var s2_t := clampf((t - 0.06) / FLASH_PEAK_T, 0.0, 1.0)
		if s2_t > 0.0:
			var s2_len := ts * (0.22 + 0.64 * (1.0 - pow(1.0 - s2_t, 3.0)))
			_draw_tapered_slash(center, Vector2(-0.72, 0.69).normalized(), s2_len, slash_w * 1.25, outer_col)
			_draw_tapered_slash(center, Vector2(-0.72, 0.69).normalized(), s2_len * 0.90, slash_w * 0.52, core_col)

	# 5. Four crisp flying spark embers radiating outward along the clash diagonals.
	if fade_out > 0.02:
		var spark_dirs: Array[Vector2] = [
			Vector2(-0.85, -0.52),
			Vector2(0.88, -0.47),
			Vector2(0.80, 0.60),
			Vector2(-0.78, 0.63),
		]
		for i in range(spark_dirs.size()):
			var dir := spark_dirs[i].normalized()
			var dist := ts * (0.24 + (0.68 + 0.14 * float(i % 2)) * ease_out)
			var tail := ts * (0.14 * (1.0 - t * 0.6))
			var head_p := center + dir * dist
			var tail_p := center + dir * maxf(0.0, dist - tail)
			draw_line(tail_p, head_p, Color(RING_GOLD.r, RING_GOLD.g, RING_GOLD.b, 0.88 * fade_out), maxf(1.5, ts * 0.03), true)


func _draw_tapered_slash(center: Vector2, axis: Vector2, half_len: float, half_width: float, color: Color) -> void:
	var perp := Vector2(-axis.y, axis.x)
	var poly := PackedVector2Array([
		center - axis * half_len,
		center + perp * half_width,
		center + axis * half_len,
		center - perp * half_width,
	])
	draw_colored_polygon(poly, color)
