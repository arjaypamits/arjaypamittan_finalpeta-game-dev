extends CharacterBody2D
class_name Player

signal health_changed(current: int, maximum: int)
signal died

const SPEED := 220.0
const JUMP_VELOCITY := -430.0
const GRAVITY := 980.0
const MAX_HEALTH := 100
const INVINCIBILITY_TIME := 0.6

const KICK_DAMAGE := 25
const KICK_COOLDOWN := 1.2
const KICK_DURATION := 0.45

const SUPER_KICK_DAMAGE := 50
const SUPER_KICK_COOLDOWN := 3.0
const SUPER_KICK_DURATION := 0.55

@export var kick_hitbox_path: NodePath = ^"KickHitbox"

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var kick_hitbox: Area2D = get_node(kick_hitbox_path)
@onready var kick_collision: CollisionShape2D = $KickHitbox/CollisionShape2D

var health: int = MAX_HEALTH
var _kick_cooldown_timer := 0.0
var _super_kick_cooldown_timer := 0.0
var _kick_active_timer := 0.0
var _invincible_timer := 0.0
var _is_dead := false
var _is_super_kick := false
var _active_kick_damage := 0
var _kick_hit_bodies: Array[Node] = []


func is_alive() -> bool:
	return not _is_dead


func get_super_kick_cooldown_ratio() -> float:
	if _super_kick_cooldown_timer <= 0.0:
		return 1.0
	return 1.0 - (_super_kick_cooldown_timer / SUPER_KICK_COOLDOWN)


func _ready() -> void:
	kick_hitbox.monitoring = false
	kick_collision.disabled = true
	kick_hitbox.body_entered.connect(_on_kick_body_entered)
	health_changed.emit(health, MAX_HEALTH)
	_play_animation(&"idle")
	global_position.y = LevelData.PLAYER_FEET_Y


func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	_update_timers(delta)

	if not is_on_floor():
		velocity.y += GRAVITY * delta

	_handle_movement()
	_handle_combat_input()
	_update_animation()

	move_and_slide()
	_prevent_fall_through_world()


func _update_timers(delta: float) -> void:
	if _kick_cooldown_timer > 0.0:
		_kick_cooldown_timer = maxf(_kick_cooldown_timer - delta, 0.0)

	if _super_kick_cooldown_timer > 0.0:
		_super_kick_cooldown_timer = maxf(_super_kick_cooldown_timer - delta, 0.0)

	if _kick_active_timer > 0.0:
		_kick_active_timer = maxf(_kick_active_timer - delta, 0.0)
		if _kick_active_timer <= 0.0:
			_end_kick()

	if _invincible_timer > 0.0:
		_invincible_timer = maxf(_invincible_timer - delta, 0.0)
		animated_sprite.modulate.a = 0.5 if int(_invincible_timer * 10.0) % 2 == 0 else 1.0
	else:
		animated_sprite.modulate.a = 1.0


func _handle_movement() -> void:
	if _kick_active_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, SPEED * 2.0 * get_physics_process_delta_time())
		return

	var direction := Input.get_axis(&"move_left", &"move_right")
	if direction != 0.0:
		velocity.x = direction * SPEED
		_set_facing(direction < 0.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED * 2.0 * get_physics_process_delta_time())

	if Input.is_action_just_pressed(&"jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY


func _handle_combat_input() -> void:
	if _kick_active_timer > 0.0:
		return

	if Input.is_action_just_pressed(&"super_kick") and _super_kick_cooldown_timer <= 0.0:
		_start_super_kick()
	elif Input.is_action_just_pressed(&"kick") and _kick_cooldown_timer <= 0.0:
		_start_kick(false)


func _start_kick(is_super: bool) -> void:
	_is_super_kick = is_super
	_active_kick_damage = SUPER_KICK_DAMAGE if is_super else KICK_DAMAGE
	_kick_active_timer = SUPER_KICK_DURATION if is_super else KICK_DURATION
	_kick_hit_bodies.clear()

	if is_super:
		_super_kick_cooldown_timer = SUPER_KICK_COOLDOWN
		_resize_kick_hitbox(true)
		AudioHelper.play_super_kick()
		_play_animation(&"super_kick")
	else:
		_kick_cooldown_timer = KICK_COOLDOWN
		_resize_kick_hitbox(false)
		AudioHelper.play_kick()
		_play_animation(&"strong_kick")

	kick_hitbox.monitoring = true
	kick_collision.disabled = false
	_update_kick_hitbox_position()


func _start_super_kick() -> void:
	_start_kick(true)


func _end_kick() -> void:
	kick_hitbox.monitoring = false
	kick_collision.disabled = true
	_is_super_kick = false
	_active_kick_damage = 0
	_resize_kick_hitbox(false)


func _resize_kick_hitbox(is_super: bool) -> void:
	var shape := kick_collision.shape as RectangleShape2D
	if shape == null:
		return
	shape.size = Vector2(72, 36) if is_super else Vector2(48, 28)


func _on_kick_body_entered(body: Node2D) -> void:
	if body == self or _kick_active_timer <= 0.0 or _active_kick_damage <= 0:
		return
	if body in _kick_hit_bodies:
		return
	if body.has_method(&"take_damage"):
		_kick_hit_bodies.append(body)
		body.take_damage(_active_kick_damage)
		AudioHelper.play_hit_enemy()


func take_damage(amount: int) -> void:
	if _is_dead or _invincible_timer > 0.0:
		return

	health = maxi(health - amount, 0)
	_invincible_timer = INVINCIBILITY_TIME
	health_changed.emit(health, MAX_HEALTH)
	AudioHelper.play_player_hurt()
	_play_animation(&"hit")

	if health <= 0:
		_die()


func _die() -> void:
	_is_dead = true
	velocity = Vector2.ZERO
	died.emit()
	_play_animation(&"hit")


func _update_animation() -> void:
	if _kick_active_timer > 0.0:
		return
	if _invincible_timer > 0.0 and animated_sprite.animation == &"hit":
		return

	if not is_on_floor():
		_play_animation(&"jump")
	elif absf(velocity.x) > 10.0:
		_play_animation(&"run")
	else:
		_play_animation(&"idle")


func _set_facing(face_left: bool) -> void:
	if animated_sprite.flip_h == face_left:
		return
	animated_sprite.flip_h = face_left
	_update_kick_hitbox_position()


func _update_kick_hitbox_position() -> void:
	var face_left := animated_sprite.flip_h
	var offset_x := (-58.0 if face_left else 58.0) if _is_super_kick else (-46.0 if face_left else 46.0)
	kick_collision.position = Vector2(offset_x, -24.0)


func _prevent_fall_through_world() -> void:
	if global_position.y > LevelData.GROUND_SURFACE_Y + 120.0:
		global_position = Vector2(160.0, LevelData.PLAYER_FEET_Y)
		velocity = Vector2.ZERO


func _play_animation(anim_name: StringName) -> void:
	if animated_sprite.animation != anim_name:
		animated_sprite.play(anim_name)
