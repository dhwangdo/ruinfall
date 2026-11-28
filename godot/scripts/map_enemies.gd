extends RefCounted
class_name PortMapEnemies

const MapRules = preload("res://scripts/map_rules.gd")
const INVALID_POSITION := Vector2i(-1, -1)


## Enemies are stationary chokepoint guardians; combat starts only when the player steps onto an enemy tile.
static func move_toward_player(map_data: Dictionary, _active_center: Vector2i, _player_position: Vector2i, defeated_positions: Array, _seed_value: int) -> Vector2i:
	MapRules.ensure_enemy_states(map_data, defeated_positions)
	MapRules.refresh_enemy_memory(map_data)
	return INVALID_POSITION
