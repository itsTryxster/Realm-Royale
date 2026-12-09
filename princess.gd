extends Area2D
class_name PrincessEntity

## Caged Princess in Level 7 Room 2; requires the Boss Key dropped by Demon Slime.

signal rescued(princess: PrincessEntity)

const CAGED_TEX := preload("res://prince-caged.png")
const PRINCESS_TEX := preload("res://princess.png")

var locked: bool = true
var has_key: bool = false
var boss_defeated: bool = false
var is_rescued: bool = false
var _player_nearby: Player = null
var _time: float = 0.0
var _sprite: Sprite2D
var _prompt_label: Label

func _ready() -> void:
	z_index = 1
	collision_layer = 0
	collision_mask = 1

	_sprite = Sprite2D.new()
	_sprite.texture = CAGED_TEX
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2(0.125, 0.125)
	_sprite.position = Vector2(0, -56)
	add_child(_sprite)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.position = Vector2(-130, -132)
	_prompt_label.size = Vector2(260, 24)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.45))
	_prompt_label.add_theme_color_override("font_shadow_color", Color(0.05, 0.06, 0.09, 0.95))
	_prompt_label.add_theme_constant_override("shadow_offset_x", 1)
	_prompt_label.add_theme_constant_override("shadow_offset_y", 1)
	_prompt_label.add_theme_font_size_override("font_size", 13)
	_prompt_label.visible = false
	add_child(_prompt_label)

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 84.0
	col.shape = shape
	add_child(col)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_refresh_visual()

func _process(delta: float) -> void:
	_time += delta
	if _sprite:
		var base_y := -32.0 if is_rescued else -56.0
		_sprite.position.y = base_y + sin(_time * 2.8) * 2.5
	queue_redraw()

func _draw() -> void:
	if is_rescued:
		return
	if not has_key:
		draw_arc(Vector2(0, -16), 46.0, 0.0, TAU, 32, Color(0.9, 0.25, 0.3, 0.5), 2.5)
	else:
		var pulse := 0.65 + 0.35 * sin(_time * 5.0)
		draw_circle(Vector2(0, -16), 48.0, Color(1.0, 0.85, 0.35, 0.16 * pulse))
		draw_arc(Vector2(0, -16), 48.0, 0.0, TAU, 32, Color(1.0, 0.88, 0.4, 0.85 * pulse), 2.5)

func on_boss_defeated() -> void:
	boss_defeated = true
	_refresh_visual()

func give_key() -> void:
	has_key = true
	locked = false
	_refresh_visual()

func _refresh_visual() -> void:
	if _sprite:
		if is_rescued:
			_sprite.texture = PRINCESS_TEX
			_sprite.scale = Vector2(2.6, 2.6)
			_sprite.position = Vector2(0, -32)
			_sprite.modulate = Color.WHITE
		else:
			_sprite.texture = CAGED_TEX
			_sprite.scale = Vector2(0.125, 0.125)
			_sprite.position = Vector2(0, -56)
			_sprite.modulate = Color.WHITE if has_key else Color(0.82, 0.82, 0.9)

	if _prompt_label:
		if is_rescued:
			_prompt_label.visible = false
		elif has_key:
			_prompt_label.text = "[E] Open Cage & Free Princess"
			_prompt_label.visible = true
		elif _player_nearby:
			_prompt_label.text = "Pick up the Boss Key!" if boss_defeated else "Defeat Demon Slime for Key!"
			_prompt_label.visible = true
		else:
			_prompt_label.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if not has_key or is_rescued or not _player_nearby:
		return
	if event.is_action_pressed("interact"):
		_trigger_rescue()

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_player_nearby = body as Player
		_refresh_visual()

func _on_body_exited(body: Node2D) -> void:
	if body == _player_nearby:
		_player_nearby = null
		_refresh_visual()

func _trigger_rescue() -> void:
	if is_rescued:
		return
	is_rescued = true
	SFX.play("block_break")
	SFX.play("stage_clear")
	_refresh_visual()
	rescued.emit(self)
