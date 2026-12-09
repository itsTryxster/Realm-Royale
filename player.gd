<<<<<<< HEAD
extends CharacterBody2D
class_name Player

# ==============================================================================
# TOP-DOWN PLAYER CONTROLLER (Idle, Walk Up/Down/Side, Attack)
# ==============================================================================

const HIT_SPARK_VFX := preload("res://hit_spark_vfx.tscn")
const SMOKE_PUFF_VFX := preload("res://smoke_puff_vfx.tscn")
const FULL_SWORDS_TEX := preload("res://sprites/weapons/full_swords.png")
const SLASH_WAVE_SCRIPT := preload("res://slash_wave.gd")

const SWORD_REGION_DEFAULT := Rect2(64, 16, 16, 16)
const SWORD_REGION_WATER := Rect2(64, 112, 16, 16)
const SWORD_REGION_FIRE := Rect2(64, 96, 16, 16)
const SWORD_REGION_EARTH := Rect2(64, 16, 16, 16)

const BASE_SWORD_SCALE := Vector2(2.1, 2.1)
const BASE_SLASH_SCALE := Vector2(1.24, 1.24)
const BASE_SLASH_POS_X := 43.0
const BASE_HITBOX_SIZE := Vector2(114.0, 102.0)

const BASE_HITBOX_DIST := 58.0
const BASE_ATTACK_DAMAGE := 25
const BASE_MAX_HEARTS := 5
const EARTH_BONUS_HEARTS := 2
const BIG_SWORD_SCALE_MULT := 1.4

signal health_changed(current_hearts: int, max_hearts: int)
signal shield_changed(current_shield: int, max_shield: int)
signal active_element_changed(element_id: String)
signal died

@export var move_speed: float = 270.0
@export var acceleration: float = 2200.0
@export var friction: float = 2400.0

@export var attack_damage: int = 25
@export var attack_duration: float = 0.42 # 15 frames at 36 FPS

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

enum State {IDLE, MOVE, ATTACK}
var current_state: State = State.IDLE

var hearts: int = 5
var max_shield: int = 0
var shield: int = 0
var unlocked_elements: Array[String] = ["normal"]
var active_element: String = "normal"
var invuln_timer: float = 0.0
var is_dead: bool = false
var attack_timer: float = 0.0
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var dash_dir: Vector2 = Vector2.RIGHT
var last_facing_dir: Vector2 = Vector2.DOWN
var attack_dir: Vector2 = Vector2.RIGHT

var _hit_this_swing: Dictionary = {}
var _healed_this_swing: bool = false
var _dash_phased_enemies: Array[Node] = []
var _knockback_vel: Vector2 = Vector2.ZERO
var _shake_timer: float = 0.0
var _shake_strength: float = 0.0
var _sword_reach_scale: float = 1.0
var _element_fx_color: Color = Color.WHITE
var _combo_step: int = 0

func _ready() -> void:
	add_to_group("player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	hearts = max_hearts
	if hitbox_shape and hitbox_shape.shape:
		hitbox_shape.shape = hitbox_shape.shape.duplicate()
	_apply_sword_visuals()
	health_changed.emit(hearts, max_hearts)
	shield_changed.emit(shield, max_shield)
	active_element_changed.emit(active_element)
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

func reset_for_new_run(spawn_pos: Vector2, reset_progression: bool = false) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	_knockback_vel = Vector2.ZERO
	is_dead = false
	invuln_timer = 0.0
	attack_timer = 0.0
	dash_timer = 0.0
	_set_enemy_phase(false)
	_hit_this_swing.clear()
	_healed_this_swing = false
	_combo_step = 0
	if slash_vfx:
		slash_vfx.visible = false
		slash_vfx.stop()
	current_state = State.IDLE
	if reset_progression:
		unlocked_elements = ["normal"]
		active_element = "normal"
		max_hearts = BASE_MAX_HEARTS
		max_shield = 0
		shield = 0
		attack_damage = BASE_ATTACK_DAMAGE
	else:
		max_shield = 0
		shield = 0
		max_hearts = BASE_MAX_HEARTS + (EARTH_BONUS_HEARTS if active_element == "earth" else 0)
	hearts = max_hearts
	_apply_sword_visuals()
	disable_hitbox()
	if sprite:
		sprite.modulate = Color.WHITE
		sprite.rotation = 0.0
		sprite.play("idle")
	health_changed.emit(hearts, max_hearts)
	shield_changed.emit(shield, max_shield)
	active_element_changed.emit(active_element)

func unlock_elemental_ability(ability_id: String) -> void:
	if not unlocked_elements.has(ability_id):
		unlocked_elements.append(ability_id)
	equip_element(ability_id)

func equip_element(element_id: String) -> void:
	if not unlocked_elements.has(element_id):
		element_id = "normal"
	var prev_max := max_hearts
	active_element = element_id
	max_hearts = BASE_MAX_HEARTS + (EARTH_BONUS_HEARTS if active_element == "earth" else 0)
	if max_hearts > prev_max:
		hearts = min(max_hearts, hearts + (max_hearts - prev_max))
	else:
		hearts = min(hearts, max_hearts)
	max_shield = 0
	shield = 0
	_apply_sword_visuals()
	health_changed.emit(hearts, max_hearts)
	shield_changed.emit(shield, max_shield)
	active_element_changed.emit(active_element)

func _apply_sword_visuals() -> void:
	var is_big_sword := (active_element == "fire" or active_element == "earth")
	_sword_reach_scale = BIG_SWORD_SCALE_MULT if is_big_sword else 1.0

	var sword_region := SWORD_REGION_DEFAULT
	var sword_modulate := Color.WHITE
	var slash_modulate := Color.WHITE
	_element_fx_color = Color.WHITE

	match active_element:
		"water":
			sword_region = SWORD_REGION_WATER
			sword_modulate = Color(0.82, 0.95, 1.0)
			slash_modulate = Color(0.35, 0.8, 1.0)
			_element_fx_color = slash_modulate
		"fire":
			sword_region = SWORD_REGION_FIRE
			sword_modulate = Color(1.0, 0.78, 0.62)
			slash_modulate = Color(1.0, 0.45, 0.2)
			_element_fx_color = slash_modulate
		"earth":
			sword_region = SWORD_REGION_EARTH
			sword_modulate = Color(0.85, 0.72, 0.35)
			slash_modulate = Color(0.85, 0.72, 0.35)
			_element_fx_color = sword_modulate

	if weapon_sprite:
		var atlas := weapon_sprite.texture as AtlasTexture
		if atlas == null or atlas.atlas != FULL_SWORDS_TEX:
			atlas = AtlasTexture.new()
			atlas.atlas = FULL_SWORDS_TEX
			weapon_sprite.texture = atlas
		else:
			atlas = atlas.duplicate() as AtlasTexture
			weapon_sprite.texture = atlas
		atlas.region = sword_region
		weapon_sprite.scale = BASE_SWORD_SCALE * _sword_reach_scale
		weapon_sprite.modulate = sword_modulate

	if slash_vfx:
		slash_vfx.scale = BASE_SLASH_SCALE * _sword_reach_scale
		slash_vfx.position = Vector2(BASE_SLASH_POS_X * _sword_reach_scale, 0.0)
		slash_vfx.modulate = slash_modulate

	if hitbox_shape and hitbox_shape.shape is RectangleShape2D:
		(hitbox_shape.shape as RectangleShape2D).size = BASE_HITBOX_SIZE * _sword_reach_scale

	update_hitbox_position()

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
	if not hurtbox or is_dead or invuln_timer > 0.0 or dash_timer > 0.0:
		return
	for body in hurtbox.get_overlapping_bodies():
		if not is_instance_valid(body) or body.is_queued_for_deletion():
			continue
		if body.is_in_group("enemy") and not body.get("is_dead") and float(body.get("knockback_timer")) <= 0.0:
			var push_dir := (global_position - body.global_position).normalized()
			if push_dir == Vector2.ZERO:
				push_dir = - last_facing_dir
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
	if is_dead or invuln_timer > 0.0 or dash_timer > 0.0:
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
		weapon_sprite.position = Vector2(cos(arc_angle), sin(arc_angle)) * (28.0 * _sword_reach_scale)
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
	_healed_this_swing = false
	_combo_step = (_combo_step % 3) + 1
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
	if active_element == "water" and _combo_step == 3:
		_spawn_combo_slash_wave()
	SFX.play("sword_swing")
	if sprite:
		sprite.play("attack")
	update_hitbox_position()

func _spawn_combo_slash_wave() -> void:
	if not get_parent():
		return
	var wave: SlashWave = SLASH_WAVE_SCRIPT.new()
	wave.setup(attack_dir, 0, true, _sword_reach_scale, Color(0.35, 0.8, 1.0))
	wave.global_position = global_position + Vector2(0.0, -18.0) + attack_dir * (26.0 * _sword_reach_scale)
	get_parent().add_child(wave)

func _update_weapon_float() -> void:
	if not weapon_pivot or not weapon_sprite:
		return
	var to_mouse := get_global_mouse_position() - weapon_pivot.global_position
	if to_mouse.length() > 1.0:
		weapon_pivot.rotation = to_mouse.angle()
	var bob := sin(Time.get_ticks_msec() * 0.006) * 2.0
	weapon_sprite.position = Vector2(22.0 * _sword_reach_scale, bob)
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
	hitbox.position = Vector2(0.0, -18.0) + aim_dir * (BASE_HITBOX_DIST * _sword_reach_scale)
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
		var knock_vec := Vector2.ZERO if (active_element == "normal" or active_element == "water") else attack_dir
		body.take_damage(attack_damage, knock_vec)
		if active_element == "fire" and body.has_method("apply_burn"):
			body.apply_burn(8, 3.0, 0.6)
		elif active_element == "earth" and body is Enemy and not _healed_this_swing:
			_healed_this_swing = true
			if hearts < max_hearts:
				heal(1)
		_spawn_hit_spark(body.global_position + Vector2(0.0, -22.0))
		_trigger_shake(3.0, 0.09)

func _spawn_hit_spark(world_pos: Vector2) -> void:
	if not get_parent():
		return
	var spark := HIT_SPARK_VFX.instantiate() as Node2D
	if spark:
		spark.global_position = world_pos
		spark.rotation = attack_dir.angle()
		spark.scale = Vector2.ONE * (1.25 if (active_element == "fire" or active_element == "earth") else 1.0)
		spark.modulate = _element_fx_color
		get_parent().add_child(spark)
=======
extends CharacterBody2D
class_name Player

# ==============================================================================
# TOP-DOWN PLAYER CONTROLLER (Idle, Walk Up/Down/Side, Attack)
# ==============================================================================

const HIT_SPARK_VFX := preload("res://hit_spark_vfx.tscn")
const SMOKE_PUFF_VFX := preload("res://smoke_puff_vfx.tscn")

signal health_changed(current_hearts: int, max_hearts: int)
signal died
signal god_mode_toggled(enabled: bool)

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
var god_mode: bool = false
var _saved_attack_damage: int = 25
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

func toggle_god_mode() -> bool:
	god_mode = not god_mode
	if god_mode:
		_saved_attack_damage = attack_damage
		attack_damage = 500
		hearts = max_hearts
		health_changed.emit(hearts, max_hearts)
		if sprite:
			sprite.modulate = Color(1.15, 0.95, 0.45)
	else:
		attack_damage = _saved_attack_damage
		if sprite:
			sprite.modulate = Color.WHITE
	god_mode_toggled.emit(god_mode)
	return god_mode

func take_player_damage(amount: int = 1, knock_dir: Vector2 = Vector2.ZERO) -> void:
	if is_dead or invuln_timer > 0.0 or god_mode:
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
>>>>>>> 638e945 (level 7 final boss)
