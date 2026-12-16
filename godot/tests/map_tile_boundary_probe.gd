extends SceneTree

const Art = preload("res://scripts/void_tile_art.gd")
const MapViewScript = preload("res://scripts/map_view.gd")

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var checked := 0
	for region in range(8):
		for x in range(32):
			var pos := Vector2i(x, x * 3)
			Art.get_floor_atlas_rect(region, pos)
			for mask in range(1, 256):
				Art.get_wall_atlas_rect(region, mask, pos)
			for mask in [0, 1, 16, 17]:
				Art.get_chasm_atlas_rect(region, mask, pos)
		for kind in ["safe_area", "choice_altar", "pedestal", "enemy_tile"]:
			Art.get_special_atlas_rect(region, kind)
		for mask in range(1, 16):
			Art.get_floor_shadow_atlas_rect(region, mask)
			for x in range(32):
				Art.get_floor_shadow_atlas_rect(region, mask, Vector2i(x, 5))
		var atlas: Dictionary = Art._region_atlases[region]
		var image: Image = atlas.image
		for rect in atlas.slots.values():
			assert(rect.size == Vector2(32, 32))
			var x := int(rect.position.x)
			var y := int(rect.position.y)
			assert(x >= 1 and y >= 1 and x + 32 < image.get_width() and y + 32 < image.get_height())
			for p in range(32):
				assert(image.get_pixel(x - 1, y + p) == image.get_pixel(x, y + p))
				assert(image.get_pixel(x + 32, y + p) == image.get_pixel(x + 31, y + p))
				assert(image.get_pixel(x + p, y - 1) == image.get_pixel(x + p, y))
				assert(image.get_pixel(x + p, y + 32) == image.get_pixel(x + p, y + 31))
			checked += 1
	var view := MapViewScript.new()
	view.size = Vector2(1279, 819)
	for zoom in [6.0, 13.5, 32.0, 85.0, 136.0, 169.7, 220.0]:
		view.tile_size = zoom
		for offset in [0.0, 0.1, 0.499, 0.9]:
			view.camera_center = Vector2(101.5 + offset, 23.5 + offset)
			for x in range(98, 105):
				for y in range(20, 27):
					var rect: Rect2 = view._snapped_cell_rect(Vector2i(x, y))
					var right: Rect2 = view._snapped_cell_rect(Vector2i(x + 1, y))
					var down: Rect2 = view._snapped_cell_rect(Vector2i(x, y + 1))
					assert(rect.end.x == right.position.x and rect.end.y == down.position.y)
	view.free()
	print("PASS tile boundaries: ", checked, " atlas tiles/gutters across eight regions; adjacent bounds at seven zoom levels and four camera offsets")
	quit()

