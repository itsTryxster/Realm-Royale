@tool
extends StaticBody2D
class_name DungeonProp

## Y-sorted dungeon obstacles sliced cleanly from PNG/Objects.png and PNG/walls_floor.png.
## Crates and barrels can be smashed with sword attacks; pillars, sacks, and gold are indestructible.

enum PropType {
	PILLAR,
	PILLAR_BROKEN,
	SACKS,
	CRATE,
	BARREL,
	CRATE_STACK,
	GOLD_PILE,
	WALL_SHIELD,
	WALL_LADDER,
	LEVER,
	IRON_FENCE,
}

const OBJECTS_TEX := preload("res://PNG/Objects.png")
const WALLS_TEX := preload("res://PNG/walls_floor.png")
const DOORS_LEVER_TEX := preload("res://PNG/doors_lever_chest_animation.png")
const FIRE_ZONE_TEX := preload("res://Dungeon tileset.png")
const CREEPY_CRYPT_TEX := preload("res://assets/dungeon/level5to6/TGOD_CreepyCrypt.png")
const CRYPT_LEVER_TEX := preload("res://assets/dungeon/level5to6/Spritesheets/Lever-Sheet.png")
const HEART_SCENE := preload("res://heart_pickup.tscn")

static var _pillar_tex: ImageTexture = null

@export var prop_type: PropType = PropType.PILLAR:
	set(value):
		prop_type = value
		_apply_prop_config()

@export var fire_zone_style: bool = false:
	set(value):
		fire_zone_style = value
		_apply_prop_config()

@export var creepy_crypt_style: bool = false:
	set(value):
		creepy_crypt_style = value
		_apply_prop_config()

var hp: int = 50
var _destructible: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	_apply_prop_config()

func _make_region(tex: Texture2D, rect: Rect2) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = rect
	return at

static func _get_pillar_texture() -> Texture2D:
	if _pillar_tex != null:
		return _pillar_tex
	var src: Image = WALLS_TEX.get_image()
	if src == null or src.is_empty():
		return WALLS_TEX
	var img := Image.create(32, 44, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Top beveled stone cap (32x16) from (0,5),(2,5) top + (0,7),(2,7) bottom
	img.blit_rect(src, Rect2i(0, 80, 16, 8), Vector2i(0, 0))
	img.blit_rect(src, Rect2i(32, 80, 16, 8), Vector2i(16, 0))
	img.blit_rect(src, Rect2i(0, 120, 16, 8), Vector2i(0, 8))
	img.blit_rect(src, Rect2i(32, 120, 16, 8), Vector2i(16, 8))
	# Continuous staggered stone brick shaft (32x28) from (0,8) and (2,8)
	img.blit_rect(src, Rect2i(0, 128, 16, 12), Vector2i(0, 16))
	img.blit_rect(src, Rect2i(32, 128, 16, 12), Vector2i(16, 16))
	img.blit_rect(src, Rect2i(0, 128, 16, 16), Vector2i(0, 28))
	img.blit_rect(src, Rect2i(32, 128, 16, 16), Vector2i(16, 28))
	_pillar_tex = ImageTexture.create_from_image(img)
	return _pillar_tex

func _apply_prop_config() -> void:
	if not sprite:
		sprite = get_node_or_null("Sprite2D")
	if not collision_shape:
		collision_shape = get_node_or_null("CollisionShape2D")
	if not sprite or not collision_shape:
		return

	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	collision_shape.disabled = false
	var rect := RectangleShape2D.new()

	if creepy_crypt_style:
		_apply_creepy_crypt_prop_config(rect)
		collision_shape.shape = rect
		return

	if fire_zone_style:
		_apply_fire_zone_prop_config(rect)
		collision_shape.shape = rect
		return

	match prop_type:
		PropType.PILLAR:
			# Full-scale 2x2.75 tile monumental stone column matching the 4x TileMap pixel density
			_destructible = false
			sprite.texture = _get_pillar_texture()
			sprite.scale = Vector2(4.0, 4.0)
			sprite.position = Vector2(0, -68)
			rect.size = Vector2(108, 72)
			collision_shape.position = Vector2(0, -16)
		PropType.PILLAR_BROKEN:
			# Tall stacked 3-crate barricade from Objects.png
			_destructible = true
			hp = 75
			sprite.texture = _make_region(OBJECTS_TEX, Rect2(290, 5, 28, 36))
			sprite.scale = Vector2(2.6, 2.6)
			sprite.position = Vector2(0, -40)
			rect.size = Vector2(64, 48)
			collision_shape.position = Vector2(0, -14)
		PropType.SACKS:
			_destructible = false
			sprite.texture = _make_region(OBJECTS_TEX, Rect2(353, 0, 31, 32))
			sprite.scale = Vector2(2.8, 2.8)
			sprite.position = Vector2(0, -34)
			rect.size = Vector2(68, 44)
			collision_shape.position = Vector2(0, -12)
		PropType.CRATE:
			_destructible = true
			hp = 50
			sprite.texture = _make_region(OBJECTS_TEX, Rect2(39, 69, 19, 27))
			sprite.scale = Vector2(2.8, 2.8)
			sprite.position = Vector2(0, -34)
			rect.size = Vector2(46, 38)
			collision_shape.position = Vector2(0, -12)
		PropType.BARREL:
			_destructible = true
			hp = 40
			sprite.texture = _make_region(OBJECTS_TEX, Rect2(80, 64, 32, 24))
			sprite.scale = Vector2(2.6, 2.6)
			sprite.position = Vector2(0, -26)
			rect.size = Vector2(68, 38)
			collision_shape.position = Vector2(0, -12)
		PropType.CRATE_STACK:
			_destructible = true
			hp = 75
			sprite.texture = _make_region(OBJECTS_TEX, Rect2(258, 10, 25, 30))
			sprite.scale = Vector2(2.8, 2.8)
			sprite.position = Vector2(0, -36)
			rect.size = Vector2(62, 46)
			collision_shape.position = Vector2(0, -14)
		PropType.GOLD_PILE:
			_destructible = false
			sprite.texture = _make_region(OBJECTS_TEX, Rect2(192, 0, 32, 16))
			sprite.scale = Vector2(2.5, 2.5)
			sprite.position = Vector2(0, -16)
			rect.size = Vector2(58, 28)
			collision_shape.position = Vector2(0, -10)
		PropType.WALL_SHIELD:
			_destructible = false
			collision_shape.disabled = true
			sprite.texture = _make_region(OBJECTS_TEX, Rect2(352, 64, 16, 16))
			sprite.scale = Vector2(2.6, 2.6)
			sprite.position = Vector2(0, -16)
			rect.size = Vector2(16, 16)
		PropType.WALL_LADDER:
			_destructible = false
			collision_shape.disabled = true
			sprite.texture = _make_region(OBJECTS_TEX, Rect2(96, 12, 16, 36))
			sprite.scale = Vector2(2.3, 2.3)
			sprite.position = Vector2(0, -24)
			rect.size = Vector2(16, 16)
		PropType.LEVER:
			_destructible = false
			sprite.texture = _make_region(DOORS_LEVER_TEX, Rect2(0, 176, 16, 16))
			sprite.scale = Vector2(3.0, 3.0)
			sprite.position = Vector2(0, -16)
			rect.size = Vector2(36, 22)
			collision_shape.position = Vector2(0, -8)
		PropType.IRON_FENCE:
			_destructible = true
			hp = 75
			sprite.texture = _make_region(DOORS_LEVER_TEX, Rect2(8, 7, 16, 14))
			sprite.scale = Vector2(3.2, 3.2)
			sprite.position = Vector2(0, -18)
			rect.size = Vector2(48, 32)
			collision_shape.position = Vector2(0, -10)

	collision_shape.shape = rect

func _apply_fire_zone_prop_config(rect: RectangleShape2D) -> void:
	match prop_type:
		PropType.PILLAR:
			_destructible = false
			sprite.texture = _make_region(FIRE_ZONE_TEX, Rect2(336, 0, 16, 48))
			sprite.scale = Vector2(3.8, 3.8)
			sprite.position = Vector2(0, -82)
			rect.size = Vector2(56, 48)
			collision_shape.position = Vector2(0, -14)
		PropType.PILLAR_BROKEN:
			_destructible = true
			hp = 75
			sprite.texture = _make_region(FIRE_ZONE_TEX, Rect2(192, 80, 32, 32))
			sprite.scale = Vector2(2.8, 2.8)
			sprite.position = Vector2(0, -34)
			rect.size = Vector2(68, 46)
			collision_shape.position = Vector2(0, -14)
		PropType.SACKS:
			_destructible = false
			sprite.texture = _make_region(FIRE_ZONE_TEX, Rect2(144, 80, 16, 32))
			sprite.scale = Vector2(3.0, 3.0)
			sprite.position = Vector2(0, -32)
			rect.size = Vector2(40, 32)
			collision_shape.position = Vector2(0, -10)
		PropType.CRATE:
			_destructible = true
			hp = 50
			sprite.texture = _make_region(FIRE_ZONE_TEX, Rect2(160, 80, 16, 32))
			sprite.scale = Vector2(3.0, 3.0)
			sprite.position = Vector2(0, -32)
			rect.size = Vector2(40, 32)
			collision_shape.position = Vector2(0, -10)
		PropType.BARREL:
			_destructible = true
			hp = 40
			sprite.texture = _make_region(FIRE_ZONE_TEX, Rect2(112, 80, 16, 32))
			sprite.scale = Vector2(3.2, 3.2)
			sprite.position = Vector2(0, -34)
			rect.size = Vector2(44, 34)
			collision_shape.position = Vector2(0, -12)
		PropType.CRATE_STACK:
			_destructible = true
			hp = 75
			sprite.texture = _make_region(FIRE_ZONE_TEX, Rect2(192, 80, 32, 32))
			sprite.scale = Vector2(2.8, 2.8)
			sprite.position = Vector2(0, -34)
			rect.size = Vector2(68, 46)
			collision_shape.position = Vector2(0, -14)
		PropType.GOLD_PILE:
			_destructible = false
			sprite.texture = _make_region(FIRE_ZONE_TEX, Rect2(240, 64, 16, 16))
			sprite.scale = Vector2(3.2, 3.2)
			sprite.position = Vector2(0, -16)
			rect.size = Vector2(40, 24)
			collision_shape.position = Vector2(0, -8)
		PropType.WALL_SHIELD:
			_destructible = false
			collision_shape.disabled = true
			sprite.texture = _make_region(FIRE_ZONE_TEX, Rect2(176, 0, 16, 32))
			sprite.scale = Vector2(3.2, 3.2)
			sprite.position = Vector2(0, -28)
			rect.size = Vector2(16, 16)
		PropType.WALL_LADDER:
			_destructible = false
			collision_shape.disabled = true
			sprite.texture = _make_region(FIRE_ZONE_TEX, Rect2(192, 0, 16, 32))
			sprite.scale = Vector2(3.2, 3.2)
			sprite.position = Vector2(0, -28)
			rect.size = Vector2(16, 16)
		PropType.LEVER:
			_destructible = false
			sprite.texture = _make_region(DOORS_LEVER_TEX, Rect2(0, 176, 16, 16))
			sprite.scale = Vector2(3.0, 3.0)
			sprite.position = Vector2(0, -16)
			rect.size = Vector2(36, 22)
			collision_shape.position = Vector2(0, -8)
		PropType.IRON_FENCE:
			_destructible = false
			sprite.texture = _make_region(FIRE_ZONE_TEX, Rect2(368, 16, 16, 32))
			sprite.scale = Vector2(3.8, 3.2)
			sprite.position = Vector2(0, -40)
			rect.size = Vector2(56, 34)
			collision_shape.position = Vector2(0, -10)

func _apply_creepy_crypt_prop_config(rect: RectangleShape2D) -> void:
	match prop_type:
		PropType.PILLAR:
			_destructible = false
			sprite.texture = _make_region(CREEPY_CRYPT_TEX, Rect2(176, 240, 32, 80))
			sprite.scale = Vector2(2.6, 2.6)
			sprite.position = Vector2(0, -84)
			rect.size = Vector2(68, 46)
			collision_shape.position = Vector2(0, -14)
		PropType.PILLAR_BROKEN:
			_destructible = true
			hp = 75
			sprite.texture = _make_region(CREEPY_CRYPT_TEX, Rect2(112, 272, 32, 32))
			sprite.scale = Vector2(2.6, 2.6)
			sprite.position = Vector2(0, -34)
			rect.size = Vector2(64, 44)
			collision_shape.position = Vector2(0, -12)
		PropType.SACKS:
			_destructible = false
			sprite.texture = _make_region(CREEPY_CRYPT_TEX, Rect2(128, 240, 48, 32))
			sprite.scale = Vector2(2.2, 2.2)
			sprite.position = Vector2(0, -28)
			rect.size = Vector2(88, 42)
			collision_shape.position = Vector2(0, -10)
		PropType.CRATE:
			_destructible = true
			hp = 50
			sprite.texture = _make_region(CREEPY_CRYPT_TEX, Rect2(112, 240, 16, 32))
			sprite.scale = Vector2(2.8, 2.8)
			sprite.position = Vector2(0, -34)
			rect.size = Vector2(40, 32)
			collision_shape.position = Vector2(0, -10)
		PropType.BARREL:
			_destructible = true
			hp = 40
			sprite.texture = _make_region(CREEPY_CRYPT_TEX, Rect2(112, 240, 16, 32))
			sprite.scale = Vector2(2.8, 2.8)
			sprite.position = Vector2(0, -34)
			rect.size = Vector2(40, 32)
			collision_shape.position = Vector2(0, -10)
		PropType.CRATE_STACK:
			_destructible = true
			hp = 75
			sprite.texture = _make_region(CREEPY_CRYPT_TEX, Rect2(112, 272, 32, 32))
			sprite.scale = Vector2(2.6, 2.6)
			sprite.position = Vector2(0, -34)
			rect.size = Vector2(64, 44)
			collision_shape.position = Vector2(0, -12)
		PropType.GOLD_PILE:
			_destructible = false
			sprite.texture = _make_region(CREEPY_CRYPT_TEX, Rect2(144, 272, 32, 48))
			sprite.scale = Vector2(2.2, 2.2)
			sprite.position = Vector2(0, -40)
			rect.size = Vector2(54, 68)
			collision_shape.position = Vector2(0, -14)
		PropType.WALL_SHIELD:
			_destructible = false
			collision_shape.disabled = true
			sprite.texture = _make_region(CREEPY_CRYPT_TEX, Rect2(16, 288, 16, 16))
			sprite.scale = Vector2(3.0, 3.0)
			sprite.position = Vector2(0, -18)
			rect.size = Vector2(16, 16)
		PropType.WALL_LADDER:
			_destructible = false
			collision_shape.disabled = true
			sprite.texture = _make_region(CREEPY_CRYPT_TEX, Rect2(112, 240, 16, 32))
			sprite.scale = Vector2(2.8, 2.8)
			sprite.position = Vector2(0, -34)
			rect.size = Vector2(16, 16)
		PropType.LEVER:
			_destructible = false
			sprite.texture = _make_region(CRYPT_LEVER_TEX, Rect2(0, 0, 16, 16))
			sprite.scale = Vector2(3.2, 3.2)
			sprite.position = Vector2(0, -18)
			rect.size = Vector2(36, 24)
			collision_shape.position = Vector2(0, -8)
		PropType.IRON_FENCE:
			_destructible = false
			sprite.texture = _make_region(CREEPY_CRYPT_TEX, Rect2(272, 288, 48, 32))
			sprite.scale = Vector2(2.4, 2.4)
			sprite.position = Vector2(0, -30)
			rect.size = Vector2(104, 36)
			collision_shape.position = Vector2(0, -10)

func take_damage(amount: int, _knockback = 0) -> void:
	if Engine.is_editor_hint() or not _destructible:
		return
	hp -= amount
	if sprite:
		var tw := create_tween()
		sprite.modulate = Color(1.4, 0.7, 0.5)
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.14)
	if hp <= 0:
		_break_prop()

func _break_prop() -> void:
	_destructible = false
	SFX.play("block_break")
	if collision_shape:
		collision_shape.set_deferred("disabled", true)

	var players := get_tree().get_nodes_in_group("player")
	for p in players:
		if p is Player and p.hearts < p.max_hearts and randf() < 0.22:
			var heart := HEART_SCENE.instantiate() as HeartPickup
			get_parent().call_deferred("add_child", heart)
			heart.set_deferred("global_position", global_position)
			break

	var tw := create_tween()
	tw.parallel().tween_property(self, "scale", Vector2(1.18, 0.7), 0.16)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.16)
	await tw.finished
	queue_free()
