extends Area2D
class_name BossKey

## Golden key dropped by Boss Demon Slime to unlock the Princess's cage.

signal collected(player: Player)

var _time: float = 0.0
var _picked_up: bool = false

func _ready() -> void:
	z_index = 2
	collision_layer = 0
	collision_mask = 1

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 42.0
	col.shape = shape
	add_child(col)

	var lbl := Label.new()
	lbl.text = "Boss Key"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-50, -52)
	lbl.size = Vector2(100, 20)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35))
	lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.06, 0.09, 0.95))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	lbl.add_theme_font_size_override("font_size", 12)
	add_child(lbl)

	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var bob := sin(_time * 4.0) * 4.0
	var pulse := 0.7 + 0.3 * sin(_time * 6.0)
	var center := Vector2(0, -14.0 + bob)

	draw_circle(center, 24.0, Color(1.0, 0.85, 0.25, 0.16 * pulse))
	draw_arc(center, 24.0, 0.0, TAU, 24, Color(1.0, 0.9, 0.35, 0.55 * pulse), 2.0)

	# Golden key bow (ring)
	var gold := Color(1.0, 0.84, 0.22)
	var rim := Color(0.55, 0.36, 0.06)
	draw_circle(center + Vector2(-8, 0), 8.0, rim)
	draw_circle(center + Vector2(-8, 0), 6.5, gold)
	draw_circle(center + Vector2(-8, 0), 2.8, Color(0.15, 0.12, 0.14))

	# Key shaft & teeth
	draw_rect(Rect2(center.x - 2, center.y - 2.5, 20, 5), gold)
	draw_rect(Rect2(center.x + 10, center.y + 2.5, 3, 6), gold)
	draw_rect(Rect2(center.x + 15, center.y + 2.5, 3, 4), gold)

func _on_body_entered(body: Node2D) -> void:
	if _picked_up or not (body is Player):
		return
	_picked_up = true
	SFX.play("heart_collect")
	SFX.play("chest_open")
	collected.emit(body as Player)
	queue_free()
