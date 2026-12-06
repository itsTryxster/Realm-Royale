extends CanvasLayer

const HEART_FULL := preload("res://assets/ui/heart_full.png")
const HEART_EMPTY := preload("res://assets/ui/heart_empty.png")

@onready var hearts_row: HBoxContainer = $HeartBarPanel/HeartsRow
@onready var start_menu_overlay: ColorRect = $StartMenuOverlay
@onready var start_button: Button = $StartMenuOverlay/CenterBox/VBox/StartButton
@onready var game_over_overlay: ColorRect = $GameOverOverlay
@onready var restart_button: Button = $GameOverOverlay/CenterBox/VBox/RestartButton
@onready var win_overlay: ColorRect = $WinOverlay
@onready var play_again_button: Button = $WinOverlay/CenterBox/VBox/PlayAgainButton

var _game_ended: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	if game_over_overlay:
		game_over_overlay.visible = false
	if win_overlay:
		win_overlay.visible = false
	if start_menu_overlay:
		start_menu_overlay.visible = true
		get_tree().paused = true

	if start_button:
		start_button.pressed.connect(_on_start_pressed)
	if restart_button:
		restart_button.pressed.connect(_on_restart_pressed)
	if play_again_button:
		play_again_button.pressed.connect(_on_restart_pressed)

	var player := get_parent().get_node_or_null("Player") as Player
	if player:
		player.health_changed.connect(_on_player_health_changed)
		player.died.connect(_on_player_died)
		_on_player_health_changed(player.hearts, player.max_hearts)

	for node in get_tree().get_nodes_in_group("enemy"):
		if node is Enemy:
			node.defeated.connect(_on_enemy_defeated)

func _on_start_pressed() -> void:
	if start_menu_overlay:
		start_menu_overlay.visible = false
	get_tree().paused = false

func _on_player_health_changed(current_hearts: int, _max_hearts: int) -> void:
	if not hearts_row:
		return
	var icons := hearts_row.get_children()
	for i in range(icons.size()):
		var tex_rect := icons[i] as TextureRect
		if tex_rect:
			tex_rect.texture = HEART_FULL if i < current_hearts else HEART_EMPTY

func _on_player_died() -> void:
	if _game_ended:
		return
	_game_ended = true
	if game_over_overlay:
		game_over_overlay.visible = true
	get_tree().paused = true

func _on_enemy_defeated(_enemy: Enemy) -> void:
	if _game_ended:
		return
	for node in get_tree().get_nodes_in_group("enemy"):
		if node is Enemy and is_instance_valid(node) and not node.is_dead:
			return
	# All enemies in the dungeon are defeated!
	_game_ended = true
	if win_overlay:
		win_overlay.visible = true
	get_tree().paused = true

func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
