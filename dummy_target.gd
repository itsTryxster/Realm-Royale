extends CharacterBody2D

@export var max_health: int = 100
var health: int = 100

@onready var label: Label = $Label
@onready var visual: ColorRect = $Visual

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	health = max_health
	update_label()

func take_damage(amount: int, knockback_dir: int) -> void:
	health = max(0, health - amount)
	update_label()

	# Knockback
	velocity.x = knockback_dir * 160.0

	# Damage flash
	var tween = create_tween()
	visual.color = Color(1.0, 0.2, 0.2)
	tween.tween_property(visual, "color", Color(0.85, 0.55, 0.25), 0.2)

	if health <= 0:
		label.text = "DEFEATED!"
		await get_tree().create_timer(1.2).timeout
		health = max_health
		update_label()

func _physics_process(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 600 * delta)
	move_and_slide()

func update_label() -> void:
	label.text = "Dummy HP: %d" % health
