extends CanvasLayer

@export var game_manager_path: NodePath = ^"../GameManager"

@onready var game_manager: GameManager = get_node(game_manager_path)
@onready var wave_label: Label = $HUD/MarginContainer/VBoxContainer/WaveLabel
@onready var enemies_label: Label = $HUD/MarginContainer/VBoxContainer/EnemiesLabel
@onready var health_label: Label = $HUD/MarginContainer/VBoxContainer/HealthLabel
@onready var victory_panel: PanelContainer = $VictoryPanel
@onready var play_again_button: Button = $VictoryPanel/MarginContainer/VBoxContainer/PlayAgainButton


func _ready() -> void:
	victory_panel.hide()
	game_manager.wave_changed.connect(_on_wave_changed)
	game_manager.enemies_remaining_changed.connect(_on_enemies_remaining_changed)
	game_manager.mission_completed.connect(_on_mission_completed)
	game_manager.player.health_changed.connect(_on_health_changed)
	play_again_button.pressed.connect(_on_play_again_pressed)

	_on_wave_changed(game_manager.current_wave)
	_on_enemies_remaining_changed(game_manager.enemies_alive)
	_on_health_changed(game_manager.player.health, 100)


func _on_wave_changed(wave: int) -> void:
	wave_label.text = "Wave: %d / 3" % wave


func _on_enemies_remaining_changed(count: int) -> void:
	enemies_label.text = "Enemies Left: %d" % count


func _on_health_changed(current: int, maximum: int) -> void:
	health_label.text = "HP: %d / %d" % [current, maximum]


func _on_mission_completed() -> void:
	victory_panel.show()


func _on_play_again_pressed() -> void:
	get_tree().reload_current_scene()
