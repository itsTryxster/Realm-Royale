extends CharacterBody2D
class_name Player

# ==============================================================================
# TOP-DOWN PLAYER CONTROLLER (Idle, Walk Up/Down/Side, Attack)
# ==============================================================================

signal health_changed(current_hearts: int, max_hearts: int)
signal died

@export var move_speed: float = 270.0
@export var acceleration: float = 2200.0
@export var friction: float = 2400.0

@export var attack_damage: int = 25
@export var attack_duration: float = 0.42  # 15 frames at 36 FPS

@export var max_hearts: int = 5
@export var hurt_invuln_duration: float = 1.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_shape: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox

enum State { IDLE, MOVE, ATTACK }
var current_state: State = State.IDLE

var hearts: int = 5
var invuln_timer: float = 0.0
var is_dead: bool = false
var attack_timer: float = 0.0
var last_facing_dir: Vector2 = Vector2.DOWN
var attack_dir: Vector2 = Vector2.RIGHT

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	hearts = max_hearts
	health_changed.emit(hearts, max_hearts)
	setup_default_inputs()
	disable_hitbox()
	if sprite:
		sprite.animation_finished.connect(_on_animation_finished)
	if hitbox:
		hitbox.area_entered.connect(_on_hitbox_area_entered)
		hitbox.body_entered.connect(_on_hitbox_body_entered)

func _on_animation_finished() -> void:
	if current_state == State.ATTACK:
		disable_hitbox()
		if sprite:
			sprite.rotation = 0.0
		current_state = State.IDLE

func setup_default_inputs() -> void:
	_register_key("move_left", [KEY_A, KEY_LEFT])
	_register_key("move_right", [KEY_D, KEY_RIGHT])
	_register_key("move_up", [KEY_W, KEY_UP])
	_register_key("move_down", [KEY_S, KEY_DOWN])
	_register_key("attack", [KEY_J, KEY_Z, KEY_SPACE])
	_register_mouse("attack", MOUSE_BUTTON_LEFT)

func _register_key(action_name: StringName, keys: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for key in keys:
		var event = InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action_name, event)

func _register_mouse(action_name: StringName, button: MouseButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event = InputEventMouseButton.new()
	event.button_index = button
	InputMap.action_add_event(action_name, event)

func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector2.ZERO
		return

	if invuln_timer > 0.0:
		invuln_timer -= delta
		if sprite:
			sprite.modulate.a = 0.55 if int(invuln_timer * 14.0) % 2 == 0 else 1.0
	else:
		if sprite and sprite.modulate.a != 1.0:
			sprite.modulate.a = 1.0
		_check_enemy_collision()

	handle_movement(delta)

	if current_state == State.ATTACK:
		handle_attack(delta)

	move_and_slide()
	update_animations()

func _check_enemy_collision() -> void:
	if not hurtbox:
		return
	for body in hurtbox.get_overlapping_bodies():
		if body.is_in_group("enemy") and not body.get("is_dead"):
			take_player_damage(1)
			return

func take_player_damage(amount: int = 1) -> void:
	if is_dead or invuln_timer > 0.0:
		return
	hearts = max(0, hearts - amount)
	health_changed.emit(hearts, max_hearts)
	invuln_timer = hurt_invuln_duration

	if sprite:
		var tween = create_tween()
		sprite.modulate = Color(1.6, 0.3, 0.3, 1.0)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.25)

	if hearts <= 0:
		is_dead = true
		disable_hitbox()
		if sprite:
			sprite.modulate = Color(0.7, 0.2, 0.2, 0.7)
		died.emit()

# ==============================================================================
# STATE HANDLERS
# ==============================================================================

func handle_movement(delta: float) -> void:
	if current_state != State.ATTACK and Input.is_action_just_pressed("attack"):
		start_attack()

	# 4/8-directional movement vector (works both while idle/moving and while attacking)
	var input_vector = Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)

	if input_vector != Vector2.ZERO:
		input_vector = input_vector.normalized()
		velocity = velocity.move_toward(input_vector * move_speed, acceleration * delta)
		last_facing_dir = input_vector
		if current_state != State.ATTACK:
			current_state = State.MOVE
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
		if current_state != State.ATTACK:
			current_state = State.IDLE

func handle_attack(delta: float) -> void:
	attack_timer -= delta
	update_hitbox_position()

	# Active hitbox during middle frames of the swing
	if attack_timer > 0.08 and attack_timer < 0.35:
		enable_hitbox()
	else:
		disable_hitbox()

# ==============================================================================
# COMBAT ACTIONS
# ==============================================================================

func start_attack() -> void:
	current_state = State.ATTACK
	attack_timer = attack_duration
	var to_mouse = get_global_mouse_position() - (global_position + Vector2(0.0, -18.0))
	if to_mouse.length() > 1.0:
		attack_dir = to_mouse.normalized()
	else:
		attack_dir = last_facing_dir.normalized() if last_facing_dir != Vector2.ZERO else Vector2.RIGHT
	if sprite:
		sprite.play("attack")
	update_hitbox_position()

func enable_hitbox() -> void:
	if hitbox_shape:
		hitbox_shape.disabled = false
	if hitbox:
		hitbox.set_meta("damage", attack_damage)

func disable_hitbox() -> void:
	if hitbox_shape:
		hitbox_shape.disabled = true

func update_hitbox_position() -> void:
	if not hitbox:
		return
	# Mouse-aimed 360-degree hitbox placement around character center
	var aim_dir = attack_dir.normalized() if attack_dir != Vector2.ZERO else Vector2.RIGHT
	hitbox.position = Vector2(0.0, -18.0) + aim_dir * 48.0
	hitbox.rotation = aim_dir.angle()

# ==============================================================================
# ANIMATION UPDATES
# ==============================================================================

func update_animations() -> void:
	if not sprite or not sprite.sprite_frames:
		return

	if current_state == State.ATTACK:
		var aim_dir = attack_dir.normalized() if attack_dir != Vector2.ZERO else Vector2.RIGHT
		if aim_dir.x < 0:
			sprite.flip_h = true
			sprite.rotation = clamp(-aim_dir.y * 0.55, -0.55, 0.55)
		else:
			sprite.flip_h = false
			sprite.rotation = clamp(aim_dir.y * 0.55, -0.55, 0.55)
		return

	sprite.rotation = 0.0

	if current_state == State.IDLE:
		sprite.play("idle")
		return

	# State.MOVE
	# Determine dominant direction: Up, Down, or Side
	if abs(last_facing_dir.y) > abs(last_facing_dir.x) and last_facing_dir.y < -0.3:
		sprite.play("walk_up")
	elif abs(last_facing_dir.y) > abs(last_facing_dir.x) and last_facing_dir.y > 0.3:
		sprite.play("walk_down")
	else:
		sprite.play("walk_side")
		sprite.flip_h = (last_facing_dir.x < 0)

# ==============================================================================
# HIT DETECTION
# ==============================================================================

func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("hurtbox"):
		print("[Combat] Hit connected on hurtbox!")

func _on_hitbox_body_entered(body: Node2D) -> void:
	if body != self and body.has_method("take_damage"):
		var knock_dir = int(sign(attack_dir.x)) if attack_dir.x != 0 else 1
		body.take_damage(attack_damage, knock_dir)
		print("[Combat] Hit target: ", body.name)
