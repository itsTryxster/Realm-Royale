extends Area2D
class_name DungeonTrap

## Animated spike floor trap using PNG/trap_animation.png.
## Cycles: Retracted -> Warning -> Active Spikes (damages Player on contact).

const TRAP_SHEET := preload("res://PNG/trap_animation.png")
const FIRE_ZONE_TEX := preload("res://Dungeon tileset.png")

static var _cached_frames: Dictionary = {}
static var _fire_zone_frames: SpriteFrames = null

enum TrapState { SAFE, WARNING, ACTIVE }

@export var trap_col: int = 1  # 0=ring, 1=square, 2=cross
@export var fire_zone_style: bool = false

var _state: TrapState = TrapState.SAFE
var _timer: float = 0.0
var _sprite: AnimatedSprite2D

func _ready() -> void:
	z_index = -1
	_timer = randf_range(0.0, 1.8)

	_sprite = AnimatedSprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if fire_zone_style:
		_sprite.scale = Vector2(4.0, 4.0)
		_sprite.position = Vector2.ZERO
		_sprite.sprite_frames = _get_fire_zone_frames()
	else:
		_sprite.scale = Vector2(1.25, 1.25)
		_sprite.position = Vector2(0, -10)
		_sprite.sprite_frames = _get_frames(clampi(trap_col, 0, 2))
	_sprite.animation = "trap"
	_sprite.frame = 0
	add_child(_sprite)

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44, 44)
	col.shape = rect
	add_child(col)

func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		match _state:
			TrapState.SAFE:
				_state = TrapState.WARNING
				_timer = 0.65
				_sprite.frame = 1
				_sprite.modulate = Color(1.25, 0.95, 0.75)
			TrapState.WARNING:
				_state = TrapState.ACTIVE
				_timer = 1.05
				_sprite.frame = 3
				_sprite.modulate = Color.WHITE
			TrapState.ACTIVE:
				_state = TrapState.SAFE
				_timer = 2.1
				_sprite.frame = 0
				_sprite.modulate = Color.WHITE

	if _state == TrapState.ACTIVE:
		for body in get_overlapping_bodies():
			if body is Player and not body.is_dead and body.invuln_timer <= 0.0 and body.dash_timer <= 0.0:
				if global_position.distance_to(body.global_position) <= 40.0:
					var push := (body.global_position - global_position).normalized()
					body.take_player_damage(1, push)

static func _get_frames(col_idx: int = 1) -> SpriteFrames:
	if _cached_frames.has(col_idx):
		return _cached_frames[col_idx]
	var sf := SpriteFrames.new()
	sf.add_animation("trap")
	sf.set_animation_loop("trap", false)
	for r in range(5):
		var at := AtlasTexture.new()
		at.atlas = TRAP_SHEET
		at.region = Rect2(col_idx * 48, r * 80, 48, 80)
		sf.add_frame("trap", at)
	_cached_frames[col_idx] = sf
	return sf

static func _get_fire_zone_frames() -> SpriteFrames:
	if _fire_zone_frames != null:
		return _fire_zone_frames
	var sf := SpriteFrames.new()
	sf.add_animation("trap")
	sf.set_animation_loop("trap", false)
	for x_tile in [15, 14, 13, 12, 15]:
		var at := AtlasTexture.new()
		at.atlas = FIRE_ZONE_TEX
		at.region = Rect2(x_tile * 16, 32, 16, 16)
		sf.add_frame("trap", at)
	_fire_zone_frames = sf
	return sf
