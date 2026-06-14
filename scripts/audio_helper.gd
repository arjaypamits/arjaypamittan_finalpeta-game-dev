extends RefCounted
class_name AudioHelper

static func play_kick() -> void:
	_call(&"play_kick")


static func play_super_kick() -> void:
	_call(&"play_super_kick")


static func play_enemy_punch() -> void:
	_call(&"play_enemy_punch")


static func play_player_hurt() -> void:
	_call(&"play_player_hurt")


static func play_hit_enemy() -> void:
	_call(&"play_hit_enemy")


static func _call(method: StringName) -> void:
	var tree := Engine.get_main_loop()
	if tree == null:
		return
	var root: Window = tree.root
	if root == null:
		return
	var sfx: Node = root.get_node_or_null(^"SfxManager")
	if sfx == null or not sfx.has_method(method):
		return
	sfx.call(method)
