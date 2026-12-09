extends Node2D
## Free Pixel Slashes demo. Open demo.tscn and press F6 (Run Current Scene).
## Left: all 9 effects one at a time, with the file name.
##   Space, Enter or a click: next. Left and Right: back and forth.
## Right, at 3x: two fighters, one facing right and one facing left, take
##   turns: a swing, a cleave, a claw. Each slash sits on the fighter's hand
##   with the README's Offset, and the one facing left is mirrored with
##   scale.x = -1 (not flip_h, which would leave it off the hand).

const SIZE := 4.0  # the gallery is 4x; the stage on the right is 3x
const MOVES := [["swing/swing-steel-48.tres", Vector2(7, 0)],
		["cleave/cleave-fire-48.tres", Vector2(3, 0)],
		["claw/claw-arcane-48.tres", Vector2(2, 0)]]

var pack_dir := ""
var effects: PackedStringArray = []
var index := 0
var current: AnimatedSprite2D
var name_label := Label.new()
var stage := Node2D.new()
var fighters: Array[ColorRect] = []
var turn := 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pack_dir = get_script().resource_path.get_base_dir().get_base_dir()
	for folder in ["swing", "cleave", "claw"]:
		for file in DirAccess.get_files_at(pack_dir + "/" + folder):
			file = file.trim_suffix(".remap")
			if file.ends_with(".tres"):
				effects.append(folder + "/" + file)

	_rect(Color("17161d"), Vector2.ZERO, Vector2(1152, 648), self)
	_rect(Color("35333f"), Vector2(0, 470), Vector2(1152, 4), self)
	name_label.position = Vector2(60, 520)
	add_child(name_label)
	_label("Space or click: next effect    Left / Right: back and forth", Vector2(60, 560))
	_label("Facing right, and facing left with scale.x = -1", Vector2(680, 520))

	stage.position = Vector2(680, 470)
	stage.scale = Vector2(3, 3)
	add_child(stage)
	fighters.append(_rect(Color("6f7591"), Vector2(10, -24), Vector2(12, 24), stage))   # faces right
	fighters.append(_rect(Color("917a6f"), Vector2(110, -24), Vector2(12, 24), stage))  # faces left

	var timer := Timer.new()
	timer.wait_time = 0.9
	timer.autostart = true
	timer.timeout.connect(_attack)
	add_child(timer)
	_show(0)


func _rect(color: Color, at: Vector2, size: Vector2, parent: Node) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.position = at
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _label(text: String, at: Vector2) -> void:
	var l := Label.new()
	l.text = text
	l.position = at
	l.modulate = Color(1, 1, 1, 0.6)
	add_child(l)


# A slash on a hand, once, freed when it ends. facing_left mirrors the art and the Offset together.
func slash(file: String, hand: Vector2, offset: Vector2, facing_left: bool) -> void:
	var fx := AnimatedSprite2D.new()
	fx.sprite_frames = load(pack_dir + "/" + file)
	fx.offset = offset
	fx.position = hand
	if facing_left:
		fx.scale.x = -1
	fx.animation_finished.connect(fx.queue_free)
	stage.add_child(fx)
	fx.play()


func _attack() -> void:
	var who := turn % 2
	var move: Array = MOVES[(turn >> 1) % MOVES.size()]
	var f := fighters[who]
	var left := who == 1
	# the hand: the fighter's front edge, chest high
	var hand := Vector2(f.position.x + (0.0 if left else f.size.x), f.position.y + 10)
	slash(move[0], hand, move[1], left)
	turn += 1


func _show(i: int) -> void:
	if effects.is_empty():
		name_label.text = "No .tres files found next to demo/. Keep demo/ inside the pack folder."
		return
	index = wrapi(i, 0, effects.size())
	if is_instance_valid(current):
		current.queue_free()
	current = AnimatedSprite2D.new()
	current.sprite_frames = load(pack_dir + "/" + effects[index])
	current.scale = Vector2(SIZE, SIZE)
	current.position = Vector2(300, 300)
	current.animation_finished.connect(_replay.bind(current))
	add_child(current)
	current.play("default")
	name_label.text = "%s   (%d of %d)" % [effects[index].trim_suffix(".tres"), index + 1, effects.size()]


func _replay(sprite: AnimatedSprite2D) -> void:
	# The gallery replays each one so you can watch it; in a game you'd free it.
	sprite.visible = false
	var pause := sprite.create_tween()   # goes away with the sprite, so nothing is left waiting
	pause.tween_interval(0.5)
	pause.tween_callback(_restart.bind(sprite))


func _restart(sprite: AnimatedSprite2D) -> void:
	if sprite == current:
		sprite.frame = 0
		sprite.visible = true
		sprite.play("default")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_show(index + 1)
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_right"):
		_show(index + 1)
	elif event.is_action_pressed("ui_left"):
		_show(index - 1)
