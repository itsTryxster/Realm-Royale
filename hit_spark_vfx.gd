extends Node2D

@onready var base_sprite: AnimatedSprite2D = $BaseSprite
@onready var emission_sprite: AnimatedSprite2D = $EmissionSprite

func _ready() -> void:
	if base_sprite:
		base_sprite.animation_finished.connect(queue_free)
		base_sprite.play("spark")
	if emission_sprite:
		emission_sprite.play("spark")
