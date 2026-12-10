extends StaticBody2D
class_name RoomBarrier

## Animated pixel-art iron gate barrier using PNG/doors_lever_chest_animation.png.

const DOORS_SHEET := preload("res://PNG/doors_lever_chest_animation.png")
const FIRE_ZONE_TEX := preload("res://Dungeon tileset.png")
const CRYPT_DOORS_SHEET := preload("res://assets/dungeon/level5to6/Spritesheets/Door animations-Sheet.png")

static var _frames_cache: Dictionary = {}

@export var orientation: String = "horizontal"  # "horizontal" or "vertical"
@export var door_style: String = "bars"  # "bars" or "wood"
@export var level_theme: int = 0  # 0=Classic (Lv1-2), 1=FireZone (Lv3-4), 2=CreepyCrypt (Lv5-6)
@export var is_north_door: bool = false
@export var always_show_frame: bool = false
@export var gate_length: float = 192.0
@export var gate_thickness: float = 48.0

var _collision_shape: CollisionShape2D
var _sprites: Array[AnimatedSprite2D] = []
var _is_locked: bool = false

func _ready() -> void:
	z_index = 0
	_collision_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	if orientation == "vertical":
		rect.size = Vector2(gate_thickness, gate_length)
	else:
		rect.size = Vector2(gate_length, gate_thickness)
	_collision_shape.shape = rect
	_collision_shape.disabled = true
	add_child(_collision_shape)

	var anim_name: StringName = &"door" if door_style == "wood" else &"bars"

	if is_north_door and orientation == "horizontal" and level_theme == 2:
		# Creepy Crypt 48x48 skull-keystone doorway fits 3-tile Crypt wall (iy0-3..iy0-1) flush at y=-64
		var frames := _get_barrier_frames(level_theme, door_style)
		var sp := AnimatedSprite2D.new()
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.sprite_frames = frames
		sp.animation = anim_name
		sp.frame = frames.get_frame_count(anim_name) - 1 if always_show_frame else 0
		sp.position = Vector2(0.0, -64.0)
		sp.scale = Vector2(4.0, 4.0)
		add_child(sp)
		_sprites.append(sp)
	elif is_north_door and orientation == "horizontal" and level_theme == 1 and door_style == "wood":
		# Fire Zone 48x32 golden double door fits 2-tile Fire Zone wall (iy0-2..iy0-1) flush at y=-32
		var frames := _get_barrier_frames(level_theme, door_style)
		var sp := AnimatedSprite2D.new()
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.sprite_frames = frames
		sp.animation = anim_name
		sp.frame = frames.get_frame_count(anim_name) - 1 if always_show_frame else 0
		sp.position = Vector2(0.0, -32.0)
		sp.scale = Vector2(4.0, 4.0)
		add_child(sp)
		_sprites.append(sp)
	elif is_north_door and orientation == "horizontal" and level_theme == 0 and door_style == "wood":
		# Classic Craftpix arched wooden double doors centered in the 3-tile doorway flush with iy0-2..iy0-1
		var frames := _get_barrier_frames(level_theme, door_style)
		for side in [-1.0, 1.0]:
			var jamb := Sprite2D.new()
			jamb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var jat := AtlasTexture.new()
			jat.atlas = DOORS_SHEET
			jat.region = Rect2(0, 96, 8, 32)
			jamb.texture = jat
			jamb.position = Vector2(side * 80.0, -32.0)
			jamb.scale = Vector2(4.0, 4.0)
			add_child(jamb)
		var sp := AnimatedSprite2D.new()
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.sprite_frames = frames
		sp.animation = anim_name
		sp.frame = frames.get_frame_count(anim_name) - 1 if always_show_frame else 0
		sp.position = Vector2(0.0, -32.0)
		sp.scale = Vector2(4.0, 4.0)
		add_child(sp)
		_sprites.append(sp)
	else:
		# Seamless 3x narrow portcullis bars across 192px doorway opening (never overhangs into rooms)
		var strip_frames := _get_barrier_frames(level_theme, "bars_strip")
		for offset in [-64.0, 0.0, 64.0]:
			var sp := AnimatedSprite2D.new()
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp.sprite_frames = strip_frames
			sp.animation = &"bars"
			sp.frame = strip_frames.get_frame_count(&"bars") - 1 if always_show_frame else 0
			if orientation == "vertical":
				sp.rotation = PI * 0.5
				sp.position = Vector2(0.0, offset)
			else:
				sp.position = Vector2(offset, 0.0)
			sp.scale = Vector2(4.0, 4.0)
			add_child(sp)
			_sprites.append(sp)

	visible = always_show_frame

static func _get_barrier_frames(theme: int, style: String) -> SpriteFrames:
	var key := "%d_%s" % [theme, style]
	if _frames_cache.has(key):
		return _frames_cache[key]

	var sf := SpriteFrames.new()
	var anim_name: StringName = &"door" if style == "wood" else &"bars"
	sf.add_animation(anim_name)
	sf.set_animation_loop(anim_name, false)
	sf.set_animation_speed(anim_name, 14.0)

	if style == "bars_strip":
		if theme == 2:
			# Inner 16x16 iron bars from Creepy Crypt Door animations-Sheet.png (no 48x48 outer arch)
			for i in range(6):
				var at := AtlasTexture.new()
				at.atlas = CRYPT_DOORS_SHEET
				at.region = Rect2(i * 48 + 16, 148, 16, 16)
				sf.add_frame(&"bars", at)
		elif theme == 1:
			var closed := AtlasTexture.new()
			closed.atlas = FIRE_ZONE_TEX
			closed.region = Rect2(368, 24, 16, 20)
			sf.add_frame(&"bars", closed)
			var open := AtlasTexture.new()
			open.atlas = DOORS_SHEET
			open.region = Rect2(4 * 32 + 8, 7, 16, 14)
			sf.add_frame(&"bars", open)
		else:
			for i in range(5):
				var at := AtlasTexture.new()
				at.atlas = DOORS_SHEET
				at.region = Rect2(i * 32 + 8, 7, 16, 14)
				sf.add_frame(&"bars", at)
	elif theme == 2:
		# TGOD Creepy Crypt Door animations-Sheet.png (48x48 skull-framed gates/doors)
		var y_off := 176 if style == "wood" else 128
		for i in range(6):
			var at := AtlasTexture.new()
			at.atlas = CRYPT_DOORS_SHEET
			at.region = Rect2(i * 48, y_off, 48, 48)
			sf.add_frame(anim_name, at)
	elif theme == 1 and style == "wood":
		# Fire Zone Golden Double Doors (closed -> ajar, 48x32)
		for x_off in [0, 48]:
			var at := AtlasTexture.new()
			at.atlas = FIRE_ZONE_TEX
			at.region = Rect2(x_off, 80, 48, 32)
			sf.add_frame(anim_name, at)
	elif theme == 1:
		# Fire Zone iron fence bars (retreating/opening)
		var closed := AtlasTexture.new()
		closed.atlas = FIRE_ZONE_TEX
		closed.region = Rect2(368, 24, 16, 20)
		sf.add_frame(anim_name, closed)
		var open := AtlasTexture.new()
		open.atlas = DOORS_SHEET
		open.region = Rect2(4 * 32 + 8, 7, 16, 14)
		sf.add_frame(anim_name, open)
	elif style == "wood":
		# Craftpix dark-backed arched wooden double doors (Row 3: y=96..127)
		for i in range(5):
			var at := AtlasTexture.new()
			at.atlas = DOORS_SHEET
			at.region = Rect2(i * 32, 96, 32, 32)
			sf.add_frame(anim_name, at)
	else:
		# Craftpix iron portcullis bars
		for i in range(5):
			var at := AtlasTexture.new()
			at.atlas = DOORS_SHEET
			at.region = Rect2(i * 32 + 8, 7, 16, 14)
			sf.add_frame(anim_name, at)

	_frames_cache[key] = sf
	return sf

func set_locked(locked: bool) -> void:
	_is_locked = locked
	if _collision_shape:
		_collision_shape.set_deferred("disabled", not locked)
	if locked:
		visible = true
		for sp in _sprites:
			sp.play_backwards(sp.animation)
	else:
		if visible:
			for sp in _sprites:
				sp.play(sp.animation)
			await get_tree().create_timer(0.32).timeout
			if not is_instance_valid(self) or not is_inside_tree() or _is_locked:
				return
		visible = always_show_frame
