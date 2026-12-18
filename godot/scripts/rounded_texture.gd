extends Control

# A single textured draw for both Controls (including drag copies) and map art.
@export var texture: Texture2D
@export var radius: float

const STEPS := 8
static var _meshes: Dictionary = {}


func _draw() -> void:
	if texture:
		draw_on(self, texture, Rect2(Vector2.ZERO, size), radius)


static func draw_on(canvas: CanvasItem, art: Texture2D, rect: Rect2, corner: float, tint := Color.WHITE) -> void:
	if not rect.has_area():
		return
	var r := minf(corner, minf(rect.size.x, rect.size.y) * 0.5)
	if r <= 0:
		canvas.draw_texture_rect(art, rect, false, tint)
		return
	# Cache by geometry only. A card can move, rotate or change art every frame.
	var key := Vector3(rect.size.x, rect.size.y, r)
	if not _meshes.has(key):
		if _meshes.size() >= 32:
			_meshes.clear()
		_meshes[key] = _make_mesh(rect.size, r)
	canvas.draw_mesh(_meshes[key], art, Transform2D(0, rect.position), tint)


static func _make_mesh(extent: Vector2, r: float) -> ArrayMesh:
	# Fade the last fraction of a pixel inside the contour, leaving the frame's
	# antialiased inner edge visible even under opaque illustrations.
	var vertices := PackedVector2Array([extent * 0.5])
	var colors := PackedColorArray([Color.WHITE])
	var uvs := PackedVector2Array([Vector2(0.5, 0.5)])
	var indices := PackedInt32Array()
	var inner := maxf(0.0, r - 0.7)
	var count := 4 * (STEPS + 1)
	for i in count:
		@warning_ignore("integer_division")
		var quadrant := i / (STEPS + 1)
		var center := Vector2(r if quadrant in [0, 3] else extent.x - r, r if quadrant < 2 else extent.y - r)
		var direction := Vector2.from_angle(PI + (quadrant + float(i % (STEPS + 1)) / STEPS) * PI * 0.5)
		var a := 1 + 2 * i
		var b := 1 + 2 * ((i + 1) % count)
		vertices.append(center + direction * inner)
		vertices.append(center + direction * r)
		uvs.append(vertices[a] / extent)
		uvs.append(vertices[a + 1] / extent)
		colors.append(Color.WHITE)
		colors.append(Color(Color.WHITE, 0))
		indices.append_array(PackedInt32Array([0, a, b, a, a + 1, b, b, a + 1, b + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
