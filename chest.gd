extends StaticBody2D
class_name DungeonChest

## Interactive animated treasure chest using PNG/doors_lever_chest_animation.png.
## Unlocks when its room is cleared and drops a HeartPickup or weapon damage boost.

const CHEST_SHEET := preload("res://PNG/doors_lever_chest_animation.png")
const CRYPT_CHEST_SHEET := preload("res://assets/dungeon/level5to6/Spritesheets/Chest-Sheet.png")
const BOSS_CHEST_CLOSED_TEX := preload("res://assets/dungeon/props/chest_closed.png")
const BOSS_CHEST_OPEN_TEX := preload("res://assets/dungeon/props/chest_open.png")
const HEART_SCENE := preload("res://heart_pickup.tscn")

static var _chest_frames: SpriteFrames = null
static var _crypt_chest_frames: SpriteFrames = null
static var _boss_chest_frames: SpriteFrames = null

signal opened(chest: DungeonChest, reward_text: String)
signal boss_reward_chest_opened(chest: DungeonChest, ability_id: String, reward_level: int)

@export var locked: bool = false
@export var reward_type: String = "auto"  # "auto", "heart", "damage"
@export var creepy_crypt_style: bool = false
@export var boss_reward_ability: String = ""
@export var boss_reward_level: int = 0

var is_open: bool = false
var _player_nearby: Player = null

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var prompt_label: Label = $PromptLabel
@onready var interact_area: Area2D = $InteractArea

func _ready() -> void:
	if sprite:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if boss_reward_ability != "":
			sprite.sprite_frames = _get_boss_chest_frames()
			sprite.position = Vector2(0, -24)
			sprite.scale = Vector2(0.2, 0.2)
			var pop_tw := create_tween()
			pop_tw.tween_property(sprite, "scale", Vector2(1.15, 1.15), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			sprite.sprite_frames = _get_crypt_chest_frames() if creepy_crypt_style else _get_chest_frames()
			if creepy_crypt_style:
				sprite.scale = Vector2(3.6, 3.6)
		sprite.animation = &"open"
		sprite.frame = 0
	if prompt_label:
		prompt_label.visible = false
	if interact_area:
		interact_area.body_entered.connect(_on_body_entered)
		interact_area.body_exited.connect(_on_body_exited)
	_refresh_visual()

static func _get_chest_frames() -> SpriteFrames:
	if _chest_frames != null:
		return _chest_frames
	var sf := SpriteFrames.new()
	sf.add_animation(&"open")
	sf.set_animation_loop(&"open", false)
	sf.set_animation_speed(&"open", 12.0)
	for i in range(5):
		var at := AtlasTexture.new()
		at.atlas = CHEST_SHEET
		at.region = Rect2(i * 32, 128, 32, 32)
		sf.add_frame(&"open", at)
	_chest_frames = sf
	return sf

static func _get_crypt_chest_frames() -> SpriteFrames:
	if _crypt_chest_frames != null:
		return _crypt_chest_frames
	var sf := SpriteFrames.new()
	sf.add_animation(&"open")
	sf.set_animation_loop(&"open", false)
	sf.set_animation_speed(&"open", 12.0)
	for i in range(4):
		var at := AtlasTexture.new()
		at.atlas = CRYPT_CHEST_SHEET
		at.region = Rect2(i * 16, 0, 16, 16)
		sf.add_frame(&"open", at)
	_crypt_chest_frames = sf
	return sf

static func _get_boss_chest_frames() -> SpriteFrames:
	if _boss_chest_frames != null:
		return _boss_chest_frames
	var sf := SpriteFrames.new()
	sf.add_animation(&"open")
	sf.set_animation_loop(&"open", false)
	sf.set_animation_speed(&"open", 8.0)
	sf.add_frame(&"open", BOSS_CHEST_CLOSED_TEX)
	sf.add_frame(&"open", BOSS_CHEST_OPEN_TEX)
	_boss_chest_frames = sf
	return sf

func set_locked(value: bool) -> void:
	locked = value
	_refresh_visual()

func _get_prompt_text() -> String:
	if locked:
		return "Locked (Clear Room)"
	if boss_reward_ability != "":
		return "[E] Claim %s Sword" % boss_reward_ability.capitalize()
	return "[E] Open Chest"

func _refresh_visual() -> void:
	if sprite and not is_open:
		if locked:
			sprite.modulate = Color(0.65, 0.65, 0.78, 1.0)
		elif boss_reward_ability != "":
			sprite.modulate = Color(1.12, 1.04, 0.88, 1.0)
		else:
			sprite.modulate = Color.WHITE
	if prompt_label and _player_nearby and not is_open:
		prompt_label.text = _get_prompt_text()
		prompt_label.visible = true

func _unhandled_input(event: InputEvent) -> void:
	if is_open or locked or not _player_nearby:
		return
	if event.is_action_pressed("interact"):
		open_chest(_player_nearby)

func _on_body_entered(body: Node2D) -> void:
	if not (body is Player):
		return
	_player_nearby = body as Player
	if not is_open and prompt_label:
		prompt_label.text = _get_prompt_text()
		prompt_label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body == _player_nearby:
		_player_nearby = null
		if prompt_label:
			prompt_label.visible = false

func open_chest(opener: Player) -> void:
	if is_open or locked:
		return
	is_open = true
	SFX.play("chest_open")
	if sprite:
		sprite.modulate = Color.WHITE
		sprite.play(&"open")
		var base_sc := Vector2(1.15, 1.15) if boss_reward_ability != "" else (Vector2(3.6, 3.6) if creepy_crypt_style else Vector2(2.5, 2.5))
		var tw := create_tween()
		tw.tween_property(sprite, "scale", Vector2(base_sc.x * 1.08, base_sc.y * 0.88), 0.08)
		tw.tween_property(sprite, "scale", base_sc, 0.14).set_trans(Tween.TRANS_BACK)

	if prompt_label:
		prompt_label.visible = false

	if boss_reward_ability != "":
		boss_reward_chest_opened.emit(self, boss_reward_ability, boss_reward_level)
		opened.emit(self, "%s Sword!" % boss_reward_ability.capitalize())
		return

	var chosen := reward_type
	if chosen == "auto":
		chosen = "heart" if opener.hearts < opener.max_hearts else "damage"

	var reward_msg := ""
	if chosen == "heart":
		var heart := HEART_SCENE.instantiate() as HeartPickup
		var drop_pos := _find_clear_drop_position(opener)
		get_parent().add_child(heart)
		heart.global_position = global_position + Vector2(0, -8)
		var drop_tw := heart.create_tween()
		drop_tw.tween_property(heart, "global_position", drop_pos, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		reward_msg = "Chest: Heart Restored!"
	else:
		opener.attack_damage += 5
		reward_msg = "Chest: Sword Damage +5! (%d)" % opener.attack_damage

	_show_floating_text(reward_msg)
	opened.emit(self, reward_msg)

func _find_clear_drop_position(opener: Player) -> Vector2:
	var space := get_world_2d().direct_space_state
	var fallback := opener.global_position if is_instance_valid(opener) else global_position + Vector2(0, -48)
	if not space:
		return fallback

	var exclude: Array[RID] = [get_rid()]
	if is_instance_valid(opener):
		exclude.append(opener.get_rid())

	var origin := global_position + Vector2(0, -14)
	var offsets := [
		Vector2(0, 50),
		Vector2(0, -54),
		Vector2(54, 0),
		Vector2(-54, 0),
		Vector2(44, 42),
		Vector2(-44, 42),
		Vector2(44, -44),
		Vector2(-44, -44),
		Vector2(0, 74),
		Vector2(0, -76),
	]
	for off in offsets:
		var cand: Vector2 = global_position + off
		var test_pt: Vector2 = cand + Vector2(0, -12)
		var ray := PhysicsRayQueryParameters2D.create(origin, test_pt, 1, exclude)
		if not space.intersect_ray(ray).is_empty():
			continue
		var pt := PhysicsPointQueryParameters2D.new()
		pt.position = test_pt
		pt.collision_mask = 1
		pt.exclude = exclude
		if space.intersect_point(pt, 1).is_empty():
			return cand
	return fallback

func _show_floating_text(msg: String) -> void:
	var lbl := Label.new()
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-90, -76)
	lbl.size = Vector2(180, 24)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	lbl.add_theme_font_size_override("font_size", 14)
	add_child(lbl)
	var tw := create_tween()
	tw.parallel().tween_property(lbl, "position:y", -106.0, 1.1)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 1.1)
	await tw.finished
	lbl.queue_free()
