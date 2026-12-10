extends Area2D
class_name HeartPickup

## Restores 1 heart when the injured Player touches it.

@export var heal_amount: int = 1

var _base_y: float = 0.0
var _time: float = 0.0
var _collected: bool = false

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	_base_y = sprite.position.y if sprite else -14.0
	body_entered.connect(_on_body_entered)

	# Pop-in bounce
	if sprite:
		sprite.scale = Vector2(0.1, 0.1)
		var tw := create_tween()
		tw.tween_property(sprite, "scale", Vector2(0.72, 0.72), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	_time += delta
	if sprite:
		sprite.position.y = _base_y + sin(_time * 4.2) * 3.0

func _physics_process(_delta: float) -> void:
	if _collected:
		return
	for body in get_overlapping_bodies():
		if body is Player:
			_try_collect(body)
			return

func _on_body_entered(body: Node2D) -> void:
	_try_collect(body)

func _try_collect(body: Node2D) -> void:
	if _collected or not (body is Player):
		return
	var player := body as Player
	if player.hearts >= player.max_hearts:
		return
	_collected = true
	SFX.play("heart_collect")
	player.heal(heal_amount)
	var tw := create_tween()
	tw.parallel().tween_property(self, "position:y", position.y - 24.0, 0.22)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.22)
	await tw.finished
	queue_free()
