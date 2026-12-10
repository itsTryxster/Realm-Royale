@tool
extends Enemy
class_name BossDemonSlime

## Final Boss for Level 7: starts in Slime Idle form, transforms into the Demon
## when the player enters, uses Cleave Slash, Leap Slam, Acid Volley, Dash-Hop,
## Meteor Barrage, and Enrage <50% HP, and plays the full 22-frame Demon Death.

const ENEMY_BASE_SCENE := preload("res://enemy.tscn")
const DEMON_SLIME_SHEET := preload("res://boss demon slime final boss/boss_demon_slime_FREE_v1.0/spritesheets/demon_slime_FREE_v1.0_288x160_spritesheet.png")
const ERUPT_VFX_TEX := preload("res://stylized-vfx-pack-17-effects/ground-fire-eruption-2d/flipbook/ground-fire-eruption-2d_alpha.png")
const ROAR_VFX_TEX := preload("res://stylized-vfx-pack-17-effects/tornado-burst-purple-2d/flipbook/tornado-burst-purple-2d_alpha.png")
const CLEAVE_VFX_TEX := preload("res://stylized-vfx-pack-17-effects/sword-wave-slash-2d/flipbook/sword-wave-slash-2d_alpha.png")

static var _demon_slime_frames: SpriteFrames = null

enum BossState {
	SLIME_IDLE,
	TRANSFORM,
	IDLE_FEINT,
	CLEAVE_SLASH,
	DASH_HOP,
	LEAP_WINDUP,
	LEAP_AIRBORNE,
	ACID_VOLLEY,
	METEOR_BARRAGE,
	ENRAGE_ROAR,
	SUMMON_SLIMES,
}

@export var defense: float = 0.35

var room_bounds: Rect2 = Rect2()

var _state: BossState = BossState.SLIME_IDLE
var _transformed: bool = false
var _sight_delay: float = 0.45
var _screen_notifier: VisibleOnScreenNotifier2D = null
var _state_timer: float = 0.0
var _enraged: bool = false
var _cleave_cooldown: float = 1.4
var _cleave_hit_done: bool = false
var _leap_cooldown: float = 2.6
var _volley_cooldown: float = 1.8
var _dash_cooldown: float = 1.8
var _meteor_cooldown: float = 5.5
var _summon_cooldown: float = 8.0
var _feint_timer: float = 1.4

var _leap_start: Vector2 = Vector2.ZERO
var _leap_target: Vector2 = Vector2.ZERO
var _leap_duration: float = 0.42
var _leap_radius: float = 116.0
var _dash_dir: Vector2 = Vector2.RIGHT
var _cleave_dir: Vector2 = Vector2.LEFT
var _chain_slam_after_dash: bool = false
var _hit_streak: int = 0
var _hit_reset_timer: float = 0.0
var _base_sprite_y: float = -176.0
var _base_sprite_scale: Vector2 = Vector2(2.2, 2.2)
var _death_cleanup_done: bool = false

func _apply_type_stats() -> void:
	enemy_type = Type.RED_HOOD
	is_boss = true
	use_scene_sprite_frames = true
	custom_display_name = "Demon Slime"
	max_health = 2400
	move_speed = 155.0
	stop_distance = 125.0
	knockback_resistance = 0.12
	defense = 0.35
	_base_tint = Color.WHITE
	_base_sprite_scale = Vector2(2.2, 2.2)
	_base_sprite_y = -176.0

	if sprite:
		sprite.sprite_frames = _get_demon_slime_frames()
		sprite.scale = Vector2(3.2, 3.2)
		sprite.position = Vector2(0.0, -32.0)
		sprite.modulate = Color(0.95, 0.48, 0.72)
		sprite.play(&"slime_idle")
	if label:
		label.position.y = -212.0
		label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.28))
	if hp_bar:
		hp_bar.offset_left = -54.0
		hp_bar.offset_right = 54.0
		hp_bar.offset_top = -192.0
		hp_bar.offset_bottom = -180.0

	_screen_notifier = VisibleOnScreenNotifier2D.new()
	_screen_notifier.rect = Rect2(-24, -40, 48, 48)
	add_child(_screen_notifier)

static func _get_demon_slime_frames() -> SpriteFrames:
	if _demon_slime_frames != null:
		return _demon_slime_frames
	var sf := SpriteFrames.new()

	# Slime idle before transformation (from Blood Monster idle sheet)
	var slime_cfg: Dictionary = BLOOD_SHEETS["idle"]
	sf.add_animation(&"slime_idle")
	sf.set_animation_loop(&"slime_idle", true)
	sf.set_animation_speed(&"slime_idle", float(slime_cfg["fps"]))
	var slime_tex: Texture2D = slime_cfg["tex"]
	for i in range(int(slime_cfg["frames"])):
		var at := AtlasTexture.new()
		at.atlas = slime_tex
		at.region = Rect2(i * 100, 0, 100, 100)
		sf.add_frame(&"slime_idle", at)

	# Reverse death animation for Slime -> Demon transformation
	sf.add_animation(&"transform")
	sf.set_animation_loop(&"transform", false)
	sf.set_animation_speed(&"transform", 14.5)
	for col in range(21, -1, -1):
		var at := AtlasTexture.new()
		at.atlas = DEMON_SLIME_SHEET
		at.region = Rect2(col * 288, 4 * 160, 288, 160)
		sf.add_frame(&"transform", at)

	var anims := [
		{"name": &"idle", "row": 0, "frames": 6, "fps": 8.0, "loop": true},
		{"name": &"walk", "row": 1, "frames": 12, "fps": 12.0, "loop": true},
		{"name": &"attack01", "row": 2, "frames": 15, "fps": 16.0, "loop": false},
		{"name": &"attack02", "row": 2, "frames": 15, "fps": 16.0, "loop": false},
		{"name": &"hurt", "row": 3, "frames": 5, "fps": 14.0, "loop": false},
		{"name": &"death", "row": 4, "frames": 22, "fps": 12.0, "loop": false},
	]
	for cfg in anims:
		var anim_name: StringName = cfg["name"]
		sf.add_animation(anim_name)
		sf.set_animation_loop(anim_name, bool(cfg["loop"]))
		sf.set_animation_speed(anim_name, float(cfg["fps"]))
		var row: int = int(cfg["row"])
		for col in range(int(cfg["frames"])):
			var at := AtlasTexture.new()
			at.atlas = DEMON_SLIME_SHEET
			at.region = Rect2(col * 288, row * 160, 288, 160)
			sf.add_frame(anim_name, at)
	_demon_slime_frames = sf
	return sf

func update_visual() -> void:
	if not sprite:
		sprite = get_node_or_null("AnimatedSprite2D")
	if sprite:
		sprite.sprite_frames = _get_demon_slime_frames()
		sprite.play(&"idle" if _transformed else &"slime_idle")
	update_label()

func set_aggro(player_node: Node2D) -> void:
	super.set_aggro(player_node)

func _begin_transform() -> void:
	_transformed = true
	_state = BossState.TRANSFORM
	_state_timer = 1.52
	if sprite:
		sprite.scale = _base_sprite_scale
		sprite.position = Vector2(0.0, _base_sprite_y)
		sprite.modulate = Color(1.3, 0.7, 0.9)
		sprite.play(&"transform")
	_spawn_vfx(ROAR_VFX_TEX, 7, 6, 42, global_position + Vector2(0, -24), Color(1.0, 0.35, 0.45), 0.55)
	SFX.play("explosion_small")
	if is_instance_valid(target) and target.has_method("_trigger_shake"):
		target._trigger_shake(7.0, 0.35)

func take_damage(amount: int, knockback_dir = 1, is_dot: bool = false) -> void:
	if Engine.is_editor_hint() or is_dead:
		return
	var mitigated := maxi(1, roundi(float(amount) * (1.0 - defense)))
	if not _transformed:
		_begin_transform()

	# Handle lethal hit ourselves so the full 22-frame Demon Death animation plays
	if health - mitigated <= 0:
		_handle_demon_death()
		return

	_hit_streak += 1
	_hit_reset_timer = 1.6
	super.take_damage(mitigated, knockback_dir, is_dot)

	if not _enraged and health > 0 and health <= int(max_health * 0.5):
		_trigger_enrage()

func _handle_demon_death() -> void:
	if _death_cleanup_done:
		return
	_death_cleanup_done = true
	health = 0
	is_dead = true
	is_aggroed = false
	update_label()
	health_changed.emit(self, 0, max_health)
	_clear_hazards_and_minions()
	_spawn_vfx(ROAR_VFX_TEX, 7, 6, 42, global_position + Vector2(0, -24), Color(1.0, 0.35, 0.55), 0.65)
	SFX.play("enemy_defeat")
	SFX.play("explosion_small")

	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if hp_bar:
		hp_bar.visible = false
	if label:
		label.text = "DEFEATED!"

	defeated.emit(self)

	if sprite:
		sprite.scale = _base_sprite_scale
		sprite.position = Vector2(0.0, _base_sprite_y)
		sprite.modulate = _base_tint
		sprite.play(&"death")
		await sprite.animation_finished

	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.4)
	await fade.finished
	queue_free()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _state == BossState.LEAP_WINDUP or _state == BossState.LEAP_AIRBORNE:
		queue_redraw()

func _draw() -> void:
	if _state != BossState.LEAP_WINDUP and _state != BossState.LEAP_AIRBORNE:
		return
	var local_target := _leap_target - global_position
	var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.015)
	draw_circle(local_target, _leap_radius, Color(0.95, 0.18, 0.2, 0.18))
	draw_arc(local_target, _leap_radius, 0.0, TAU, 40, Color(1.0, 0.35, 0.25, 0.65 + 0.3 * pulse), 3.5)

func _process_combat_ai(delta: float) -> void:
	if _state == BossState.SLIME_IDLE:
		velocity = Vector2.ZERO
		if not _transformed and is_instance_valid(target):
			var on_screen := _screen_notifier != null and _screen_notifier.is_on_screen()
			if on_screen and global_position.distance_to(target.global_position) <= 320.0:
				_sight_delay -= delta
				if _sight_delay <= 0.0:
					_begin_transform()
		return

	if _state == BossState.TRANSFORM:
		velocity = Vector2.ZERO
		_state_timer -= delta
		if _state_timer <= 0.0:
			if sprite:
				sprite.modulate = _base_tint
				sprite.play(&"idle")
			_state = BossState.IDLE_FEINT
		return

	var cd_rate := 1.45 if _enraged else 1.0
	_cleave_cooldown = maxf(0.0, _cleave_cooldown - delta * cd_rate)
	_leap_cooldown = maxf(0.0, _leap_cooldown - delta * cd_rate)
	_volley_cooldown = maxf(0.0, _volley_cooldown - delta * cd_rate)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta * cd_rate)
	_meteor_cooldown = maxf(0.0, _meteor_cooldown - delta * cd_rate)
	_summon_cooldown = maxf(0.0, _summon_cooldown - delta)
	_hit_reset_timer = maxf(0.0, _hit_reset_timer - delta)
	if _hit_reset_timer <= 0.0:
		_hit_streak = 0

	var to_target := target.global_position - global_position
	var dist := to_target.length()
	var dir_to_target := to_target.normalized() if dist > 0.1 else Vector2.RIGHT

	if sprite and absf(dir_to_target.x) > 0.05 and _state != BossState.LEAP_AIRBORNE and _state != BossState.CLEAVE_SLASH:
		sprite.flip_h = (dir_to_target.x > 0.0)

	match _state:
		BossState.ENRAGE_ROAR:
			velocity = Vector2.ZERO
			_state_timer -= delta
			if _state_timer <= 0.0:
				_summon_minion_slimes(2)
				_state = BossState.IDLE_FEINT
			return

		BossState.SUMMON_SLIMES:
			velocity = Vector2.ZERO
			_state_timer -= delta
			if _state_timer <= 0.0:
				_summon_minion_slimes(2 if _enraged else 1)
				_summon_cooldown = 11.0
				_state = BossState.IDLE_FEINT
			return

		BossState.CLEAVE_SLASH:
			velocity = velocity.move_toward(Vector2.ZERO, 950.0 * delta)
			_state_timer -= delta
			if not _cleave_hit_done and _state_timer <= 0.38:
				_cleave_hit_done = true
				_execute_cleave_hit()
			if _state_timer <= 0.0:
				_state = BossState.IDLE_FEINT
			return

		BossState.METEOR_BARRAGE:
			velocity = velocity.move_toward(Vector2.ZERO, 950.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_cast_meteor_barrage()
				_state = BossState.IDLE_FEINT
			return

		BossState.DASH_HOP:
			_state_timer -= delta
			velocity = _dash_dir * (move_speed * 2.85)
			if dist < 66.0 and target.has_method("take_player_damage"):
				target.take_player_damage(1, _dash_dir)
			if _state_timer <= 0.0:
				if sprite:
					sprite.scale = _base_sprite_scale
				if _chain_slam_after_dash:
					_chain_slam_after_dash = false
					_begin_leap_windup()
				else:
					_state = BossState.IDLE_FEINT
			return

		BossState.LEAP_WINDUP:
			velocity = velocity.move_toward(Vector2.ZERO, 1200.0 * delta)
			_state_timer -= delta
			if sprite:
				sprite.scale = Vector2(_base_sprite_scale.x * 1.16, _base_sprite_scale.y * 0.82)
			if _state_timer <= 0.0:
				_begin_leap_flight()
			return

		BossState.LEAP_AIRBORNE:
			_state_timer -= delta
			var t := clampf(1.0 - (_state_timer / _leap_duration), 0.0, 1.0)
			global_position = _leap_start.lerp(_leap_target, t)
			velocity = Vector2.ZERO
			if sprite:
				var arc_height := sin(t * PI) * 115.0
				sprite.position = Vector2(0.0, _base_sprite_y - arc_height)
				sprite.scale = Vector2(_base_sprite_scale.x * 0.92, _base_sprite_scale.y * 1.12)
			if _state_timer <= 0.0:
				_land_leap_slam()
			return

		BossState.ACID_VOLLEY:
			velocity = velocity.move_toward(Vector2.ZERO, 950.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_fire_acid_volley(dir_to_target)
				_state = BossState.IDLE_FEINT
			return

	# Tactical decision-making in IDLE_FEINT
	_feint_timer -= delta
	if _feint_timer <= 0.0:
		_strafe_sign *= -1.0
		_feint_timer = randf_range(1.1, 2.0)

	# Evasive dash-hop after taking sustained hits
	if _hit_streak >= 3 and _dash_cooldown <= 0.0:
		_hit_streak = 0
		var evade_dir := Vector2(-dir_to_target.y, dir_to_target.x) * _strafe_sign
		_begin_dash_hop((evade_dir - dir_to_target * 0.35).normalized(), _enraged and randf() < 0.6)
		return

	# Heavy 15-frame Demon Cleave when in melee/mid range
	if dist <= 165.0 and _cleave_cooldown <= 0.0:
		_begin_cleave_slash(dir_to_target)
		return

	# Summon minions when enraged
	if _enraged and _summon_cooldown <= 0.0 and _count_living_minions() < 2:
		_state = BossState.SUMMON_SLIMES
		_state_timer = 0.45
		if sprite:
			sprite.play(&"attack02")
		return

	# Meteor Barrage (enraged arena zoning)
	if _enraged and _meteor_cooldown <= 0.0:
		_state = BossState.METEOR_BARRAGE
		_state_timer = 0.5
		if sprite:
			sprite.play(&"attack02")
		return

	# Telegraphed Leap Slam at mid-to-long range
	if dist > 165.0 and _leap_cooldown <= 0.0:
		_begin_leap_windup()
		return

	# Acid Volley + floor puddles
	if _volley_cooldown <= 0.0:
		_state = BossState.ACID_VOLLEY
		_state_timer = 0.36 if _enraged else 0.48
		if sprite:
			sprite.play(&"attack01")
		return

	# Gap-closing / flanking dash-hop
	if dist > 190.0 and _dash_cooldown <= 0.0:
		var flank := (dir_to_target + Vector2(-dir_to_target.y, dir_to_target.x) * _strafe_sign * 0.45).normalized()
		_begin_dash_hop(flank, _enraged and randf() < 0.5)
		return

	# Circle / flank player instead of walking straight
	var tangent := Vector2(-dir_to_target.y, dir_to_target.x) * _strafe_sign
	var radial := 0.0
	if dist > 200.0:
		radial = 0.65
	elif dist < 110.0:
		radial = -0.55
	var move_dir := _steer_around_obstacles((tangent * 0.85 + dir_to_target * radial).normalized())
	velocity = velocity.move_toward(move_dir * move_speed, acceleration * delta)

func _begin_cleave_slash(dir: Vector2) -> void:
	_state = BossState.CLEAVE_SLASH
	_state_timer = 0.85
	_cleave_cooldown = 2.4
	_cleave_hit_done = false
	_cleave_dir = dir
	if sprite:
		sprite.flip_h = (dir.x > 0.0)
		sprite.play(&"attack01")

func _execute_cleave_hit() -> void:
	if get_parent():
		var vfx: VfxFlipbook = VFX_SCRIPT.new()
		vfx.setup(CLEAVE_VFX_TEX, 4, 4, 14, 28.0, Vector2(0.55, 0.55), _cleave_dir.angle(), Vector2(110.0, 0.0))
		vfx.modulate = Color(1.0, 0.42, 0.22)
		vfx.global_position = global_position + Vector2(0, -18)
		get_parent().add_child(vfx)
	SFX.play("sword_swing")
	if is_instance_valid(target):
		var to_p := target.global_position - global_position
		if to_p.length() <= 165.0 and to_p.normalized().dot(_cleave_dir) > 0.15:
			if target.has_method("take_player_damage"):
				target.take_player_damage(2, _cleave_dir)
			if target.has_method("_trigger_shake"):
				target._trigger_shake(8.0, 0.2)

func _cast_meteor_barrage() -> void:
	_meteor_cooldown = 6.5
	var parent_node := get_parent()
	if not parent_node or not is_instance_valid(target):
		return
	SFX.play("sword_swing")
	for i in range(4):
		var offset := Vector2(randf_range(-160.0, 160.0), randf_range(-120.0, 120.0)) if i > 0 else Vector2.ZERO
		var pos := target.global_position + offset
		if room_bounds.has_area():
			pos.x = clampf(pos.x, room_bounds.position.x + 56.0, room_bounds.end.x - 56.0)
			pos.y = clampf(pos.y, room_bounds.position.y + 56.0, room_bounds.end.y - 56.0)
		var rune := EnemyProjectile.TelegraphedRune.new()
		rune.setup(68.0, 0.95, 2, Color(1.0, 0.35, 0.18))
		rune.global_position = pos
		parent_node.add_child(rune)

func _trigger_enrage() -> void:
	_enraged = true
	_state = BossState.ENRAGE_ROAR
	_state_timer = 0.55
	move_speed = 215.0
	_base_tint = Color(1.32, 0.55, 0.65)
	if sprite:
		sprite.modulate = _base_tint
		sprite.play(&"attack02")
	_spawn_vfx(ROAR_VFX_TEX, 7, 6, 42, global_position + Vector2(0, -24), Color(1.0, 0.25, 0.4), 0.6)
	SFX.play("explosion_small")

func _begin_dash_hop(dir: Vector2, chain_slam: bool) -> void:
	_state = BossState.DASH_HOP
	_state_timer = 0.22
	_dash_cooldown = 2.4
	_dash_dir = dir
	_chain_slam_after_dash = chain_slam
	if sprite:
		sprite.scale = Vector2(_base_sprite_scale.x * 1.15, _base_sprite_scale.y * 0.85)
		sprite.play(&"walk")
	SFX.play("dash")

func _begin_leap_windup() -> void:
	_state = BossState.LEAP_WINDUP
	_state_timer = 0.46 if _enraged else 0.65
	_leap_cooldown = 3.8
	_leap_start = global_position
	_leap_target = target.global_position
	if room_bounds.has_area():
		_leap_target.x = clampf(_leap_target.x, room_bounds.position.x + 64.0, room_bounds.end.x - 64.0)
		_leap_target.y = clampf(_leap_target.y, room_bounds.position.y + 64.0, room_bounds.end.y - 64.0)
	if sprite:
		sprite.play(&"attack02")

func _begin_leap_flight() -> void:
	_state = BossState.LEAP_AIRBORNE
	_state_timer = _leap_duration
	if collision_shape:
		collision_shape.set_deferred("disabled", true)

func _land_leap_slam() -> void:
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
	if sprite:
		sprite.position = Vector2(0.0, _base_sprite_y)
		sprite.scale = _base_sprite_scale
	queue_redraw()

	_spawn_vfx(ERUPT_VFX_TEX, 7, 7, 47, global_position, Color(1.0, 0.45, 0.25), 0.48)
	SFX.play("explosion_small")
	if is_instance_valid(target) and target.has_method("_trigger_shake"):
		target._trigger_shake(10.0, 0.24)

	if is_instance_valid(target) and global_position.distance_to(target.global_position) <= _leap_radius:
		if target.has_method("take_player_damage"):
			var push := (target.global_position - global_position).normalized()
			target.take_player_damage(2, push if push != Vector2.ZERO else Vector2.DOWN)

	_spawn_slime_puddle(global_position, 56.0, 6.0)
	_state = BossState.IDLE_FEINT

func _fire_acid_volley(base_dir: Vector2) -> void:
	_volley_cooldown = 2.6
	var parent_node := get_parent()
	if not parent_node:
		return
	SFX.play("blaster_shot")
	var angles: Array = [-32.0, -16.0, 0.0, 16.0, 32.0] if not _enraged else [-42.0, -28.0, -14.0, 0.0, 14.0, 28.0, 42.0]
	for ang in angles:
		var proj := EnemyProjectile.new()
		var dir: Vector2 = base_dir.rotated(deg_to_rad(ang))
		proj.setup(dir, 320.0, 1, Color(0.55, 0.95, 0.24), 13.0, true)
		proj.global_position = global_position + Vector2(0, -16) + dir * 28.0
		parent_node.add_child(proj)

	_spawn_slime_puddle(global_position + base_dir * 42.0, 48.0, 5.5)

func _spawn_slime_puddle(pos: Vector2, rad: float, dur: float) -> void:
	if not get_parent():
		return
	var puddle := EnemyProjectile.SlimePuddle.new()
	puddle.setup(rad, dur, 1, Color(0.55, 0.92, 0.22, 0.72))
	puddle.global_position = pos
	get_parent().add_child(puddle)

func _summon_minion_slimes(count: int) -> void:
	var parent_node := get_parent()
	if not parent_node:
		return
	for i in range(count):
		var minion := ENEMY_BASE_SCENE.instantiate() as Enemy
		minion.enemy_type = Type.RED_HOOD
		minion.is_boss = false
		minion.stage_level = 3
		minion.custom_display_name = "Slime Spawn"
		var offset := Vector2((-1.0 if i % 2 == 0 else 1.0) * 84.0, randf_range(-48.0, 48.0))
		var spawn_pos := global_position + offset
		if room_bounds.has_area():
			spawn_pos.x = clampf(spawn_pos.x, room_bounds.position.x + 56.0, room_bounds.end.x - 56.0)
			spawn_pos.y = clampf(spawn_pos.y, room_bounds.position.y + 56.0, room_bounds.end.y - 56.0)
		minion.position = spawn_pos
		minion.add_to_group("level7_minion")
		parent_node.add_child(minion)
		minion.max_health = 140
		minion.health = 140
		minion.move_speed = 160.0
		if minion.sprite:
			minion.sprite.scale = Vector2(2.3, 2.3)
			minion.sprite.position = Vector2(0, -23.0)
			minion._base_tint = Color(0.65, 1.15, 0.45)
			minion.sprite.modulate = minion._base_tint
		minion.update_label()
		if is_instance_valid(target):
			minion.set_aggro(target)

func _count_living_minions() -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group("level7_minion"):
		if node is Enemy and is_instance_valid(node) and not node.is_dead:
			count += 1
	return count

func _clear_hazards_and_minions() -> void:
	for hz in get_tree().get_nodes_in_group("level7_hazard"):
		if is_instance_valid(hz):
			hz.queue_free()
	for node in get_tree().get_nodes_in_group("level7_minion"):
		if node is Enemy and is_instance_valid(node) and not node.is_dead:
			node.take_damage(9999, Vector2.ZERO)

func _spawn_vfx(tex: Texture2D, cols: int, rows: int, frames: int, pos: Vector2, tint: Color, sc: float) -> void:
	if not get_parent():
		return
	var vfx: VfxFlipbook = VFX_SCRIPT.new()
	vfx.setup(tex, cols, rows, frames, 28.0, Vector2(sc, sc), 0.0, Vector2(0, -45))
	vfx.modulate = tint
	vfx.global_position = pos
	get_parent().add_child(vfx)

func _update_animations() -> void:
	if not sprite or is_dead or _hurt_anim_timer > 0.0:
		return
	if _state == BossState.SLIME_IDLE:
		if sprite.animation != &"slime_idle":
			sprite.play(&"slime_idle")
		return
	if _state != BossState.IDLE_FEINT:
		return
	if velocity.length() > 12.0:
		if sprite.animation != &"walk":
			sprite.play(&"walk")
	else:
		if sprite.animation != &"idle":
			sprite.play(&"idle")
