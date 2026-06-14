extends TileMapLayer

const GROUND_ROW := LevelData.GROUND_ROW
const PLATFORM_ROWS := {
	"left": 12,
	"center": 12,
	"right": 13,
}


func _ready() -> void:
	_build_level()
	_build_floor_colliders()


func _build_level() -> void:
	for x in range(45):
		set_cell(Vector2i(x, GROUND_ROW), 0, Vector2i(0, 0))

	for x in range(8, 14):
		set_cell(Vector2i(x, PLATFORM_ROWS[&"left"]), 0, Vector2i(0, 0))
	for x in range(20, 28):
		set_cell(Vector2i(x, PLATFORM_ROWS[&"center"]), 0, Vector2i(0, 0))
	for x in range(32, 40):
		set_cell(Vector2i(x, PLATFORM_ROWS[&"right"]), 0, Vector2i(0, 0))


func _build_floor_colliders() -> void:
	var colliders := StaticBody2D.new()
	colliders.name = "FloorColliders"
	colliders.collision_layer = 1
	colliders.collision_mask = 0
	get_parent().add_child(colliders)

	var tile := float(LevelData.TILE_SIZE)
	_add_rect(colliders, Vector2(0, LevelData.GROUND_SURFACE_Y), Vector2(45.0 * tile, tile))
	_add_platform_rect(colliders, 8, 14, PLATFORM_ROWS[&"left"])
	_add_platform_rect(colliders, 20, 28, PLATFORM_ROWS[&"center"])
	_add_platform_rect(colliders, 32, 40, PLATFORM_ROWS[&"right"])
	_add_rect(colliders, Vector2(-16, LevelData.GROUND_SURFACE_Y - 200), Vector2(32, 400))


func _add_platform_rect(body: StaticBody2D, x_start: int, x_end: int, row: int) -> void:
	var tile := float(LevelData.TILE_SIZE)
	var width := float(x_end - x_start) * tile
	_add_rect(body, Vector2(float(x_start) * tile, float(row) * tile), Vector2(width, tile))


func _add_rect(body: StaticBody2D, top_left: Vector2, size: Vector2) -> void:
	var shape_node := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape_node.shape = rect
	shape_node.position = top_left + size * 0.5
	body.add_child(shape_node)
