extends Node2D
class_name TorchGlow

## Subtle flickering warm glow over dungeon wall torches without altering pixel art.

var _phase: float = 0.0
var _time: float = 0.0

func _ready() -> void:
	_phase = randf() * TAU

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var flicker := 0.88 + 0.12 * sin(_time * 7.5 + _phase) + 0.06 * sin(_time * 13.0 + _phase * 1.7)
	var r1 := 76.0 * flicker
	var r2 := 42.0 * flicker
	draw_circle(Vector2.ZERO, r1, Color(1.0, 0.52, 0.14, 0.065 * flicker))
	draw_circle(Vector2.ZERO, r2, Color(1.0, 0.68, 0.22, 0.095 * flicker))
