@tool
extends Enemy
class_name CrimsonWarlock

## Room 1 mini-boss for Level 7: ranged caster with kiting, teleportation,
## crimson bolt volleys, and telegraphed AoE floor runes.

const TELEPORT_VFX_TEX := preload("res://stylized-vfx-pack-17-effects/tornado-burst-purple-2d/flipbook/tornado-burst-purple-2d_alpha.png")
const BOLT_VFX_TEX := preload("res://stylized-vfx-pack-17-effects/fire-bolt-fan-2d/flipbook/fire-bolt-fan-2d_alpha.png")

enum WarlockState { KITE, WINDUP_BOLTS, WINDUP_RUNES }

@export var defense: float = 0.25

var room_bounds: Rect2 = Rect2()
var _state: WarlockState = WarlockState.KITE
var _state_timer: float = 0.0
var _teleport_cooldown: float = 1.5
var _cast_cooldown: float = 1.1
var _death_vfx_spawned: bool = false

func _apply_type_stats() -> void:
	_base_tint = Color.WHITE
	max_health = 1250
	move_speed = 165.0
	stop_distance = 250.0
	knockback_resistance = 0.35
	defense = 0.25
	is_boss = true
	custom_display_name = "Crimson Warlock"
	if label:
		label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
	if sprite:
		sprite.modulate = _base_tint

func take_damage(amount: int, knockback_dir = 1, is_dot: bool = false) -> void:
	if Engine.is_editor_hint() or is_dead:
		return
	var mitigated := maxi(1, roundi(float(amount) * (1.0 - defense)))
	super.take_damage(mitigated, knockback_dir, is_dot)
	if health <= 0 and not _death_vfx_spawned:
		_death_vfx_spawned = true
		_spawn_burst_vfx(global_position + Vector2(0, -24), Color(1.0, 0.3, 0.45), 0.55)
		SFX.play("explosion_small")

func _process_combat_ai(delta: float) -> void:
	_teleport_cooldown = maxf(0.0, _teleport_cooldown - delta)
	_cast_cooldown = maxf(0.0, _cast_cooldown - delta)

	var to_target := target.global_position - global_position
	var dist := to_target.length()
	var dir_to_target := to_target.normalized() if dist > 0.1 else Vector2.RIGHT

	if sprite and absf(dir_to_target.x) > 0.05:
		sprite.flip_h = (dir_to_target.x < 0.0)

	match _state:
		WarlockState.WINDUP_BOLTS:
			velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_fire_crimson_bolts(dir_to_target)
				_state = WarlockState.KITE
				_cast_cooldown = 1.65
			return
		WarlockState.WINDUP_RUNES:
			velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_cast_floor_runes()
				_state = WarlockState.KITE
				_cast_cooldown = 2.05
			return

	# Teleport away if the player closes in
	if dist < 160.0 and _teleport_cooldown <= 0.0:
		_perform_teleport()
		return

	# Choose ranged cast when cooldown is ready
	if _cast_cooldown <= 0.0:
		if dist < 240.0 or randf() < 0.48:
			_start_rune_cast()
		else:
			_start_bolt_cast()
		return

	# Maintain preferred caster distance (230 - 340 px)
	var desired_dir := Vector2.ZERO
	var tangent := Vector2(-dir_to_target.y, dir_to_target.x) * _strafe_sign
	if dist < 210.0:
		desired_dir = (-dir_to_target * 0.85 + tangent * 0.5).normalized()
	elif dist > 350.0:
		desired_dir = (dir_to_target * 0.85 + tangent * 0.35).normalized()
	else:
		desired_dir = tangent

	desired_dir = _steer_around_obstacles(desired_dir)
	velocity = velocity.move_toward(desired_dir * move_speed, acceleration * delta)

func _start_bolt_cast() -> void:
	_state = WarlockState.WINDUP_BOLTS
	_state_timer = 0.44
	if sprite:
		sprite.modulate = Color(1.45, 0.55, 0.55)
		sprite.play(_pick_attack_animation())

func _start_rune_cast() -> void:
	_state = WarlockState.WINDUP_RUNES
	_state_timer = 0.52
	if sprite:
		sprite.modulate = Color(1.45, 0.45, 0.95)
		sprite.play(_pick_attack_animation())

func _fire_crimson_bolts(base_dir: Vector2) -> void:
	if sprite:
		sprite.modulate = _base_tint
	var parent_node := get_parent()
	if not parent_node:
		return

	_spawn_burst_vfx(global_position + base_dir * 26.0 + Vector2(0, -18), Color(1.0, 0.35, 0.3), 0.24, BOLT_VFX_TEX, 6, 5, 27, base_dir.angle())
	SFX.play("blaster_shot")

	for angle_deg in [-18.0, 0.0, 18.0]:
		var proj := EnemyProjectile.new()
		var dir := base_dir.rotated(deg_to_rad(angle_deg))
		var dmg := 2 if angle_deg == 0.0 else 1
		proj.setup(dir, 370.0, dmg, Color(1.0, 0.24, 0.28), 14.0, false)
		proj.global_position = global_position + Vector2(0, -16) + dir * 24.0
		parent_node.add_child(proj)

func _cast_floor_runes() -> void:
	if sprite:
		sprite.modulate = _base_tint
	var parent_node := get_parent()
	if not parent_node or not is_instance_valid(target):
		return

	SFX.play("sword_swing")
	var base_pos := target.global_position
	var offsets: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(randf_range(-110.0, -55.0), randf_range(-70.0, 70.0)),
		Vector2(randf_range(55.0, 110.0), randf_range(-70.0, 70.0)),
	]
	for off in offsets:
		var rune_pos: Vector2 = base_pos + off
		if room_bounds.has_area():
			rune_pos.x = clampf(rune_pos.x, room_bounds.position.x + 48.0, room_bounds.end.x - 48.0)
			rune_pos.y = clampf(rune_pos.y, room_bounds.position.y + 48.0, room_bounds.end.y - 48.0)
		var rune := EnemyProjectile.TelegraphedRune.new()
		rune.setup(66.0, 0.95, 2, Color(0.96, 0.18, 0.32))
		rune.global_position = rune_pos
		parent_node.add_child(rune)

func _perform_teleport() -> void:
	_teleport_cooldown = 4.2
	_strafe_sign *= -1.0
	_spawn_burst_vfx(global_position + Vector2(0, -20), Color(0.95, 0.3, 0.7), 0.36)
	SFX.play("dash")

	var dest := _pick_teleport_destination()
	global_position = dest
	velocity = Vector2.ZERO
	_spawn_burst_vfx(global_position + Vector2(0, -20), Color(1.0, 0.4, 0.55), 0.36)

func _pick_teleport_destination() -> Vector2:
	if not room_bounds.has_area():
		var away := (global_position - target.global_position).normalized()
		if away == Vector2.ZERO:
			away = Vector2.RIGHT
		return global_position + away * 180.0

	var best := global_position
	var best_dist := -1.0
	for _i in range(10):
		var cand := Vector2(
			randf_range(room_bounds.position.x + 64.0, room_bounds.end.x - 64.0),
			randf_range(room_bounds.position.y + 64.0, room_bounds.end.y - 64.0)
		)
		var d := cand.distance_to(target.global_position)
		if d > best_dist:
			best_dist = d
			best = cand
	return best

func _spawn_burst_vfx(pos: Vector2, tint: Color, sc: float, tex: Texture2D = TELEPORT_VFX_TEX, cols: int = 7, rows: int = 6, frames: int = 42, rot: float = 0.0) -> void:
	if not get_parent():
		return
	var vfx: VfxFlipbook = VFX_SCRIPT.new()
	vfx.setup(tex, cols, rows, frames, 28.0, Vector2(sc, sc), rot, Vector2(0, -30))
	vfx.modulate = tint
	vfx.global_position = pos
	get_parent().add_child(vfx)

func _update_animations() -> void:
	if not sprite or is_dead or _hurt_anim_timer > 0.0:
		return
	if _state != WarlockState.KITE:
		return
	if velocity.length() > 12.0:
		if sprite.animation != &"walk":
			sprite.play(&"walk")
	else:
		if sprite.animation != &"idle":
			sprite.play(&"idle")
