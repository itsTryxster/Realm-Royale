extends CharacterBody2D

@export var max_health: int = 100
var health: int = 100

@onready var label: Label = $Label
@onready var hp_bar: ProgressBar = $HPBar
@onready var visual: Sprite2D = $Visual

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	health = max_health
	update_label()

func take_damage(amount: int, knockback_dir = 1) -> void:
	health = max(0, health - amount)
	update_label()

	# Knockback (supports both Vector2 and int)
	if knockback_dir is Vector2:
		velocity = knockback_dir.normalized() * 140.0
	else:
		velocity.x = float(knockback_dir) * 140.0

	_spawn_damage_number(amount)

	# Damage flash
	if visual:
		var tween = create_tween()
		visual.modulate = Color(1.5, 0.4, 0.35)
		tween.tween_property(visual, "modulate", Color.WHITE, 0.2)

	if health <= 0:
		if label:
			label.text = "RESETTING..."
		await get_tree().create_timer(1.0).timeout
		health = max_health
		update_label()

func _spawn_damage_number(amount: int) -> void:
	var dmg := Label.new()
	dmg.text = "-%d" % amount
	dmg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dmg.position = Vector2(-24, -108)
	dmg.size = Vector2(48, 22)
	dmg.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
	dmg.add_theme_font_size_override("font_size", 14)
	add_child(dmg)
	var tw := create_tween()
	tw.parallel().tween_property(dmg, "position:y", -130.0, 0.45)
	tw.parallel().tween_property(dmg, "modulate:a", 0.0, 0.45)
	await tw.finished
	if is_instance_valid(dmg):
		dmg.queue_free()

func _physics_process(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 600 * delta)
	move_and_slide()

func update_label() -> void:
	if label:
		label.text = "Training Dummy"
	if hp_bar:
		hp_bar.max_value = max_health
		hp_bar.value = health
