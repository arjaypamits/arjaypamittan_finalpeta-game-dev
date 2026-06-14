extends Node

var kick_player: AudioStreamPlayer
var super_kick_player: AudioStreamPlayer
var enemy_punch_player: AudioStreamPlayer
var player_hurt_player: AudioStreamPlayer
var hit_enemy_player: AudioStreamPlayer


func _ready() -> void:
	kick_player = _create_player("res://assets/audio/kick.wav", -4.0)
	super_kick_player = _create_player("res://assets/audio/super_kick.wav", -2.0)
	enemy_punch_player = _create_player("res://assets/audio/enemy_punch.wav", -6.0)
	player_hurt_player = _create_player("res://assets/audio/player_hurt.wav", -4.0)
	hit_enemy_player = _create_player("res://assets/audio/hit_enemy.wav", -8.0)


func _create_player(path: String, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.volume_db = volume
	add_child(player)
	return player


func play_kick() -> void:
	_play_one_shot(kick_player)


func play_super_kick() -> void:
	_play_one_shot(super_kick_player)


func play_enemy_punch() -> void:
	_play_one_shot(enemy_punch_player)


func play_player_hurt() -> void:
	_play_one_shot(player_hurt_player)


func play_hit_enemy() -> void:
	_play_one_shot(hit_enemy_player)


func _play_one_shot(player: AudioStreamPlayer) -> void:
	if player == null:
		return
	player.stop()
	player.play()
