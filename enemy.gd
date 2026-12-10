@tool
extends CharacterBody2D
class_name Enemy

enum Type {
	RED_HOOD,
	BARBARIAN,
	MOSS_GOLEM,
	YELLOW_FIGHTER,
	EXECUTIONER,
	ARMORED_KNIGHT,
	EYEBAT,
}

const ENEMY_NAMES = [
	"Blood Fiend",
	"Horned Demon",
	"Plague Fiend",
	"Ember Imp",
	"Archdemon",
	"Steel Demon",
	"Eyebat",
]

const BLOOD_SHEETS := {
	"idle": {"tex": preload("res://sprites/enemies_new/blood_monster/Blood Monster_A_Idle.png"), "frames": 6, "fps": 8.0, "loop": true},
	"walk": {"tex": preload("res://sprites/enemies_new/blood_monster/Blood Monster_A_Walk.png"), "frames": 8, "fps": 12.0, "loop": true},
	"attack01": {"tex": preload("res://sprites/enemies_new/blood_monster/Blood Monster_A_Attack01.png"), "frames": 8, "fps": 16.0, "loop": false},
	"attack02": {"tex": preload("res://sprites/enemies_new/blood_monster/Blood Monster_A_Attack02.png"), "frames": 8, "fps": 16.0, "loop": false},
	"hurt": {"tex": preload("res://sprites/enemies_new/blood_monster/Blood Monster_A_Hurt.png"), "frames": 4, "fps": 14.0, "loop": false},
	"death": {"tex": preload("res://sprites/enemies_new/blood_monster/Blood Monster_A_Death.png"), "frames": 4, "fps": 10.0, "loop": false},
}

const DEMON_SHEETS := {
	"idle": {"tex": preload("res://sprites/enemies_new/demon/Demon_A_Idle.png"), "frames": 6, "fps": 8.0, "loop": true},
	"walk": {"tex": preload("res://sprites/enemies_new/demon/Demon_A_Walk.png"), "frames": 8, "fps": 12.0, "loop": true},
	"attack01": {"tex": preload("res://sprites/enemies_new/demon/Demon_A_Attack01.png"), "frames": 7, "fps": 15.0, "loop": false},
	"attack02": {"tex": preload("res://sprites/enemies_new/demon/Demon_A_Attack02.png"), "frames": 7, "fps": 15.0, "loop": false},
	"hurt": {"tex": preload("res://sprites/enemies_new/demon/Demon_A_Hurt.png"), "frames": 4, "fps": 14.0, "loop": false},
	"death": {"tex": preload("res://sprites/enemies_new/demon/Demon_A_Death.png"), "frames": 4, "fps": 10.0, "loop": false},
}

const EYEBAT_SHEETS := {
	"idle": {
		"textures": [
			preload("res://sprites/enemies_free/eyebat/eyebat-move1.png"),
			preload("res://sprites/enemies_free/eyebat/eyebat-move2.png"),
			preload("res://sprites/enemies_free/eyebat/eyebat-move3.png"),
		],
		"fps": 8.0, "loop": true,
	},
	"walk": {
		"textures": [
			preload("res://sprites/enemies_free/eyebat/eyebat-move1.png"),
			preload("res://sprites/enemies_free/eyebat/eyebat-move2.png"),
			preload("res://sprites/enemies_free/eyebat/eyebat-move3.png"),
		],
		"fps": 11.0, "loop": true,
	},
	"attack01": {
		"textures": [
			preload("res://sprites/enemies_free/eyebat/eyebat-atk1.png"),
			preload("res://sprites/enemies_free/eyebat/eyebat-atk2.png"),
			preload("res://sprites/enemies_free/eyebat/eyebat-atk3.png"),
		],
		"fps": 12.0, "loop": false,
	},
	"attack02": {
		"textures": [
			preload("res://sprites/enemies_free/eyebat/eyebat-atk1.png"),
			preload("res://sprites/enemies_free/eyebat/eyebat-atk2.png"),
			preload("res://sprites/enemies_free/eyebat/eyebat-atk3.png"),
		],
		"fps": 12.0, "loop": false,
	},
	"hurt": {
		"textures": [preload("res://sprites/enemies_free/eyebat/eyebat-dead1.png")],
		"fps": 10.0, "loop": false,
	},
	"death": {
		"textures": [
			preload("res://sprites/enemies_free/eyebat/eyebat-dead1.png"),
			preload("res://sprites/enemies_free/eyebat/eyebat-dead2.png"),
			preload("res://sprites/enemies_free/eyebat/eyebat-dead3.png"),
			preload("res://sprites/enemies_free/eyebat/eyebat-dead4.png"),
			preload("res://sprites/enemies_free/eyebat/eyebat-dead5.png"),
			preload("res://sprites/enemies_free/eyebat/eyebat-dead6.png"),
			preload("res://sprites/enemies_free/eyebat/eyebat-dead7.png"),
		],
		"fps": 12.0, "loop": false,
	},
}

const HEART_SCENE := preload("res://heart_pickup.tscn")
const VFX_SCRIPT := preload("res://vfx_flipbook.gd")

const VFX_CONFIGS := {
	Type.RED_HOOD: {
		"tex": preload("res://stylized-vfx-pack-17-effects/fire-bolt-fan-2d/flipbook/fire-bolt-fan-2d_alpha.png"),
		"cols": 6, "rows": 5, "frames": 27, "frame_ms": 34.0,
		"scale": Vector2(0.32, 0.32), "directional": true, "offset": Vector2(180.0, 0.0), "reach": 88.0,
	},
	Type.BARBARIAN: {
		"tex": preload("res://stylized-vfx-pack-17-effects/tornado-burst-2d/flipbook/tornado-burst-2d_alpha.png"),
		"cols": 7, "rows": 6, "frames": 42, "frame_ms": 30.0,
		"scale": Vector2(0.34, 0.34), "directional": false, "offset": Vector2(0.0, -75.0), "reach": 68.0,
	},
	Type.MOSS_GOLEM: {
		"tex": preload("res://stylized-vfx-pack-17-effects/ground-fire-eruption-2d/flipbook/ground-fire-eruption-2d_alpha.png"),
		"cols": 7, "rows": 7, "frames": 47, "frame_ms": 32.0,
		"scale": Vector2(0.35, 0.35), "directional": false, "offset": Vector2(0.0, -90.0), "reach": 76.0,
	},
	Type.YELLOW_FIGHTER: {
		"tex": preload("res://stylized-vfx-pack-17-effects/fireball-2d/flipbook/fireball-2d_alpha.png"),
		"cols": 5, "rows": 5, "frames": 25, "frame_ms": 34.0,
		"scale": Vector2(0.32, 0.32), "directional": true, "offset": Vector2(140.0, 0.0), "reach": 82.0,
	},
	Type.ARMORED_KNIGHT: {
		"tex": preload("res://stylized-vfx-pack-17-effects/sword-wave-slash-2d/flipbook/sword-wave-slash-2d_alpha.png"),
		"cols": 4, "rows": 4, "frames": 14, "frame_ms": 36.0,
		"scale": Vector2(0.34, 0.34), "directional": true, "offset": Vector2(130.0, 0.0), "reach": 84.0,
	},
	Type.EXECUTIONER: {
		"tex": preload("res://stylized-vfx-pack-17-effects/tornado-burst-purple-2d/flipbook/tornado-burst-purple-2d_alpha.png"),
		"cols": 7, "rows": 6, "frames": 42, "frame_ms": 30.0,
		"scale": Vector2(0.46, 0.46), "directional": false, "offset": Vector2(0.0, -85.0), "reach": 92.0,
	},
	Type.EYEBAT: {
		"tex": preload("res://stylized-vfx-pack-17-effects/fireball-2d/flipbook/fireball-2d_alpha.png"),
		"cols": 5, "rows": 5, "frames": 25, "frame_ms": 34.0,
		"scale": Vector2(0.28, 0.28), "directional": true, "offset": Vector2(120.0, 0.0), "reach": 78.0,
	},
}

const VFX_HIT_TEX := preload("res://stylized-vfx-pack-17-effects/sword-slash-hit-2d/flipbook/sword-slash-hit-2d_alpha.png")
const BURN_VFX_TEX := preload("res://stylized-vfx-pack-17-effects/ground-fire-eruption-2d/flipbook/ground-fire-eruption-2d_alpha.png")

static var _species_frames_cache: Dictionary = {}
static var _burn_frames: SpriteFrames = null

signal defeated(enemy: Enemy)
signal boss_defeated(enemy: Enemy)
signal health_changed(enemy: Enemy, current_hp: int, max_hp: int)

@export var enemy_type: Type = Type.RED_HOOD:
	set(value):
		enemy_type = value
		update_visual()

@export var is_boss: bool = false
@export var use_scene_sprite_frames: bool = false
@export var custom_display_name: String = ""
@export var max_health: int = 100
@export var move_speed: float = 115.0
@export var acceleration: float = 900.0
@export var stop_distance: float = 42.0

var health: int = 100
var is_aggroed: bool = false
var is_dead: bool = false
var knockback_timer: float = 0.0
var knockback_resistance: float = 1.0
var _knockback_immunity_timer: float = 0.0
var target: Node2D = null
var stage_level: int = 1

var _attack_cooldown: float = 1.2
var _attack_cooldown_multiplier: float = 1.0
var _windup_timer: float = 0.0
var _strike_timer: float = 0.0
var _hurt_anim_timer: float = 0.0
var _strike_dir: Vector2 = Vector2.RIGHT
var _strike_hit_done: bool = false
var _active_vfx: VfxFlipbook = null
var _attack_anim_name: StringName = &"attack01"
var _base_tint: Color = Color.WHITE
var _slow_timer: float = 0.0
var _slow_multiplier: float = 1.0
var _burn_timer: float = 0.0
var _burn_tick_timer: float = 0.0
var _burn_tick_damage: int = 8
var _burn_tick_interval: float = 0.6
var _chill_particles: CPUParticles2D = null
var _burn_vfx: AnimatedSprite2D = null

var _spawn_anchor: Vector2 = Vector2.ZERO
var _patrol_target: Vector2 = Vector2.ZERO
var _patrol_wait: float = 0.0
var _strafe_sign: float = 1.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var label: Label = $Label
@onready var hp_bar: ProgressBar = $HPBar
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_spawn_anchor = position
	_patrol_target = position
	_patrol_wait = randf_range(0.3, 1.4)
	_strafe_sign = -1.0 if randf() < 0.5 else 1.0
	if not Engine.is_editor_hint():
		_apply_type_stats()
	health = max_health
	update_visual()
	update_label()

static func _get_species_frames(species_key: String) -> SpriteFrames:
	if _species_frames_cache.has(species_key):
		return _species_frames_cache[species_key]

	var sheet_map: Dictionary = BLOOD_SHEETS
	match species_key:
		"demon":
			sheet_map = DEMON_SHEETS
		"eyebat":
			sheet_map = EYEBAT_SHEETS

	var sf := SpriteFrames.new()
	for anim_name in sheet_map.keys():
		var cfg: Dictionary = sheet_map[anim_name]
		sf.add_animation(anim_name)
		sf.set_animation_loop(anim_name, bool(cfg["loop"]))
		sf.set_animation_speed(anim_name, float(cfg["fps"]))
		if cfg.has("textures"):
			for tex in cfg["textures"]:
				sf.add_frame(anim_name, tex)
		else:
			var tex: Texture2D = cfg["tex"]
			var count: int = int(cfg["frames"])
			for i in range(count):
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(i * 100, 0, 100, 100)
				sf.add_frame(anim_name, at)

	_species_frames_cache[species_key] = sf
	return sf

func _get_species_key() -> String:
	match enemy_type:
		Type.EYEBAT:
			return "eyebat"
		Type.BARBARIAN, Type.YELLOW_FIGHTER, Type.ARMORED_KNIGHT, Type.EXECUTIONER:
			return "demon"
		_:
			return "blood"

func _apply_type_stats() -> void:
	_base_tint = Color.WHITE
	_attack_anim_name = &"attack01"
	var base_scale := 3.2
	var y_offset_factor := -10.0

	match enemy_type:
		Type.RED_HOOD:
			max_health = 75
			move_speed = 148.0
			stop_distance = 44.0
			knockback_resistance = 1.15
		Type.BARBARIAN:
			max_health = 125
			move_speed = 128.0
			stop_distance = 46.0
			knockback_resistance = 0.9
		Type.MOSS_GOLEM:
			max_health = 175
			move_speed = 86.0
			stop_distance = 48.0
			knockback_resistance = 0.5
			base_scale = 3.65
			_base_tint = Color(0.62, 0.96, 0.56)
			_attack_anim_name = &"attack02"
		Type.YELLOW_FIGHTER:
			max_health = 90
			move_speed = 158.0
			stop_distance = 42.0
			knockback_resistance = 1.05
			_base_tint = Color(1.18, 0.90, 0.44)
			_attack_anim_name = &"attack02"
		Type.EXECUTIONER:
			max_health = 300 if is_boss else 150
			move_speed = 120.0 if is_boss else 114.0
			stop_distance = 54.0 if is_boss else 46.0
			knockback_resistance = 0.38 if is_boss else 0.7
			_base_tint = Color(0.92, 0.62, 1.12)
		Type.ARMORED_KNIGHT:
			max_health = 150
			move_speed = 100.0
			stop_distance = 46.0
			knockback_resistance = 0.65
			base_scale = 3.45
			_base_tint = Color(0.68, 0.80, 1.10)
		Type.EYEBAT:
			max_health = 300 if is_boss else 85
			move_speed = 132.0 if is_boss else 166.0
			stop_distance = 56.0 if is_boss else 40.0
			knockback_resistance = 0.38 if is_boss else 1.2
			base_scale = 2.65
			y_offset_factor = -12.0 if is_boss else -11.0
			_base_tint = Color(1.22, 0.70, 0.98) if is_boss else Color(1.05, 0.95, 1.15)
	var health_multiplier := 1.0
	var speed_multiplier := 1.0
	_attack_cooldown_multiplier = 1.0
	match clampi(stage_level, 1, 6):
		2:
			health_multiplier = 1.35
			speed_multiplier = 1.12
			_attack_cooldown_multiplier = 0.82
		3:
			health_multiplier = 1.75
			speed_multiplier = 1.22
			_attack_cooldown_multiplier = 0.72
		4:
			health_multiplier = 2.20
			speed_multiplier = 1.32
			_attack_cooldown_multiplier = 0.62
		5:
			health_multiplier = 2.70
			speed_multiplier = 1.40
			_attack_cooldown_multiplier = 0.55
		6:
			health_multiplier = 3.25
			speed_multiplier = 1.48
			_attack_cooldown_multiplier = 0.48
	max_health = roundi(max_health * health_multiplier)
	move_speed *= speed_multiplier

	if use_scene_sprite_frames:
		_base_tint = Color.WHITE
		if is_boss and label:
			label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35))
		if sprite:
			sprite.modulate = _base_tint
	else:
		if is_boss:
			base_scale = 5.0 if enemy_type == Type.EYEBAT else 4.4
			if label:
				label.position.y = -146.0 if enemy_type == Type.EYEBAT else -118.0
				label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35))
			if hp_bar:
				hp_bar.offset_left = -46.0 if enemy_type == Type.EYEBAT else -42.0
				hp_bar.offset_right = 46.0 if enemy_type == Type.EYEBAT else 42.0
				hp_bar.offset_top = -126.0 if enemy_type == Type.EYEBAT else -99.0
				hp_bar.offset_bottom = -116.0 if enemy_type == Type.EYEBAT else -89.0

		if sprite:
			sprite.scale = Vector2(base_scale, base_scale)
			sprite.position = Vector2(0, y_offset_factor * base_scale)
			sprite.modulate = _base_tint

func update_visual() -> void:
	if not sprite:
		sprite = get_node_or_null("AnimatedSprite2D")
	if not label:
		label = get_node_or_null("Label")

	if sprite:
		if not use_scene_sprite_frames:
			sprite.sprite_frames = _get_species_frames(_get_species_key())
		sprite.play("idle")

	update_label()

func update_label() -> void:
	if not label:
		label = get_node_or_null("Label")
	if not hp_bar:
		hp_bar = get_node_or_null("HPBar")
	var type_idx := clampi(int(enemy_type), 0, ENEMY_NAMES.size() - 1)
	if label:
		var prefix := "BOSS: " if is_boss else ""
		var display_name: String = custom_display_name if not custom_display_name.is_empty() else ENEMY_NAMES[type_idx]
		label.text = "%s%s" % [prefix, display_name]
	if hp_bar:
		hp_bar.max_value = max_health
		hp_bar.value = health

func set_aggro(player_node: Node2D) -> void:
	if is_dead:
		return
	target = player_node
	is_aggroed = true
	_attack_cooldown = randf_range(0.5, 1.3) * _attack_cooldown_multiplier

func take_damage(amount: int, knockback_dir = 1, is_dot: bool = false) -> void:
	if Engine.is_editor_hint() or is_dead:
		return

	health = max(0, health - amount)
	update_label()
	health_changed.emit(self, health, max_health)

	if not is_boss and not is_dot:
		_windup_timer = 0.0
		_strike_timer = 0.0
		queue_redraw()
		if is_instance_valid(_active_vfx):
			_active_vfx.queue_free()
			_active_vfx = null

	var has_knockback := not is_dot and _knockback_immunity_timer <= 0.0
	var kdir := Vector2.ZERO
	if has_knockback:
		if knockback_dir is Vector2:
			if knockback_dir == Vector2.ZERO:
				has_knockback = false
			else:
				kdir = knockback_dir.normalized()
		elif float(knockback_dir) == 0.0:
			has_knockback = false
		else:
			kdir = Vector2(float(knockback_dir), 0.0)

	if has_knockback:
		knockback_timer = 0.16
		_knockback_immunity_timer = 1.0
		velocity = kdir * (225.0 * knockback_resistance)

	if not is_dot:
		_hurt_anim_timer = 0.25

	_spawn_damage_number(amount, is_dot)

	if sprite:
		if health > 0 and not is_dot:
			SFX.play("enemy_hit")
			sprite.play("hurt")
		var tween = create_tween()
		sprite.modulate = Color(1.4, 0.55, 0.2) if is_dot else Color(1.6, 0.35, 0.35)
		tween.tween_property(sprite, "modulate", _get_effective_tint(), 0.2)

	if health <= 0:
		is_dead = true
		is_aggroed = false
		_slow_timer = 0.0
		_slow_multiplier = 1.0
		_burn_timer = 0.0
		_clear_chill_vfx()
		_clear_burn_vfx()
		SFX.play("enemy_defeat")
		if collision_shape:
			collision_shape.set_deferred("disabled", true)
		if hp_bar:
			hp_bar.visible = false
		if label:
			label.text = "DEFEATED!"
		_maybe_drop_heart()
		if is_boss:
			boss_defeated.emit(self)
		defeated.emit(self)
		if sprite:
			sprite.play("death")
			await get_tree().create_timer(0.45).timeout
		var fade = create_tween()
		fade.tween_property(self, "modulate:a", 0.0, 0.3)
		await fade.finished
		queue_free()

func _spawn_damage_number(amount: int, is_dot: bool = false) -> void:
	var dmg := Label.new()
	dmg.text = "-%d" % amount
	dmg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dmg.position = Vector2(-24, -104)
	dmg.size = Vector2(48, 22)
	var col := Color(1.0, 0.42, 0.16) if is_dot else Color(1.0, 0.86, 0.35)
	dmg.add_theme_color_override("font_color", col)
	dmg.add_theme_font_size_override("font_size", 15)
	add_child(dmg)
	var tw := create_tween()
	tw.parallel().tween_property(dmg, "position:y", -128.0, 0.45)
	tw.parallel().tween_property(dmg, "modulate:a", 0.0, 0.45)
	await tw.finished
	if is_instance_valid(dmg):
		dmg.queue_free()

func _maybe_drop_heart() -> void:
	if is_boss:
		return
	for p in get_tree().get_nodes_in_group("player"):
		if p is Player and p.hearts < p.max_hearts and randf() < 0.22:
			var heart := HEART_SCENE.instantiate() as HeartPickup
			get_parent().call_deferred("add_child", heart)
			heart.set_deferred("global_position", global_position)
			break

func apply_slow(speed_multiplier: float = 0.5, duration: float = 2.5) -> void:
	if Engine.is_editor_hint() or is_dead:
		return
	_slow_multiplier = minf(_slow_multiplier, clampf(speed_multiplier, 0.1, 1.0)) if _slow_timer > 0.0 else clampf(speed_multiplier, 0.1, 1.0)
	_slow_timer = maxf(_slow_timer, duration)
	_ensure_chill_vfx()
	if sprite:
		sprite.modulate = _get_effective_tint()

func apply_burn(tick_damage: int = 8, duration: float = 3.0, tick_interval: float = 0.6) -> void:
	if Engine.is_editor_hint() or is_dead:
		return
	_burn_tick_damage = maxi(_burn_tick_damage, tick_damage) if _burn_timer > 0.0 else tick_damage
	_burn_tick_interval = maxf(0.2, tick_interval)
	if _burn_timer <= 0.0:
		_burn_tick_timer = _burn_tick_interval
	_burn_timer = maxf(_burn_timer, duration)
	_ensure_burn_vfx()
	if sprite:
		sprite.modulate = _get_effective_tint()

func _ensure_chill_vfx() -> void:
	if is_instance_valid(_chill_particles):
		_chill_particles.emitting = true
		return
	var cp := CPUParticles2D.new()
	cp.z_index = 2
	cp.position = Vector2(0, -28)
	cp.amount = 14
	cp.lifetime = 0.75
	cp.emitting = true
	cp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	cp.emission_rect_extents = Vector2(22, 24)
	cp.direction = Vector2(0, 1)
	cp.spread = 180.0
	cp.gravity = Vector2(0, 18)
	cp.initial_velocity_min = 6.0
	cp.initial_velocity_max = 18.0
	cp.scale_amount_min = 3.0
	cp.scale_amount_max = 5.5
	cp.color = Color(0.55, 0.92, 1.0, 0.9)
	add_child(cp)
	_chill_particles = cp

func _clear_chill_vfx() -> void:
	if is_instance_valid(_chill_particles):
		_chill_particles.emitting = false
		_chill_particles.queue_free()
	_chill_particles = null

static func _get_burn_frames() -> SpriteFrames:
	if _burn_frames != null:
		return _burn_frames
	var sf := SpriteFrames.new()
	sf.add_animation(&"burn")
	sf.set_animation_loop(&"burn", true)
	sf.set_animation_speed(&"burn", 26.0)
	var tex_size := BURN_VFX_TEX.get_size()
	var fw := tex_size.x / 7.0
	var fh := tex_size.y / 7.0
	for idx in range(47):
		var col := idx % 7
		var row: int = floori(float(idx) / 7.0)
		var at := AtlasTexture.new()
		at.atlas = BURN_VFX_TEX
		at.region = Rect2(col * fw, row * fh, fw, fh)
		sf.add_frame(&"burn", at)
	_burn_frames = sf
	return sf

func _ensure_burn_vfx() -> void:
	if is_instance_valid(_burn_vfx):
		if not _burn_vfx.is_playing():
			_burn_vfx.play(&"burn")
		return
	var fx := AnimatedSprite2D.new()
	fx.z_index = 2
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fx.sprite_frames = _get_burn_frames()
	fx.position = Vector2(0, -22)
	var sc := 0.24 if is_boss else 0.18
	fx.scale = Vector2(sc, sc)
	fx.modulate = Color(1.15, 0.85, 0.65, 0.88)
	add_child(fx)
	fx.play(&"burn")
	_burn_vfx = fx

func _clear_burn_vfx() -> void:
	if is_instance_valid(_burn_vfx):
		_burn_vfx.queue_free()
	_burn_vfx = null

func _get_effective_move_speed() -> float:
	return move_speed * (_slow_multiplier if _slow_timer > 0.0 else 1.0)

func _get_effective_tint() -> Color:
	if _slow_timer > 0.0 and _burn_timer > 0.0:
		return _base_tint.lerp(Color(0.85, 0.7, 0.85), 0.6)
	if _slow_timer > 0.0:
		return Color(0.35, 0.85, 1.35)
	if _burn_timer > 0.0:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.015)
		return Color(1.25, 0.50 + 0.16 * pulse, 0.22)
	return _base_tint

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if _hurt_anim_timer > 0.0:
		_hurt_anim_timer = max(0.0, _hurt_anim_timer - delta)

	if _slow_timer > 0.0:
		_slow_timer = max(0.0, _slow_timer - delta)
		if _slow_timer <= 0.0:
			_slow_multiplier = 1.0
			_clear_chill_vfx()
			if sprite and not is_dead:
				sprite.modulate = _get_effective_tint()

	if _burn_timer > 0.0 and not is_dead:
		_burn_timer = max(0.0, _burn_timer - delta)
		if sprite and _hurt_anim_timer <= 0.0:
			sprite.modulate = _get_effective_tint()
		_burn_tick_timer -= delta
		if _burn_tick_timer <= 0.0:
			_burn_tick_timer += _burn_tick_interval
			take_damage(_burn_tick_damage, Vector2.ZERO, true)
			if is_dead:
				return
		if _burn_timer <= 0.0:
			_clear_burn_vfx()
			if sprite and not is_dead:
				sprite.modulate = _get_effective_tint()

	if is_dead:
		velocity = velocity.move_toward(Vector2.ZERO, 700.0 * delta)
		move_and_slide()
		return

	if _knockback_immunity_timer > 0.0:
		_knockback_immunity_timer = maxf(0.0, _knockback_immunity_timer - delta)

	if knockback_timer > 0.0:
		knockback_timer -= delta
		velocity = velocity.move_toward(Vector2.ZERO, 750.0 * delta)
		move_and_slide()
		return

	if is_aggroed and is_instance_valid(target):
		_process_combat_ai(delta)
	else:
		_process_patrol_ai(delta)

	move_and_slide()
	_update_animations()

func _process_patrol_ai(delta: float) -> void:
	var to_patrol := _patrol_target - position
	if to_patrol.length() < 8.0:
		velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
		_patrol_wait -= delta
		if _patrol_wait <= 0.0:
			_pick_next_patrol_point()
	else:
		var dir := to_patrol.normalized()
		var patrol_speed := _get_effective_move_speed() * 0.42
		velocity = velocity.move_toward(dir * patrol_speed, acceleration * 0.6 * delta)
		if sprite and abs(dir.x) > 0.05:
			sprite.flip_h = (dir.x < 0)
		if is_on_wall():
			_pick_next_patrol_point()

func _pick_next_patrol_point() -> void:
	_patrol_wait = randf_range(0.8, 2.0)
	var offset := Vector2(randf_range(-68.0, 68.0), randf_range(-52.0, 52.0))
	var candidate := _spawn_anchor + offset
	var space := get_world_2d().direct_space_state
	if space:
		var origin := global_position + Vector2(0, -14)
		var dest := global_position + (candidate - position) + Vector2(0, -14)
		var q := PhysicsRayQueryParameters2D.create(origin, dest, 1, [get_rid()])
		if not space.intersect_ray(q).is_empty():
			_patrol_target = _spawn_anchor
			return
	_patrol_target = candidate

func _process_combat_ai(delta: float) -> void:
	var to_target := target.global_position - global_position
	var dist := to_target.length()
	var dir_to_target := to_target.normalized() if dist > 0.1 else Vector2.RIGHT
	var attack_trigger_dist := 220.0 if _is_charger() else 84.0

	if _windup_timer > 0.0:
		_windup_timer -= delta
		velocity = velocity.move_toward(-_strike_dir * 35.0, 900.0 * delta)
		queue_redraw()
		if _windup_timer <= 0.0:
			_strike_timer = 0.22 if _is_charger() else 0.16
			_strike_hit_done = false
			_active_vfx = null
			queue_redraw()
			_spawn_attack_vfx()
			if sprite:
				sprite.modulate = _get_effective_tint()
				sprite.flip_h = (_strike_dir.x < 0)
				sprite.play(_pick_attack_animation())
		return

	if _strike_timer > 0.0:
		_strike_timer -= delta
		var burst_speed := _get_effective_move_speed() * (2.7 if is_boss else (2.35 if _is_charger() else 1.85))
		velocity = _strike_dir * burst_speed
		if not _strike_hit_done and is_aggroed and is_instance_valid(target) and not target.get("is_dead"):
			var cfg: Dictionary = VFX_CONFIGS.get(enemy_type, {})
			var reach: float = float(cfg.get("reach", 64.0))
			if is_boss:
				reach = maxf(reach, 92.0)
			if dist <= reach and _has_line_of_sight(target.global_position) and target.has_method("take_player_damage"):
				target.take_player_damage(1, _strike_dir)
				_spawn_hit_vfx(target.global_position + Vector2(0, -24))
				_strike_hit_done = true
		return

	_attack_cooldown = max(0.0, _attack_cooldown - delta)
	if _attack_cooldown <= 0.0 and dist <= attack_trigger_dist:
		_windup_timer = 0.45 if is_boss else 0.38
		_strike_dir = dir_to_target
		_attack_cooldown = (1.65 if is_boss else (2.1 if _is_charger() else 1.35)) * _attack_cooldown_multiplier
		if sprite:
			sprite.flip_h = (_strike_dir.x < 0)
			if sprite.animation != &"idle":
				sprite.play(&"idle")
		queue_redraw()
		return

	var cur_speed := _get_effective_move_speed()
	if dist > stop_distance:
		var desired_dir := _steer_around_obstacles(dir_to_target)
		desired_dir = (desired_dir + _get_separation_force() * 0.55).normalized()
		velocity = velocity.move_toward(desired_dir * cur_speed, acceleration * delta)
		if sprite and abs(desired_dir.x) > 0.05:
			sprite.flip_h = (desired_dir.x < 0)
	else:
		var tangent := Vector2(-dir_to_target.y, dir_to_target.x) * _strafe_sign
		var strafe_dir := (tangent + _get_separation_force() * 0.6).normalized()
		velocity = velocity.move_toward(strafe_dir * (cur_speed * 0.55), acceleration * delta)
		if sprite and abs(dir_to_target.x) > 0.05:
			sprite.flip_h = (dir_to_target.x < 0)

func _draw() -> void:
	if _windup_timer <= 0.0 or is_dead:
		return
	var start := Vector2(0.0, -16.0)
	var traj_len := 220.0 if (is_boss or _is_charger()) else 96.0
	var half_w := 24.0 if is_boss else 16.0
	var flash := 0.25 + 0.75 * absf(sin(Time.get_ticks_msec() * 0.028))
	draw_set_transform(start, _strike_dir.angle(), Vector2.ONE)
	var rect := Rect2(0.0, -half_w, traj_len, half_w * 2.0)
	draw_rect(rect, Color(1.0, 0.12, 0.12, 0.35 * flash), true)
	draw_rect(rect, Color(1.0, 0.3, 0.3, 0.9 * flash), false, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _pick_attack_animation() -> StringName:
	if sprite and sprite.sprite_frames:
		var custom_attacks: Array[StringName] = []
		for anim_name in [&"attack_1", &"attack_2", &"attack_3", &"attack_4", &"attack_5"]:
			if sprite.sprite_frames.has_animation(anim_name):
				custom_attacks.append(anim_name)
		if not custom_attacks.is_empty():
			return custom_attacks[randi() % custom_attacks.size()]
	if is_boss:
		return &"attack01" if randf() < 0.5 else &"attack02"
	return _attack_anim_name

func _is_charger() -> bool:
	return is_boss or enemy_type == Type.BARBARIAN or enemy_type == Type.YELLOW_FIGHTER or enemy_type == Type.EYEBAT

func _update_animations() -> void:
	if not sprite or is_dead or _hurt_anim_timer > 0.0:
		return
	if _windup_timer > 0.0 or _strike_timer > 0.0:
		return
	if velocity.length() > 12.0:
		if sprite.animation != &"walk":
			sprite.play(&"walk")
	else:
		if sprite.animation != &"idle":
			sprite.play(&"idle")

func _spawn_attack_vfx() -> void:
	var cfg: Dictionary = VFX_CONFIGS.get(enemy_type, {})
	if cfg.is_empty() or not get_parent():
		return
	var vfx: VfxFlipbook = VFX_SCRIPT.new()
	var tex: Texture2D = cfg["tex"]
	var is_dir: bool = bool(cfg["directional"])
	var sc: Vector2 = cfg["scale"]
	if is_boss and enemy_type != Type.EXECUTIONER:
		sc *= 1.35
	var rot: float = _strike_dir.angle() if is_dir else 0.0
	var spawn_pos: Vector2 = global_position + Vector2(0, -18)
	if not is_dir:
		spawn_pos = global_position + _strike_dir * 42.0
	vfx.setup(tex, int(cfg["cols"]), int(cfg["rows"]), int(cfg["frames"]), float(cfg["frame_ms"]), sc, rot, cfg["offset"])
	vfx.global_position = spawn_pos
	get_parent().add_child(vfx)
	_active_vfx = vfx
	SFX.play("sword_swing")

func _spawn_hit_vfx(hit_pos: Vector2) -> void:
	if not get_parent():
		return
	var vfx: VfxFlipbook = VFX_SCRIPT.new()
	vfx.setup(VFX_HIT_TEX, 3, 3, 9, 36.0, Vector2(0.24, 0.24), _strike_dir.angle(), Vector2.ZERO)
	vfx.global_position = hit_pos
	get_parent().add_child(vfx)

func _has_line_of_sight(dest_pos: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	if not space:
		return true
	var origin := global_position + Vector2(0, -14)
	var dest := dest_pos + Vector2(0, -14)
	var exclude := [get_rid()]
	if target is CollisionObject2D:
		exclude.append(target.get_rid())
	var q := PhysicsRayQueryParameters2D.create(origin, dest, 1, exclude)
	return space.intersect_ray(q).is_empty()

func _steer_around_obstacles(desired_dir: Vector2) -> Vector2:
	var space := get_world_2d().direct_space_state
	if not space:
		return desired_dir

	var origin := global_position + Vector2(0, -14)
	var look_ahead := 46.0
	var query := PhysicsRayQueryParameters2D.create(origin, origin + desired_dir * look_ahead, 1, [get_rid()])
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return desired_dir

	for angle_deg in [35.0, -35.0, 65.0, -65.0]:
		var cand := desired_dir.rotated(deg_to_rad(angle_deg))
		var q2 := PhysicsRayQueryParameters2D.create(origin, origin + cand * look_ahead, 1, [get_rid()])
		if space.intersect_ray(q2).is_empty():
			return cand
	return desired_dir

func _get_separation_force() -> Vector2:
	var push := Vector2.ZERO
	for node in get_tree().get_nodes_in_group("enemy"):
		if node == self or not is_instance_valid(node) or node.get("is_dead"):
			continue
		var diff: Vector2 = global_position - node.global_position
		var d := diff.length()
		if d > 0.1 and d < 42.0:
			push += diff.normalized() * ((42.0 - d) / 42.0)
	return push
