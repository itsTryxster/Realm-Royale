extends CharacterBody2D
class_name Player

# ==============================================================================
# TOP-DOWN PLAYER CONTROLLER (Idle, Walk Up/Down/Side, Attack)
# ==============================================================================

const HIT_SPARK_VFX := preload("res://hit_spark_vfx.tscn")
const SMOKE_PUFF_VFX := preload("res://smoke_puff_vfx.tscn")

signal health_changed(current_hearts: int, max_hearts: int)
signal died

@export var move_speed: float = 270.0
@export var acceleration: float = 2200.0
@export var friction: float = 2400.0

@export var attack_damage: int = 25
@export var attack_duration: float = 0.42  # 15 frames at 36 FPS

@export var max_hearts: int = 5
@export var hurt_invuln_duration: float = 1.0

@export var dash_speed: float = 640.0
@export var dash_duration: float = 0.16
@export var dash_cooldown: float = 0.55
@export var dash_invuln_duration: float = 0.5

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_shape: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var camera: Camera2D = $Camera2D
@onready var weapon_pivot: Node2D = $WeaponPivot
@onready var weapon_sprite: Sprite2D = $WeaponPivot/WeaponSprite
@onready var slash_vfx: AnimatedSprite2D = $WeaponPivot/SlashVFX

enum State { IDLE, MOVE, ATTACK }
var current_state: State = State.IDLE

var hearts: int = 5
var invuln_timer: float = 0.0
var is_dead: bool = false
var attack_timer: float = 0.0
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var dash_dir: Vector2 = Vector2.RIGHT
var last_facing_dir: Vector2 = Vector2.DOWN
var attack_dir: Vector2 = Vector2.RIGHT

var _hit_this_swing: Dictionary = {}
var _dash_phased_enemies: Array[Node] = []
var _knockback_vel: Vector2 = Vector2.ZERO
var _shake_timer: float = 0.0
var _shake_strength: float = 0.0

func _ready() -> void:
	add_to_group("player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	hearts = max_hearts
	health_changed.emit(hearts, max_hearts)
	setup_default_inputs()
	disable_hitbox()
	if sprite:
		sprite.animation_finished.connect(_on_animation_finished)
	if slash_vfx:
		slash_vfx.visible = false
		slash_vfx.animation_finished.connect(_on_slash_vfx_finished)
	if hitbox:
		hitbox.area_entered.connect(_on_hitbox_area_entered)
		hitbox.body_entered.connect(_on_hitbox_body_entered)

func reset_for_new_run(spawn_pos: Vector2) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	_knockback_vel = Vector2.ZERO
	is_dead = false
	invuln_timer = 0.0
	attack_timer = 0.0
	dash_timer = 0.0
	_set_enemy_phase(false)
	_hit_this_swing.clear()
	if slash_vfx:
		slash_vfx.visible = false
		slash_vfx.stop()
	current_state = State.IDLE
	hearts = max_hearts
	attack_damage = 25
	disable_hitbox()
	if sprite:
		sprite.modulate = Color.WHITE
		sprite.rotation = 0.0
		sprite.play("idle")
	health_changed.emit(hearts, max_hearts)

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
	_register_key("attack", [KEY_J, KEY_Z])
	_register_mouse("attack", MOUSE_BUTTON_LEFT)
	_register_key("dash", [KEY_SPACE])
	_register_key("interact", [KEY_E, KEY_F])

func _register_key(action_name: StringName, keys: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for key in keys:
		var exists := false
		for ev in InputMap.action_get_events(action_name):
			if ev is InputEventKey and ev.physical_keycode == key:
				exists = true
				break
		if not exists:
			var event = InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action_name, event)

func _register_mouse(action_name: StringName, button: MouseButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventMouseButton and ev.button_index == button:
			return
	var event = InputEventMouseButton.new()
	event.button_index = button
	InputMap.action_add_event(action_name, event)

func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector2.ZERO
		return

	_update_camera_shake(delta)

	if dash_cooldown_timer > 0.0:
		dash_cooldown_timer = max(0.0, dash_cooldown_timer - delta)

	if invuln_timer > 0.0:
		invuln_timer -= delta
		if sprite:
			sprite.modulate.a = 0.55 if int(invuln_timer * 14.0) % 2 == 0 else 1.0
	else:
		if sprite and sprite.modulate.a != 1.0:
			sprite.modulate.a = 1.0
		_check_enemy_collision()

	if Input.is_action_just_pressed("dash") and dash_timer <= 0.0 and dash_cooldown_timer <= 0.0:
		start_dash()

	if dash_timer > 0.0:
		dash_timer -= delta
		velocity = dash_dir * dash_speed
		if dash_timer <= 0.0:
			_set_enemy_phase(false)
	else:
		handle_movement(delta)

	if current_state == State.ATTACK:
		handle_attack(delta)
	else:
		_update_weapon_float()

	if _knockback_vel.length() > 5.0 and dash_timer <= 0.0:
		velocity = _knockback_vel
		_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 1600.0 * delta)

	move_and_slide()
	update_animations()

func start_dash() -> void:
	var input_vector := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	if input_vector != Vector2.ZERO:
		dash_dir = input_vector.normalized()
		last_facing_dir = dash_dir
	elif last_facing_dir != Vector2.ZERO:
		dash_dir = last_facing_dir.normalized()
	else:
		dash_dir = Vector2.DOWN

	dash_timer = dash_duration
	dash_cooldown_timer = dash_cooldown
	invuln_timer = max(invuln_timer, dash_invuln_duration)
	_set_enemy_phase(true)
	_spawn_smoke_puff(global_position + Vector2(0.0, -8.0))
	SFX.play("dash")

func _set_enemy_phase(enabled: bool) -> void:
	if enabled:
		_set_enemy_phase(false)
		for node in get_tree().get_nodes_in_group("enemy"):
			if node is PhysicsBody2D and is_instance_valid(node):
				add_collision_exception_with(node)
				_dash_phased_enemies.append(node)
	else:
		for node in _dash_phased_enemies:
			if is_instance_valid(node):
				remove_collision_exception_with(node)
		_dash_phased_enemies.clear()

func _spawn_smoke_puff(world_pos: Vector2) -> void:
	if not get_parent():
		return
	var puff := SMOKE_PUFF_VFX.instantiate() as AnimatedSprite2D
	if puff:
		get_parent().add_child(puff)
		puff.global_position = world_pos
		puff.flip_h = (dash_dir.x < 0)

func _check_enemy_collision() -> void:
	if not hurtbox:
		return
	for body in hurtbox.get_overlapping_bodies():
		if body.is_in_group("enemy") and not body.get("is_dead"):
			var push_dir := (global_position - body.global_position).normalized()
			if push_dir == Vector2.ZERO:
				push_dir = -last_facing_dir
			take_player_damage(1, push_dir)
			return

func heal(amount: int = 1) -> void:
	if is_dead:
		return
	hearts = min(max_hearts, hearts + amount)
	health_changed.emit(hearts, max_hearts)
	if sprite:
		var tween = create_tween()
		sprite.modulate = Color(0.5, 1.5, 0.7, 1.0)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.28)

func take_player_damage(amount: int = 1, knock_dir: Vector2 = Vector2.ZERO) -> void:
	if is_dead or invuln_timer > 0.0:
		return
	SFX.play("hurt")
	hearts = max(0, hearts - amount)
	health_changed.emit(hearts, max_hearts)
	invuln_timer = hurt_invuln_duration
	if knock_dir != Vector2.ZERO:
		_knockback_vel = knock_dir.normalized() * 320.0
	_trigger_shake(6.5, 0.18)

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

func _trigger_shake(strength: float, duration: float) -> void:
	_shake_strength = max(_shake_strength, strength)
	_shake_timer = max(_shake_timer, duration)

func _update_camera_shake(delta: float) -> void:
	if not camera:
		return
	if _shake_timer > 0.0:
		_shake_timer -= delta
		camera.offset = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
	else:
		_shake_strength = 0.0
		camera.offset = Vector2.ZERO

# ==============================================================================
# STATE HANDLERS
# ==============================================================================

func handle_movement(delta: float) -> void:
	if current_state != State.ATTACK and Input.is_action_just_pressed("attack"):
		start_attack()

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

	# Sweep floating sword along the slash arc
	if weapon_pivot and weapon_sprite:
		weapon_pivot.rotation = attack_dir.angle()
		var progress := clampf(1.0 - (attack_timer / attack_duration), 0.0, 1.0)
		var swing_dir := -1.0 if attack_dir.x < 0 else 1.0
		var arc_angle := lerpf(-1.35 * swing_dir, 1.35 * swing_dir, progress)
		weapon_sprite.position = Vector2(cos(arc_angle), sin(arc_angle)) * 28.0
		weapon_sprite.rotation = arc_angle + deg_to_rad(45.0)

	# Active hitbox during middle frames of the swing
	if attack_timer > 0.08 and attack_timer < 0.35:
		enable_hitbox()
		_scan_overlapping_targets()
	else:
		disable_hitbox()

# ==============================================================================
# COMBAT ACTIONS
# ==============================================================================

func start_attack() -> void:
	current_state = State.ATTACK
	attack_timer = attack_duration
	_hit_this_swing.clear()
	var to_mouse = get_global_mouse_position() - (global_position + Vector2(0.0, -18.0))
	if to_mouse.length() > 1.0:
		attack_dir = to_mouse.normalized()
	else:
		attack_dir = last_facing_dir.normalized() if last_facing_dir != Vector2.ZERO else Vector2.RIGHT
	if weapon_pivot:
		weapon_pivot.rotation = attack_dir.angle()
	if slash_vfx:
		slash_vfx.visible = true
		slash_vfx.flip_v = (attack_dir.x < 0)
		slash_vfx.frame = 0
		slash_vfx.play("slash")
	SFX.play("sword_swing")
	if sprite:
		sprite.play("attack")
	update_hitbox_position()

func _update_weapon_float() -> void:
	if not weapon_pivot or not weapon_sprite:
		return
	var to_mouse := get_global_mouse_position() - weapon_pivot.global_position
	if to_mouse.length() > 1.0:
		weapon_pivot.rotation = to_mouse.angle()
	var bob := sin(Time.get_ticks_msec() * 0.006) * 2.0
	weapon_sprite.position = Vector2(22.0, bob)
	weapon_sprite.rotation = deg_to_rad(45.0)

func _on_slash_vfx_finished() -> void:
	if slash_vfx:
		slash_vfx.visible = false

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
		sprite.rotation = 0.0
		sprite.flip_h = (aim_dir.x < 0)
		return

	sprite.rotation = 0.0

	if current_state == State.IDLE:
		sprite.flip_h = false
		sprite.play("idle")
		return

	# Use move_UP (walk_up) when moving north or diagonally north,
	# and move_DOWN (walk_down) when moving south or diagonally south
	if last_facing_dir.y < -0.1:
		sprite.flip_h = false
		sprite.play("walk_up")
	elif last_facing_dir.y > 0.1:
		sprite.flip_h = false
		sprite.play("walk_down")
	else:
		sprite.play("walk_side")
		sprite.flip_h = (last_facing_dir.x < 0)

# ==============================================================================
# HIT DETECTION
# ==============================================================================

func _scan_overlapping_targets() -> void:
	if not hitbox:
		return
	for body in hitbox.get_overlapping_bodies():
		_try_hit_body(body)

func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("hurtbox"):
		pass

func _on_hitbox_body_entered(body: Node2D) -> void:
	_try_hit_body(body)

func _try_hit_body(body: Node2D) -> void:
	if body == self or not is_instance_valid(body):
		return
	var id := body.get_instance_id()
	if _hit_this_swing.has(id):
		return
	if body.has_method("take_damage"):
		_hit_this_swing[id] = true
		body.take_damage(attack_damage, attack_dir)
		_spawn_hit_spark(body.global_position + Vector2(0.0, -22.0))
		_trigger_shake(3.0, 0.09)

func _spawn_hit_spark(world_pos: Vector2) -> void:
	if not get_parent():
		return
	var spark := HIT_SPARK_VFX.instantiate() as Node2D
	if spark:
		spark.global_position = world_pos
		spark.rotation = attack_dir.angle()
		get_parent().add_child(spark)
