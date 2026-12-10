extends StaticBody2D
class_name RoomBarrier

## Animated pixel-art iron gate barrier using PNG/doors_lever_chest_animation.png.

const DOORS_SHEET := preload("res://PNG/doors_lever_chest_animation.png")

static var _gate_frames: SpriteFrames = null

@export var orientation: String = "horizontal"  # "horizontal" or "vertical"
@export var gate_length: float = 192.0
@export var gate_thickness: float = 48.0

var _collision_shape: CollisionShape2D
var _sprites: Array[AnimatedSprite2D] = []

func _ready() -> void:
	z_index = 1
	_collision_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	if orientation == "vertical":
		rect.size = Vector2(gate_thickness, gate_length)
	else:
		rect.size = Vector2(gate_length, gate_thickness)
	_collision_shape.shape = rect
	_collision_shape.disabled = true
	add_child(_collision_shape)

	# Build seamless iron portcullis bars across the 3-tile (192px) doorway opening
	var frames := _get_gate_frames()
	for offset in [-64.0, 0.0, 64.0]:
		var sp := AnimatedSprite2D.new()
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.sprite_frames = frames
		sp.animation = &"bars"
		sp.frame = 0
		if orientation == "vertical":
			sp.rotation = PI * 0.5
			sp.position = Vector2(0.0, offset)
		else:
			sp.position = Vector2(offset, 0.0)
		sp.scale = Vector2(4.0, 4.0)
		add_child(sp)
		_sprites.append(sp)

	visible = false

static func _get_gate_frames() -> SpriteFrames:
	if _gate_frames != null:
		return _gate_frames
	var sf := SpriteFrames.new()
	sf.add_animation(&"bars")
	sf.set_animation_loop(&"bars", false)
	sf.set_animation_speed(&"bars", 14.0)
	# Slice strictly the transparent-backed inner iron grate (x=8..23, y=7..20)
	# so tiling 3x across 192px produces continuous uniform bars with no stone arch edges.
	for i in range(5):
		var at := AtlasTexture.new()
		at.atlas = DOORS_SHEET
		at.region = Rect2(i * 32 + 8, 7, 16, 14)
		sf.add_frame(&"bars", at)
	_gate_frames = sf
	return sf

func set_locked(locked: bool) -> void:
	if _collision_shape:
		_collision_shape.set_deferred("disabled", not locked)
	if locked:
		visible = true
		for sp in _sprites:
			sp.play_backwards(&"bars")
	else:
		if visible:
			for sp in _sprites:
				sp.play(&"bars")
			await get_tree().create_timer(0.32).timeout
			if not is_instance_valid(self) or not is_inside_tree():
				return
		visible = false
