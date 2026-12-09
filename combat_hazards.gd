extends Area2D
class_name EnemyProjectile

## Reusable enemy projectile with optional flipbook VFX and puddle-on-impact.

const VFX_SCRIPT := preload("res://vfx_flipbook.gd")
const FIREBALL_TEX := preload("res://stylized-vfx-pack-17-effects/fireball-2d/flipbook/fireball-2d_alpha.png")

var velocity_vec: Vector2 = Vector2.ZERO
var damage: int = 1
var lifetime: float = 3.0
var tint: Color = Color(1.0, 0.35, 0.35)
var radius: float = 14.0
var spawn_puddle_on_end: bool = false
var puddle_color: Color = Color(0.55, 0.95, 0.25, 0.72)

var _age: float = 0.0
var _vfx: VfxFlipbook = null

func setup(dir: Vector2, speed: float, dmg: int = 1, col: Color = Color(1.0, 0.32, 0.28), rad: float = 14.0, puddle: bool = false) -> void:
	velocity_vec = dir.normalized() * speed
	damage = dmg
	tint = col
	radius = rad
	spawn_puddle_on_end = puddle
	rotation = dir.angle()

func _ready() -> void:
	add_to_group("level7_hazard")
	z_index = 4
	collision_layer = 0
	collision_mask = 1

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	col.shape = shape
	add_child(col)

	_vfx = VFX_SCRIPT.new()
	_vfx.setup(FIREBALL_TEX, 5, 5, 25, 30.0, Vector2(0.18, 0.18), 0.0, Vector2.ZERO)
	_vfx.modulate = tint
	add_child(_vfx)

	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	_age += delta
	position += velocity_vec * delta
	queue_redraw()
	if _age >= lifetime:
		_finish(false)

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius * 0.75, Color(tint.r, tint.g, tint.b, 0.55))
	draw_circle(Vector2.ZERO, radius * 0.4, Color(1.0, 0.92, 0.75, 0.9))

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		if not body.is_dead and body.has_method("take_player_damage"):
			body.take_player_damage(damage, velocity_vec.normalized())
		_finish(true)
	elif body is TileMapLayer or body is StaticBody2D:
		_finish(true)

func _finish(hit_something: bool) -> void:
	if spawn_puddle_on_end and hit_something and get_parent():
		var puddle := SlimePuddle.new()
		puddle.setup(42.0, 5.5, 1, puddle_color)
		puddle.global_position = global_position
		get_parent().call_deferred("add_child", puddle)
	queue_free()


class TelegraphedRune extends Area2D:
	const ERUPT_TEX := preload("res://stylized-vfx-pack-17-effects/ground-fire-eruption-2d/flipbook/ground-fire-eruption-2d_alpha.png")

	var radius: float = 64.0
	var warn_duration: float = 1.0
	var damage: int = 2
	var rune_color: Color = Color(0.95, 0.2, 0.25)
	var _timer: float = 0.0
	var _erupted: bool = false

	func setup(rad: float = 64.0, warn_sec: float = 1.0, dmg: int = 2, col: Color = Color(0.95, 0.2, 0.25)) -> void:
		radius = rad
		warn_duration = warn_sec
		damage = dmg
		rune_color = col

	func _ready() -> void:
		add_to_group("level7_hazard")
		z_index = -1
		collision_layer = 0
		collision_mask = 1
		var col := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = radius * 0.9
		col.shape = shape
		add_child(col)

	func _process(delta: float) -> void:
		if _erupted:
			return
		_timer += delta
		queue_redraw()
		if _timer >= warn_duration:
			_erupt()

	func _draw() -> void:
		var t := clampf(_timer / maxf(0.05, warn_duration), 0.0, 1.0)
		var pulse := 0.55 + 0.45 * sin(_timer * 14.0)
		draw_circle(Vector2.ZERO, radius, Color(rune_color.r, rune_color.g, rune_color.b, 0.16 + 0.18 * t))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(rune_color.r, rune_color.g, rune_color.b, 0.55 + 0.4 * pulse), 3.0)
		draw_arc(Vector2.ZERO, radius * t, 0.0, TAU, 32, Color(1.0, 0.85, 0.4, 0.85), 2.5)

	func _erupt() -> void:
		_erupted = true
		if get_parent():
			var vfx := VFX_SCRIPT.new()
			vfx.setup(ERUPT_TEX, 7, 7, 47, 26.0, Vector2(0.32, 0.32), 0.0, Vector2(0, -65))
			vfx.modulate = Color(rune_color.r + 0.2, rune_color.g + 0.2, rune_color.b + 0.2)
			vfx.global_position = global_position
			get_parent().add_child(vfx)
		SFX.play("explosion_small")
		for body in get_overlapping_bodies():
			if body is Player and not body.is_dead and body.has_method("take_player_damage"):
				var push := (body.global_position - global_position).normalized()
				body.take_player_damage(damage, push if push != Vector2.ZERO else Vector2.UP)
		queue_free()


class SlimePuddle extends Area2D:
	var radius: float = 46.0
	var duration: float = 6.0
	var damage: int = 1
	var puddle_color: Color = Color(0.55, 0.92, 0.22, 0.72)
	var _age: float = 0.0
	var _tick_timer: float = 0.0

	func setup(rad: float = 46.0, dur: float = 6.0, dmg: int = 1, col: Color = Color(0.55, 0.92, 0.22, 0.72)) -> void:
		radius = rad
		duration = dur
		damage = dmg
		puddle_color = col

	func _ready() -> void:
		add_to_group("level7_hazard")
		z_index = -1
		collision_layer = 0
		collision_mask = 1
		var col := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = radius * 0.88
		col.shape = shape
		add_child(col)

	func _process(delta: float) -> void:
		_age += delta
		_tick_timer = maxf(0.0, _tick_timer - delta)
		queue_redraw()
		if _age >= duration:
			queue_free()
			return
		if _tick_timer <= 0.0:
			for body in get_overlapping_bodies():
				if body is Player and not body.is_dead and body.has_method("take_player_damage"):
					var push := (body.global_position - global_position).normalized()
					body.take_player_damage(damage, push if push != Vector2.ZERO else Vector2.UP)
					_tick_timer = 0.75
					break

	func _draw() -> void:
		var fade := clampf((duration - _age) / 1.0, 0.0, 1.0)
		var wobble := 1.0 + 0.04 * sin(_age * 5.5)
		var col := Color(puddle_color.r, puddle_color.g, puddle_color.b, puddle_color.a * fade)
		draw_circle(Vector2.ZERO, radius * wobble, col)
		draw_circle(Vector2(-radius * 0.28, -radius * 0.15), radius * 0.28 * wobble, Color(col.r + 0.2, col.g + 0.15, col.b, col.a * 0.9))
		draw_arc(Vector2.ZERO, radius * wobble, 0.0, TAU, 28, Color(col.r + 0.25, col.g + 0.25, col.b + 0.1, col.a), 2.0)
