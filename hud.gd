extends CanvasLayer
class_name GameHUD

signal start_game_requested
signal restart_requested

const HEART_FULL := preload("res://assets/ui/heart_full.png")
const HEART_EMPTY := preload("res://assets/ui/heart_empty.png")

@onready var hearts_row: HBoxContainer = $HeartBarPanel/HeartsRow
@onready var status_panel: PanelContainer = $StatusPanel
@onready var room_name_label: Label = $StatusPanel/VBox/RoomNameLabel
@onready var progress_label: Label = $StatusPanel/VBox/ProgressLabel

@onready var controls_popup: PanelContainer = $ControlsPopup
@onready var minimap_panel: PanelContainer = $MinimapPanel
@onready var minimap: DungeonMinimap = $MinimapPanel/Minimap
@onready var banner_label: Label = $RoomBannerLabel

@onready var boss_panel: PanelContainer = $BossHealthPanel
@onready var boss_name_label: Label = $BossHealthPanel/VBox/BossNameLabel
@onready var boss_bar: ProgressBar = $BossHealthPanel/VBox/BossBar

@onready var start_menu_overlay: ColorRect = $StartMenuOverlay
@onready var start_button: Button = $StartMenuOverlay/CenterBox/VBox/StartButton

@onready var pause_overlay: ColorRect = $PauseOverlay
@onready var resume_button: Button = $PauseOverlay/CenterBox/VBox/ResumeButton
@onready var pause_new_map_button: Button = $PauseOverlay/CenterBox/VBox/NewMapButton
@onready var pause_menu_button: Button = $PauseOverlay/CenterBox/VBox/MenuButton

@onready var game_over_overlay: ColorRect = $GameOverOverlay
@onready var game_over_new_map_button: Button = $GameOverOverlay/CenterBox/VBox/ButtonsRow/NewMapButton
@onready var game_over_menu_button: Button = $GameOverOverlay/CenterBox/VBox/ButtonsRow/MenuButton

@onready var win_overlay: ColorRect = $WinOverlay
@onready var win_subtitle: Label = $WinOverlay/CenterBox/VBox/Subtitle
@onready var play_again_button: Button = $WinOverlay/CenterBox/VBox/ButtonsRow/PlayAgainButton
@onready var win_menu_button: Button = $WinOverlay/CenterBox/VBox/ButtonsRow/MenuButton

var _total_combat_rooms: int = 0
var _cleared_combat_rooms: int = 0
var _enemies_remaining: int = 0
var _game_ended: bool = false
var _in_menu: bool = true
var _banner_tween: Tween = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	if game_over_overlay:
		game_over_overlay.visible = false
	if win_overlay:
		win_overlay.visible = false
	if pause_overlay:
		pause_overlay.visible = false
	if controls_popup:
		controls_popup.visible = false
	if boss_panel:
		boss_panel.visible = false
	if banner_label:
		banner_label.modulate.a = 0.0
	if start_menu_overlay:
		start_menu_overlay.visible = true
		_in_menu = true
		get_tree().paused = true

	if start_button:
		start_button.pressed.connect(_on_start_pressed)
	if resume_button:
		resume_button.pressed.connect(_on_resume_pressed)
	if pause_new_map_button:
		pause_new_map_button.pressed.connect(_on_new_map_pressed)
	if pause_menu_button:
		pause_menu_button.pressed.connect(_on_open_menu_pressed)
	if game_over_new_map_button:
		game_over_new_map_button.pressed.connect(_on_new_map_pressed)
	if game_over_menu_button:
		game_over_menu_button.pressed.connect(_on_open_menu_pressed)
	if play_again_button:
		play_again_button.pressed.connect(_on_new_map_pressed)
	if win_menu_button:
		win_menu_button.pressed.connect(_on_open_menu_pressed)

func _unhandled_input(event: InputEvent) -> void:
	if _in_menu or _game_ended:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			_toggle_pause()
		elif event.physical_keycode == KEY_H and controls_popup:
			controls_popup.visible = not controls_popup.visible

func bind_player(player: Player) -> void:
	if not player:
		return
	if not player.health_changed.is_connected(_on_player_health_changed):
		player.health_changed.connect(_on_player_health_changed)
	if not player.died.is_connected(_on_player_died):
		player.died.connect(_on_player_died)
	_on_player_health_changed(player.hearts, player.max_hearts)

func set_dungeon_info(info: Dictionary) -> void:
	_game_ended = false
	_total_combat_rooms = int(info.get("combat_room_count", 0))
	_cleared_combat_rooms = 0
	_enemies_remaining = int(info.get("enemy_count", 0))

	if boss_panel:
		boss_panel.visible = false
	if room_name_label:
		room_name_label.text = "Entrance Hall"
	_refresh_progress_label()

	if minimap:
		minimap.setup(info)

func on_room_entered(room_data: Dictionary) -> void:
	var rname: String = room_data.get("name", "Dungeon Room")
	if room_name_label:
		room_name_label.text = rname
	if minimap and room_data.has("grid"):
		minimap.set_current_room(room_data["grid"])
	if room_data.get("kind", 0) != DungeonGenerator.RoomKind.ENTRANCE:
		show_banner(rname.to_upper(), Color(0.95, 0.82, 0.35))
	if room_data.get("kind", 0) == DungeonGenerator.RoomKind.BOSS and not room_data.get("cleared", false):
		if boss_panel:
			boss_panel.visible = true
		if boss_name_label:
			boss_name_label.text = "ARCHDEMON BOSS"
		if boss_bar:
			boss_bar.max_value = 300
			boss_bar.value = 300

func on_room_cleared(room_data: Dictionary) -> void:
	if room_data.get("kind", 0) != DungeonGenerator.RoomKind.ENTRANCE:
		_cleared_combat_rooms += 1
		_refresh_progress_label()
		show_banner("ROOM CLEARED!", Color(0.45, 0.95, 0.55))
	if minimap:
		minimap.refresh()
	if room_data.get("kind", 0) == DungeonGenerator.RoomKind.BOSS and boss_panel:
		boss_panel.visible = false

func on_enemy_health_changed(enemy: Enemy, cur_hp: int, max_hp: int) -> void:
	if not enemy.is_boss or not boss_panel:
		return
	boss_panel.visible = cur_hp > 0
	if boss_name_label:
		boss_name_label.text = "EXECUTIONER BOSS"
	if boss_bar:
		boss_bar.max_value = max_hp
		boss_bar.value = cur_hp

func on_enemy_defeated(_enemy: Enemy) -> void:
	if _game_ended:
		return
	var remaining := 0
	for node in get_tree().get_nodes_in_group("enemy"):
		if node is Enemy and is_instance_valid(node) and not node.is_dead:
			remaining += 1
	_enemies_remaining = remaining
	_refresh_progress_label()

	if remaining <= 0:
		_game_ended = true
		if boss_panel:
			boss_panel.visible = false
		if win_subtitle:
			win_subtitle.text = "Cleared all %d dungeon rooms!" % _total_combat_rooms
		if win_overlay:
			win_overlay.visible = true
		get_tree().paused = true

func show_banner(text: String, col: Color = Color.WHITE) -> void:
	if not banner_label:
		return
	if _banner_tween and _banner_tween.is_valid():
		_banner_tween.kill()
	banner_label.text = text
	banner_label.add_theme_color_override("font_color", col)
	banner_label.modulate.a = 0.0
	_banner_tween = create_tween()
	_banner_tween.tween_property(banner_label, "modulate:a", 1.0, 0.18)
	_banner_tween.tween_interval(1.2)
	_banner_tween.tween_property(banner_label, "modulate:a", 0.0, 0.4)

func _refresh_progress_label() -> void:
	if progress_label:
		progress_label.text = "Cleared: %d / %d  •  Enemies: %d" % [_cleared_combat_rooms, _total_combat_rooms, _enemies_remaining]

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
	if boss_panel:
		boss_panel.visible = false
	if game_over_overlay:
		game_over_overlay.visible = true
	get_tree().paused = true

func _on_start_pressed() -> void:
	_close_overlays_and_unpause()
	start_game_requested.emit()

func _toggle_pause() -> void:
	if not pause_overlay:
		return
	var will_pause := not pause_overlay.visible
	pause_overlay.visible = will_pause
	get_tree().paused = will_pause

func _on_resume_pressed() -> void:
	if pause_overlay:
		pause_overlay.visible = false
	get_tree().paused = false

func _on_new_map_pressed() -> void:
	_close_overlays_and_unpause()
	restart_requested.emit()

func _on_open_menu_pressed() -> void:
	_in_menu = true
	_game_ended = false
	if pause_overlay:
		pause_overlay.visible = false
	if game_over_overlay:
		game_over_overlay.visible = false
	if win_overlay:
		win_overlay.visible = false
	if start_menu_overlay:
		start_menu_overlay.visible = true
	get_tree().paused = true

func _close_overlays_and_unpause() -> void:
	_in_menu = false
	if start_menu_overlay:
		start_menu_overlay.visible = false
	if pause_overlay:
		pause_overlay.visible = false
	if game_over_overlay:
		game_over_overlay.visible = false
	if win_overlay:
		win_overlay.visible = false
	get_tree().paused = false
