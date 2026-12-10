extends Area2D
class_name SlashWave

## 3rd-combo sword slash wave using res://free-pixel-slashes/swing/swing-steel-64.tres.
## Travels along the player's attack direction, hits enemies/props once, and applies slow when enabled.

const SLASH_FRAMES: SpriteFrames = preload("res://free-pixel-slashes/swing/swing-steel-64.tres")

var direction: Vector2 = Vector2.RIGHT
var speed: float = 380.0
var damage: int = 25
var apply_slow: bool = false
var slow_multiplier: float = 0.5
var slow_duration: float = 2.5
var scale_mult: float = 1.0
var fx_tint: Color = Color(0.85, 0.95, 1.0)

var _hit_ids: Dictionary = {}
var _sprite: AnimatedSprite2D
var _col_shape: CollisionShape2D

func setup(p_dir: Vector2, p_damage: int, p_apply_slow: bool, p_scale_mult: float = 1.0, p_tint: Color = Color(0.85, 0.95, 1.0)) -> void:
	direction = p_dir.normalized() if p_dir != Vector2.ZERO else Vector2.RIGHT
	damage = p_damage
	apply_slow = p_apply_slow
	scale_mult = p_scale_mult
	fx_tint = p_tint

func _ready() -> void:
	z_index = 2
	rotation = direction.angle()
	monitoring = true
	monitorable = false

	_sprite = AnimatedSprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.sprite_frames = SLASH_FRAMES
	_sprite.offset = Vector2(9, -1)
	_sprite.scale = Vector2(2.1, 2.1) * scale_mult
	_sprite.modulate = fx_tint
	_sprite.animation_finished.connect(queue_free)
	add_child(_sprite)
	_sprite.play(&"default")

	_col_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(64.0, 108.0) * scale_mult
	_col_shape.shape = rect
	_col_shape.position = Vector2(20.0 * scale_mult, 0.0)
	add_child(_col_shape)

	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	for body in get_overlapping_bodies():
		_try_hit_body(body)

func _on_body_entered(body: Node2D) -> void:
	_try_hit_body(body)

func _try_hit_body(body: Node2D) -> void:
	if body == null or not is_instance_valid(body) or body.is_in_group("player"):
		return
	var id := body.get_instance_id()
	if _hit_ids.has(id):
		return
	if body.has_method("take_damage"):
		_hit_ids[id] = true
		if damage > 0:
			body.take_damage(damage, Vector2.ZERO)
		if apply_slow and body.has_method("apply_slow"):
			body.apply_slow(slow_multiplier, slow_duration)

