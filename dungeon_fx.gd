extends AnimatedSprite2D
class_name DungeonFx

## Animated dungeon ambiance props (fire braziers, torches, flickering candles)
## built from PNG/fire_animation.png and PNG/fire_animation2.png.

enum FxKind {
	BRAZIER_LARGE,
	BRAZIER_SMALL,
	CANDLES_TRIPLE,
	CANDLES_DOUBLE,
	CANDLE_SINGLE,
	WALL_TORCH,
}

const FIRE_SHEET := preload("res://PNG/fire_animation.png")
const CANDLE_SHEET := preload("res://PNG/fire_animation2.png")

static var _cached_frames: Dictionary = {}

@export var kind: FxKind = FxKind.BRAZIER_LARGE

var _phase: float = 0.0
var _time: float = 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_phase = randf() * TAU
	sprite_frames = _get_or_build_frames(kind)
	play("burn")
	frame = randi() % max(1, sprite_frames.get_frame_count("burn"))
	if kind == FxKind.BRAZIER_LARGE or kind == FxKind.BRAZIER_SMALL:
		scale = Vector2(1.45, 1.45)
	elif kind == FxKind.WALL_TORCH:
		scale = Vector2(2.6, 2.6)
	else:
		scale = Vector2(1.65, 1.65)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var flicker := 0.88 + 0.12 * sin(_time * 8.0 + _phase)
	var radius := (44.0 if (kind == FxKind.BRAZIER_LARGE or kind == FxKind.BRAZIER_SMALL) else 26.0) * flicker
	var alpha := (0.085 if (kind == FxKind.BRAZIER_LARGE or kind == FxKind.BRAZIER_SMALL) else 0.06) * flicker
	draw_circle(Vector2(0, -6), radius, Color(1.0, 0.56, 0.18, alpha))

static func _get_or_build_frames(fx_kind: FxKind) -> SpriteFrames:
	if _cached_frames.has(fx_kind):
		return _cached_frames[fx_kind]

	var sf := SpriteFrames.new()
	sf.add_animation("burn")
	sf.set_animation_loop("burn", true)
	sf.set_animation_speed("burn", 9.5)

	match fx_kind:
		FxKind.BRAZIER_LARGE:
			for r in range(6):
				var at := AtlasTexture.new()
				at.atlas = FIRE_SHEET
				at.region = Rect2(80, r * 48, 48, 48)
				sf.add_frame("burn", at)
		FxKind.BRAZIER_SMALL:
			for r in range(6):
				var at := AtlasTexture.new()
				at.atlas = FIRE_SHEET
				at.region = Rect2(128, r * 48, 48, 48)
				sf.add_frame("burn", at)
		FxKind.CANDLES_TRIPLE:
			for r in range(6):
				var at := AtlasTexture.new()
				at.atlas = CANDLE_SHEET
				at.region = Rect2(0, r * 32, 32, 32)
				sf.add_frame("burn", at)
		FxKind.CANDLES_DOUBLE:
			for r in range(6):
				var at := AtlasTexture.new()
				at.atlas = CANDLE_SHEET
				at.region = Rect2(32, r * 32, 32, 32)
				sf.add_frame("burn", at)
		FxKind.CANDLE_SINGLE:
			for r in range(6):
				var at := AtlasTexture.new()
				at.atlas = CANDLE_SHEET
				at.region = Rect2(64, r * 32, 32, 32)
				sf.add_frame("burn", at)
		FxKind.WALL_TORCH:
			for r in range(6):
				var at := AtlasTexture.new()
				at.atlas = FIRE_SHEET
				at.region = Rect2(38, r * 48, 36, 48)
				sf.add_frame("burn", at)

	_cached_frames[fx_kind] = sf
	return sf
