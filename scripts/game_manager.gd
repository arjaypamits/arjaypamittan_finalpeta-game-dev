extends Node
class_name GameManager

signal wave_changed(wave: int)
signal enemies_remaining_changed(count: int)
signal mission_completed

const WAVE_CONFIG := {
	1: { &"type": &"minion", &"count": 5 },
	2: { &"type": &"minion", &"count": 7 },
	3: { &"type": &"boss", &"count": 1 },
}
const SPAWN_DELAY := 0.55

# Ground-only spawn slots — clear of platform walls.
const MINION_SPAWN_X := [220.0, 340.0, 480.0, 620.0, 760.0, 900.0, 1040.0]
const BOSS_SPAWN := Vector2(980.0, LevelData.ENEMY_FEET_Y)

@export var enemy_scene: PackedScene
@export var player_path: NodePath = ^"../Player"
@export var enemy_container_path: NodePath = ^"../EnemyContainer"

@onready var player: Player = get_node(player_path)
@onready var enemy_container: Node2D = get_node(enemy_container_path)

var current_wave: int = 0
var enemies_alive: int = 0
var _spawn_index: int = 0


func _ready() -> void:
	player.died.connect(_on_player_died)
	await get_tree().physics_frame
	_snap_player_to_ground()
	start_next_wave()


func _snap_player_to_ground() -> void:
	player.global_position.y = LevelData.PLAYER_FEET_Y


func start_next_wave() -> void:
	current_wave += 1
	if not WAVE_CONFIG.has(current_wave):
		return

	var config: Dictionary = WAVE_CONFIG[current_wave]
	_spawn_index = 0
	enemies_alive = config[&"count"]

	wave_changed.emit(current_wave)
	enemies_remaining_changed.emit(enemies_alive)
	_spawn_wave_sequence(config)


func _spawn_wave_sequence(config: Dictionary) -> void:
	var count: int = config[&"count"]
	var type_name: StringName = config[&"type"]
	for i in count:
		_spawn_enemy(type_name)
		if i < count - 1:
			await get_tree().create_timer(SPAWN_DELAY).timeout


func _spawn_enemy(type_name: StringName) -> void:
	if enemy_scene == null:
		push_error("GameManager: enemy_scene is not assigned.")
		return

	var spawn_pos := _get_spawn_position(type_name)
	var enemy: Enemy = enemy_scene.instantiate() as Enemy
	enemy.enemy_type = Enemy.EnemyType.BOSS if type_name == &"boss" else Enemy.EnemyType.MINION
	enemy.set_player(player)
	enemy.died.connect(_on_enemy_died)
	enemy_container.add_child(enemy)
	enemy.global_position = spawn_pos
	enemy.snap_to_ground()


func _get_spawn_position(type_name: StringName) -> Vector2:
	if type_name == &"boss":
		return BOSS_SPAWN

	var slot := _spawn_index % MINION_SPAWN_X.size()
	var pos := Vector2(MINION_SPAWN_X[slot], LevelData.ENEMY_FEET_Y)
	_spawn_index += 1
	return pos


func _on_enemy_died(_enemy: Enemy) -> void:
	enemies_alive = maxi(enemies_alive - 1, 0)
	enemies_remaining_changed.emit(enemies_alive)

	if enemies_alive > 0:
		return

	if current_wave >= WAVE_CONFIG.size():
		mission_completed.emit()
	else:
		await get_tree().create_timer(1.5).timeout
		start_next_wave()


func _on_player_died() -> void:
	await get_tree().create_timer(2.0).timeout
	get_tree().reload_current_scene()
