extends Sprite2D
class_name VfxFlipbook

## Plays a single-shot flipbook sprite sheet and frees itself when done.

@export var cols: int = 1
@export var rows: int = 1
@export var total_frames: int = 1
@export var frame_ms: float = 40.0

var _elapsed_ms: float = 0.0

func setup(tex: Texture2D, p_cols: int, p_rows: int, p_frames: int, p_frame_ms: float, p_scale: Vector2, p_rot: float, p_offset: Vector2) -> void:
	texture = tex
	cols = p_cols
	rows = p_rows
	total_frames = p_frames
	frame_ms = p_frame_ms
	hframes = cols
	vframes = rows
	frame = 0
	scale = p_scale
	rotation = p_rot
	offset = p_offset
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func _process(delta: float) -> void:
	_elapsed_ms += delta * 1000.0
	var idx: int = int(_elapsed_ms / frame_ms)
	if idx >= total_frames:
		queue_free()
		return
	frame = idx
