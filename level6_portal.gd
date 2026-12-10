extends Area2D
class_name Level6Portal

signal portal_interacted

@export var auto_enter_on_touch: bool = false
var is_active: bool = false
var _player_nearby: Player = null

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var prompt_label: Label = $PromptLabel


func _ready() -> void:
	visible = false
	monitoring = false
	monitorable = false
	if sprite:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if prompt_label:
		prompt_label.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func activate() -> void:
	if is_active:
		return
	is_active = true
	visible = true
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)
	if sprite:
		sprite.play(&"idle")
		sprite.scale = Vector2(0.25, 0.25)
		var tw := create_tween()
		tw.tween_property(sprite, "scale", Vector2(1.0, 1.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_refresh_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if not is_active or _player_nearby == null or get_tree().paused:
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		portal_interacted.emit()


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_player_nearby = body
		_refresh_prompt()
		if auto_enter_on_touch and is_active and not get_tree().paused:
			portal_interacted.emit()


func _on_body_exited(body: Node2D) -> void:
	if body == _player_nearby:
		_player_nearby = null
		_refresh_prompt()


func _refresh_prompt() -> void:
	if prompt_label:
		prompt_label.visible = is_active and _player_nearby != null
