@tool
extends CharacterBody2D
class_name Enemy

enum Type {
	RED_HOOD,
	BARBARIAN,
	MOSS_GOLEM,
	YELLOW_FIGHTER,
	EXECUTIONER,
	ARMORED_KNIGHT
}

const ENEMY_TEXTURES = [
	preload("res://sprites/enemies/enemy_red_hood.png"),
	preload("res://sprites/enemies/enemy_barbarian.png"),
	preload("res://sprites/enemies/enemy_moss_golem.png"),
	preload("res://sprites/enemies/enemy_yellow_fighter.png"),
	preload("res://sprites/enemies/enemy_executioner.png"),
	preload("res://sprites/enemies/enemy_knight.png"),
]

const ENEMY_NAMES = [
	"Red Hood",
	"Barbarian",
	"Moss Golem",
	"Yellow Fighter",
	"Executioner",
	"Armored Knight"
]

signal defeated(enemy: Enemy)

@export var enemy_type: Type = Type.RED_HOOD:
	set(value):
		enemy_type = value
		update_visual()

@export var max_health: int = 100
@export var move_speed: float = 115.0
@export var acceleration: float = 900.0
@export var stop_distance: float = 36.0

var health: int = 100
var is_aggroed: bool = false
var is_dead: bool = false
var knockback_timer: float = 0.0
var target: Node2D = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var label: Label = $Label
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	health = max_health
	update_visual()
	update_label()

func update_visual() -> void:
	if not sprite:
		sprite = get_node_or_null("Sprite2D")
	if not label:
		label = get_node_or_null("Label")

	var type_idx = int(enemy_type)
	if type_idx >= 0 and type_idx < ENEMY_TEXTURES.size() and sprite:
		sprite.texture = ENEMY_TEXTURES[type_idx]

	if label:
		label.text = "%s (%d HP)" % [ENEMY_NAMES[type_idx], health]

func update_label() -> void:
	if not label:
		label = get_node_or_null("Label")
	var type_idx = int(enemy_type)
	if label:
		label.text = "%s (%d HP)" % [ENEMY_NAMES[type_idx], health]

func set_aggro(player_node: Node2D) -> void:
	if is_dead:
		return
	target = player_node
	is_aggroed = true

func take_damage(amount: int, knockback_dir: int) -> void:
	if Engine.is_editor_hint() or is_dead:
		return

	health = max(0, health - amount)
	update_label()

	# Knockback
	knockback_timer = 0.16
	velocity = Vector2(knockback_dir * 200.0, 0.0)

	# Damage flash (red flash)
	if sprite:
		var tween = create_tween()
		sprite.modulate = Color(1.5, 0.3, 0.3)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.2)

	if health <= 0:
		is_dead = true
		is_aggroed = false
		if collision_shape:
			collision_shape.set_deferred("disabled", true)
		if label:
			label.text = "DEFEATED!"
		defeated.emit(self)
		var fade = create_tween()
		fade.tween_property(self, "modulate:a", 0.0, 0.35)
		await fade.finished
		queue_free()

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if is_dead:
		velocity = velocity.move_toward(Vector2.ZERO, 700.0 * delta)
		move_and_slide()
		return

	if knockback_timer > 0.0:
		knockback_timer -= delta
		velocity = velocity.move_toward(Vector2.ZERO, 700.0 * delta)
	elif is_aggroed and is_instance_valid(target):
		var to_target = target.global_position - global_position
		if to_target.length() > stop_distance:
			var dir = to_target.normalized()
			velocity = velocity.move_toward(dir * move_speed, acceleration * delta)
			if sprite and abs(dir.x) > 0.05:
				sprite.flip_h = (dir.x < 0)
		else:
			velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, 700.0 * delta)

	move_and_slide()
