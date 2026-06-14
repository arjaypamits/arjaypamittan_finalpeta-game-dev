extends CharacterBody2D
class_name Enemy

signal died(enemy: Enemy)

enum EnemyType { MINION, BOSS }
enum State { CHASE, WINDUP, ATTACK, RECOVER }

const GRAVITY := 980.0
const MINION_SPEED := 100.0
const BOSS_SPEED := 65.0
const MINION_DAMAGE := 2
const BOSS_DAMAGE := 8
const MINION_HEALTH := 30
const BOSS_HEALTH := 150

const MINION_ATTACK_RANGE := 38.0
const BOSS_ATTACK_RANGE := 62.0
const MINION_DETECT_RANGE := 420.0
const BOSS_DETECT_RANGE := 500.0

const MINION_WINDUP := 0.45
const MINION_ATTACK := 0.18
const MINION_RECOVER := 0.85
const BOSS_WINDUP := 0.65
const BOSS_ATTACK := 0.25
const BOSS_RECOVER := 1.1

const STUCK_CHECK_TIME := 0.25
const LEDGE_DROP_SPEED := 120.0

@export var enemy_type: EnemyType = EnemyType.MINION
@export var feet_offset_y: float = 0.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_hitbox: Area2D = $AttackHitbox
@onready var attack_shape: CollisionShape2D = $AttackHitbox/CollisionShape2D

var health: int = MINION_HEALTH
var _player: Player = null
var _is_dead := false
var _state := State.CHASE
var _state_timer := 0.0
var _attack_hit_player := false
var _last_position_x := 0.0
var _stuck_timer := 0.0


func _ready() -> void:
	_apply_type_stats()
	attack_hitbox.monitoring = false
	attack_shape.disabled = true
	attack_hitbox.body_entered.connect(_on_attack_hitbox_body_entered)
	add_to_group(&"enemies")
	_last_position_x = global_position.x


func _apply_type_stats() -> void:
	match enemy_type:
		EnemyType.MINION:
			health = MINION_HEALTH
			scale = Vector2(0.72, 0.72)
		EnemyType.BOSS:
			health = BOSS_HEALTH
			scale = Vector2(1.35, 1.35)
	_play_move_anim()


func set_player(player: Player) -> void:
	_player = player


func snap_to_ground() -> void:
	global_position.y = LevelData.ENEMY_FEET_Y


func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0.0

	_update_ai(delta)
	_update_facing()

	move_and_slide()
	_handle_stuck(delta)

	if global_position.y > LevelData.GROUND_SURFACE_Y + 80.0:
		snap_to_ground()


func _handle_stuck(delta: float) -> void:
	if _state != State.CHASE or absf(velocity.x) < 1.0:
		_stuck_timer = 0.0
		_last_position_x = global_position.x
		return

	if absf(global_position.x - _last_position_x) < 0.8:
		_stuck_timer += delta
	else:
		_stuck_timer = 0.0

	_last_position_x = global_position.x

	if _stuck_timer < STUCK_CHECK_TIME:
		return

	_stuck_timer = 0.0

	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var normal := collision.get_normal()
		if absf(normal.x) <= 0.1:
			continue
		if global_position.y >= LevelData.ENEMY_FEET_Y - 4.0:
			continue
		velocity.y = LEDGE_DROP_SPEED
		global_position.x += signf(velocity.x) * -6.0
		return

	global_position.x += signf(velocity.x) * 10.0


func _update_ai(delta: float) -> void:
	if _player == null or not _player.is_alive():
		velocity.x = 0.0
		return

	match _state:
		State.CHASE:
			_process_chase()
		State.WINDUP, State.ATTACK, State.RECOVER:
			velocity.x = 0.0
			_state_timer -= delta
			if _state == State.ATTACK and _state_timer <= _attack_active_time() * 0.5:
				_deactivate_attack_hitbox()
			if _state_timer <= 0.0:
				_advance_state()


func _process_chase() -> void:
	var dist := global_position.distance_to(_player.global_position)
	var detect := _detect_range()
	var attack_range := _attack_range()

	if dist > detect:
		velocity.x = 0.0
		_play_move_anim()
		return

	if dist <= attack_range:
		_start_windup()
		return

	var speed := MINION_SPEED if enemy_type == EnemyType.MINION else BOSS_SPEED
	var direction := signf(_player.global_position.x - global_position.x)
	velocity.x = direction * speed
	_play_move_anim()


func _start_windup() -> void:
	_state = State.WINDUP
	_state_timer = _windup_time()
	_attack_hit_player = false
	_deactivate_attack_hitbox()
	_play_anim(&"attack_windup")


func _advance_state() -> void:
	match _state:
		State.WINDUP:
			_state = State.ATTACK
			_state_timer = _attack_active_time()
			_activate_attack_hitbox()
			_play_anim(&"attack")
		State.ATTACK:
			_state = State.RECOVER
			_state_timer = _recover_time()
			_deactivate_attack_hitbox()
			_play_anim(&"idle")
		State.RECOVER:
			_state = State.CHASE
			_play_move_anim()


func _activate_attack_hitbox() -> void:
	_update_attack_hitbox_position()
	attack_hitbox.monitoring = true
	attack_shape.disabled = false


func _deactivate_attack_hitbox() -> void:
	attack_hitbox.monitoring = false
	attack_shape.disabled = true


func _update_attack_hitbox_position() -> void:
	var facing_left := animated_sprite.flip_h
	var reach := 28.0 if enemy_type == EnemyType.MINION else 38.0
	var offset_x := -reach if facing_left else reach
	attack_shape.position = Vector2(offset_x, -20.0)


func _on_attack_hitbox_body_entered(body: Node2D) -> void:
	if _state != State.ATTACK or _attack_hit_player or _is_dead:
		return
	if body is Player:
		body.take_damage(_get_damage())
		_attack_hit_player = true
		AudioHelper.play_enemy_punch()


func _update_facing() -> void:
	if _player == null:
		return
	if _state == State.CHASE and absf(velocity.x) > 1.0:
		animated_sprite.flip_h = velocity.x < 0.0
	elif _state != State.CHASE:
		animated_sprite.flip_h = _player.global_position.x < global_position.x


func _play_move_anim() -> void:
	if _state != State.CHASE:
		return
	if enemy_type == EnemyType.BOSS:
		_play_anim(&"idle")
		return
	if absf(velocity.x) > 10.0:
		_play_anim(&"walk")
	else:
		_play_anim(&"idle")


func _play_anim(anim_name: StringName) -> void:
	var prefix := "minion" if enemy_type == EnemyType.MINION else "boss"
	var full := StringName("%s_%s" % [prefix, anim_name])
	if animated_sprite.sprite_frames.has_animation(full):
		if animated_sprite.animation != full:
			animated_sprite.play(full)


func _windup_time() -> float:
	return MINION_WINDUP if enemy_type == EnemyType.MINION else BOSS_WINDUP


func _attack_active_time() -> float:
	return MINION_ATTACK if enemy_type == EnemyType.MINION else BOSS_ATTACK


func _recover_time() -> float:
	return MINION_RECOVER if enemy_type == EnemyType.MINION else BOSS_RECOVER


func _attack_range() -> float:
	return MINION_ATTACK_RANGE if enemy_type == EnemyType.MINION else BOSS_ATTACK_RANGE


func _detect_range() -> float:
	return MINION_DETECT_RANGE if enemy_type == EnemyType.MINION else BOSS_DETECT_RANGE


func _get_damage() -> int:
	return MINION_DAMAGE if enemy_type == EnemyType.MINION else BOSS_DAMAGE


func take_damage(amount: int) -> void:
	if _is_dead:
		return

	health -= amount
	animated_sprite.modulate = Color(1.5, 0.5, 0.5)
	await get_tree().create_timer(0.1).timeout
	if not is_instance_valid(self) or _is_dead:
		return
	animated_sprite.modulate = Color.WHITE

	if health <= 0:
		_die()


func _die() -> void:
	if _is_dead:
		return
	_is_dead = true
	velocity = Vector2.ZERO
	collision_layer = 0
	collision_mask = 0
	_deactivate_attack_hitbox()
	died.emit(self)
	queue_free()
