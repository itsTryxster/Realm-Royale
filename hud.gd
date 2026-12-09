extends CanvasLayer
class_name GameHUD

signal start_game_requested
signal restart_requested
signal next_level_requested
signal debug_level_requested(level: int)

const HEART_FULL := preload("res://assets/ui/heart_full.png")
const HEART_EMPTY := preload("res://assets/ui/heart_empty.png")
const MAX_LEVEL := 6
const BOSS_HEALTH_BY_LEVEL := [300, 405, 525, 660, 810, 975]
const BOSS_NAMES_BY_LEVEL := [
	"ARCHDEMON BOSS",
	"WARDEN ARCHDEMON",
	"DEMONIC REAPER",
	"ABYSSAL DEMONESS",
	"MAGMA GOLEM",
	"DEMONIC KNIGHT",
]
const LEVEL1_CLEAR_CUTSCENE_SCENE := preload("res://level1_clear_cutscene.tscn")
const BOSS_INTRO_CUTSCENE_SCENE := preload("res://boss_intro_cutscene.tscn")
const MAIN_MENU_SCENE_PATH := "res://main_menu.tscn"
const MUSIC_BUS_NAME := &"Music"
const BGM_FADE_DURATION := 0.5
const BGM_DUCK_DURATION := 0.2
const BGM_SILENT_DB := -40.0
const BGM_NORMAL_DB := 0.0
const BGM_PAUSED_DB := -6.0

enum BGMTrack { NONE, NORMAL, BOSS }

const DEFAULT_KEY_BINDINGS := {
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"attack": [KEY_J, KEY_Z],
	"dash": [KEY_SPACE],
	"interact": [KEY_E, KEY_F],
}

const DEFAULT_MOUSE_BINDINGS := {
	"attack": [MOUSE_BUTTON_LEFT],
}

const ACTION_LABELS := [
	{"action": &"move_up", "label": "Move Up"},
	{"action": &"move_down", "label": "Move Down"},
	{"action": &"move_left", "label": "Move Left"},
	{"action": &"move_right", "label": "Move Right"},
	{"action": &"attack", "label": "Attack"},
	{"action": &"dash", "label": "Dash"},
	{"action": &"interact", "label": "Interact / Open Chest"},
]

@onready var hearts_row: HBoxContainer = $HeartBarPanel/HeartsRow
@onready var status_panel: PanelContainer = $StatusPanel
@onready var room_name_label: Label = $StatusPanel/VBox/RoomNameLabel
@onready var progress_label: Label = $StatusPanel/VBox/ProgressLabel

@onready var controls_popup: PanelContainer = $ControlsPopup
@onready var controls_label: Label = $ControlsPopup/ControlsLabel
@onready var minimap_panel: PanelContainer = $MinimapPanel
@onready var minimap: DungeonMinimap = $MinimapPanel/Minimap
@onready var banner_label: Label = $RoomBannerLabel

@onready var boss_panel: PanelContainer = $BossHealthPanel
@onready var boss_name_label: Label = $BossHealthPanel/VBox/BossNameLabel
@onready var boss_bar: ProgressBar = $BossHealthPanel/VBox/BossBar

@onready var start_menu_overlay: ColorRect = $StartMenuOverlay
@onready var start_button: Button = $StartMenuOverlay/CenterBox/VBox/StartButton

@onready var pause_overlay: ColorRect = $PauseOverlay
@onready var pause_card: PanelContainer = $PauseOverlay/CenterBox/PauseCard
@onready var resume_button: Button = $PauseOverlay/CenterBox/PauseCard/MarginContainer/VBox/ButtonsVBox/ResumeButton
@onready var pause_settings_button: Button = $PauseOverlay/CenterBox/PauseCard/MarginContainer/VBox/ButtonsVBox/SettingsButton
@onready var pause_new_map_button: Button = $PauseOverlay/CenterBox/PauseCard/MarginContainer/VBox/ButtonsVBox/NewMapButton
@onready var pause_menu_button: Button = $PauseOverlay/CenterBox/PauseCard/MarginContainer/VBox/ButtonsVBox/MenuButton

@onready var pause_settings_panel: PanelContainer = $PauseOverlay/CenterBox/PauseSettingsPanel
@onready var master_slider: HSlider = $PauseOverlay/CenterBox/PauseSettingsPanel/MarginContainer/VBoxContainer/AudioSection/MasterRow/MasterSlider
@onready var master_value_label: Label = $PauseOverlay/CenterBox/PauseSettingsPanel/MarginContainer/VBoxContainer/AudioSection/MasterRow/MasterValueLabel
@onready var music_slider: HSlider = $PauseOverlay/CenterBox/PauseSettingsPanel/MarginContainer/VBoxContainer/AudioSection/MusicRow/MusicSlider
@onready var music_value_label: Label = $PauseOverlay/CenterBox/PauseSettingsPanel/MarginContainer/VBoxContainer/AudioSection/MusicRow/MusicValueLabel
@onready var sfx_slider: HSlider = $PauseOverlay/CenterBox/PauseSettingsPanel/MarginContainer/VBoxContainer/AudioSection/SFXRow/SFXSlider
@onready var sfx_value_label: Label = $PauseOverlay/CenterBox/PauseSettingsPanel/MarginContainer/VBoxContainer/AudioSection/SFXRow/SFXValueLabel
@onready var mute_toggle: CheckButton = $PauseOverlay/CenterBox/PauseSettingsPanel/MarginContainer/VBoxContainer/AudioSection/MuteRow/MuteToggle
@onready var controls_list: VBoxContainer = $PauseOverlay/CenterBox/PauseSettingsPanel/MarginContainer/VBoxContainer/ControlsSection/ControlsScroll/ControlsList
@onready var reset_controls_button: Button = $PauseOverlay/CenterBox/PauseSettingsPanel/MarginContainer/VBoxContainer/ControlsSection/ControlsHeaderRow/ResetControlsButton
@onready var settings_back_button: Button = $PauseOverlay/CenterBox/PauseSettingsPanel/MarginContainer/VBoxContainer/BackButton

@onready var game_over_overlay: ColorRect = $GameOverOverlay
@onready var game_over_new_map_button: Button = $GameOverOverlay/CenterBox/LoseCard/MarginContainer/VBox/ButtonsRow/NewMapButton
@onready var game_over_menu_button: Button = $GameOverOverlay/CenterBox/LoseCard/MarginContainer/VBox/ButtonsRow/MenuButton

@onready var win_overlay: ColorRect = $WinOverlay
@onready var win_title: Label = $WinOverlay/CenterBox/WinCard/MarginContainer/VBox/Title
@onready var win_subtitle: Label = $WinOverlay/CenterBox/WinCard/MarginContainer/VBox/Subtitle
@onready var next_level_button: Button = $WinOverlay/CenterBox/WinCard/MarginContainer/VBox/ButtonsRow/NextLevelButton
@onready var play_again_button: Button = $WinOverlay/CenterBox/WinCard/MarginContainer/VBox/ButtonsRow/PlayAgainButton
@onready var win_menu_button: Button = $WinOverlay/CenterBox/WinCard/MarginContainer/VBox/ButtonsRow/MenuButton

@onready var normal_bgm_player: AudioStreamPlayer = $NormalBGMPlayer
@onready var boss_bgm_player: AudioStreamPlayer = $BossBGMPlayer

var _total_combat_rooms: int = 0
var _cleared_combat_rooms: int = 0
var _enemies_remaining: int = 0
var _current_level: int = 1
var _game_ended: bool = false
var _in_menu: bool = true
var _banner_tween: Tween = null
var _master_bus_idx: int = 0
var _music_bus_idx: int = -1
var _sfx_bus_idx: int = -1
var _rebinding_action: StringName = &""
var _action_buttons: Dictionary = {}
var _active_bgm: BGMTrack = BGMTrack.NONE
var _bgm_tween: Tween = null
var _level1_clear_cutscene: Control = null
var _boss_intro_cutscene: Control = null
var _boss_intro_played: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	if game_over_overlay:
		game_over_overlay.visible = false
	if win_overlay:
		win_overlay.visible = false
	if pause_overlay:
		pause_overlay.visible = false
	if pause_settings_panel:
		pause_settings_panel.visible = false
	if pause_card:
		pause_card.visible = true
	if controls_popup:
		controls_popup.visible = false
	if OS.is_debug_build() and controls_label:
		controls_label.text += "\n• [Ctrl+1-6] Jump directly to a level"
	if boss_panel:
		boss_panel.visible = false
	if banner_label:
		banner_label.modulate.a = 0.0
	if start_menu_overlay:
		start_menu_overlay.visible = false
	_in_menu = false
	get_tree().paused = false

	_setup_audio_buses()
	_setup_bgm_players()
	_sync_audio_ui()
	_play_normal_bgm_immediate()

	if start_button:
		start_button.pressed.connect(_on_start_pressed)
	if resume_button:
		resume_button.pressed.connect(_on_resume_pressed)
	if pause_settings_button:
		pause_settings_button.pressed.connect(_on_pause_settings_pressed)
	if pause_new_map_button:
		pause_new_map_button.pressed.connect(_on_new_map_pressed)
	if pause_menu_button:
		pause_menu_button.pressed.connect(_on_open_menu_pressed)
	if settings_back_button:
		settings_back_button.pressed.connect(_on_pause_settings_back_pressed)
	if master_slider:
		master_slider.value_changed.connect(_on_master_volume_changed)
	if music_slider:
		music_slider.value_changed.connect(_on_music_volume_changed)
	if sfx_slider:
		sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	if mute_toggle:
		mute_toggle.toggled.connect(_on_mute_toggled)
	if reset_controls_button:
		reset_controls_button.pressed.connect(_on_reset_controls_pressed)
	if game_over_new_map_button:
		game_over_new_map_button.pressed.connect(_on_new_map_pressed)
	if game_over_menu_button:
		game_over_menu_button.pressed.connect(_on_open_menu_pressed)
	if play_again_button:
		play_again_button.pressed.connect(_on_new_map_pressed)
	if next_level_button:
		next_level_button.pressed.connect(_on_next_level_pressed)
	if win_menu_button:
		win_menu_button.pressed.connect(_on_open_menu_pressed)

	_level1_clear_cutscene = LEVEL1_CLEAR_CUTSCENE_SCENE.instantiate()
	if _level1_clear_cutscene:
		_level1_clear_cutscene.visible = false
		add_child(_level1_clear_cutscene)
		if _level1_clear_cutscene.has_signal(&"cutscene_finished"):
			_level1_clear_cutscene.cutscene_finished.connect(_on_level1_clear_cutscene_finished)

	_boss_intro_cutscene = BOSS_INTRO_CUTSCENE_SCENE.instantiate()
	if _boss_intro_cutscene:
		_boss_intro_cutscene.visible = false
		add_child(_boss_intro_cutscene)
		if _boss_intro_cutscene.has_signal(&"cutscene_finished"):
			_boss_intro_cutscene.cutscene_finished.connect(_on_boss_intro_cutscene_finished)

func _unhandled_input(event: InputEvent) -> void:
	if _rebinding_action != &"":
		if event is InputEventKey and event.pressed and not event.echo:
			get_viewport().set_input_as_handled()
			if event.physical_keycode == KEY_ESCAPE:
				_cancel_rebind()
				return
			_apply_rebind(_rebinding_action, event)
			return
		elif event is InputEventMouseButton and event.pressed:
			get_viewport().set_input_as_handled()
			_apply_rebind(_rebinding_action, event)
			return

	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed:
		var debug_level := 0
		match event.physical_keycode:
			KEY_1:
				debug_level = 1
			KEY_2:
				debug_level = 2
			KEY_3:
				debug_level = 3
			KEY_4:
				debug_level = 4
			KEY_5:
				debug_level = 5
			KEY_6:
				debug_level = 6
		if debug_level > 0:
			get_viewport().set_input_as_handled()
			_close_overlays_and_unpause()
			debug_level_requested.emit(debug_level)
			return

	if _in_menu or _game_ended or (_boss_intro_cutscene and _boss_intro_cutscene.visible):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			if pause_overlay and pause_overlay.visible and pause_settings_panel and pause_settings_panel.visible:
				get_viewport().set_input_as_handled()
				_on_pause_settings_back_pressed()
			else:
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
	_current_level = int(info.get("level", 1))
	_boss_intro_played = false
	_play_normal_bgm_immediate()
	_total_combat_rooms = int(info.get("combat_room_count", 0))
	_cleared_combat_rooms = 0
	_enemies_remaining = int(info.get("enemy_count", 0))

	if boss_panel:
		boss_panel.visible = false
	if room_name_label:
		room_name_label.text = String(info.get("start_room_name", "Entrance Hall"))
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
			boss_name_label.text = BOSS_NAMES_BY_LEVEL[clampi(_current_level - 1, 0, BOSS_NAMES_BY_LEVEL.size() - 1)]
		if boss_bar:
			var boss_health: int = BOSS_HEALTH_BY_LEVEL[clampi(_current_level - 1, 0, BOSS_HEALTH_BY_LEVEL.size() - 1)]
			boss_bar.max_value = boss_health
			boss_bar.value = boss_health
		if _current_level == 1 and not _boss_intro_played and _boss_intro_cutscene and _boss_intro_cutscene.has_method(&"start_cutscene"):
			_boss_intro_played = true
			_fade_out_all_bgm()
			get_tree().paused = true
			_boss_intro_cutscene.start_cutscene()
		else:
			_crossfade_to(BGMTrack.BOSS)
	elif room_data.get("kind", 0) != DungeonGenerator.RoomKind.BOSS:
		_crossfade_to(BGMTrack.NORMAL)

func _on_boss_intro_cutscene_finished() -> void:
	get_tree().paused = false
	_crossfade_to(BGMTrack.BOSS)

func on_room_cleared(room_data: Dictionary) -> void:
	if room_data.get("kind", 0) != DungeonGenerator.RoomKind.ENTRANCE:
		_cleared_combat_rooms += 1
		_refresh_progress_label()
		show_banner("ROOM CLEARED!", Color(0.45, 0.95, 0.55))
	if minimap:
		minimap.refresh()
	if room_data.get("kind", 0) == DungeonGenerator.RoomKind.BOSS:
		if boss_panel:
			boss_panel.visible = false
		_fade_out_all_bgm()

func on_enemy_health_changed(enemy: Enemy, cur_hp: int, max_hp: int) -> void:
	if not enemy.is_boss or not boss_panel:
		return
	boss_panel.visible = cur_hp > 0
	if cur_hp <= 0:
		_fade_out_all_bgm()
	if boss_name_label:
		boss_name_label.text = BOSS_NAMES_BY_LEVEL[clampi(_current_level - 1, 0, BOSS_NAMES_BY_LEVEL.size() - 1)]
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
		_fade_out_all_bgm()
		if boss_panel:
			boss_panel.visible = false
		get_tree().paused = true
		if _current_level == 1 and _level1_clear_cutscene and _level1_clear_cutscene.has_method(&"start_cutscene"):
			_level1_clear_cutscene.start_cutscene()
		else:
			_show_win_overlay()

func _on_level1_clear_cutscene_finished() -> void:
	_show_win_overlay()

func _show_win_overlay() -> void:
	if win_title:
		win_title.text = "CAMPAIGN VICTORY!" if _current_level >= MAX_LEVEL else ("LEVEL %d CLEARED" % _current_level)
	if win_subtitle:
		win_subtitle.text = "Conquered all 6 dungeon levels!" if _current_level >= MAX_LEVEL else ("Cleared all %d dungeon rooms!" % _total_combat_rooms)
	if next_level_button:
		next_level_button.visible = _current_level < MAX_LEVEL
	if win_overlay:
		win_overlay.visible = true
	if has_node("/root/SFX"):
		get_node("/root/SFX").play("stage_clear")
	get_tree().paused = true

func _on_next_level_pressed() -> void:
	if _current_level >= MAX_LEVEL:
		return
	SFX.play("ui_countdown_go")
	_close_overlays_and_unpause()
	_play_normal_bgm_immediate()
	next_level_requested.emit()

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
		progress_label.text = "Lv %d  •  Cleared: %d / %d  •  Enemies: %d" % [_current_level, _cleared_combat_rooms, _total_combat_rooms, _enemies_remaining]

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
	_fade_out_all_bgm()
	if boss_panel:
		boss_panel.visible = false
	if game_over_overlay:
		game_over_overlay.visible = true
	SFX.play("game_over")
	get_tree().paused = true

func _on_start_pressed() -> void:
	SFX.play("ui_countdown_go")
	_close_overlays_and_unpause()
	start_game_requested.emit()

func _toggle_pause() -> void:
	if not pause_overlay:
		return
	_cancel_rebind()
	var will_pause := not pause_overlay.visible
	if will_pause:
		SFX.play("ui_popup_in")
	pause_overlay.visible = will_pause
	if pause_card:
		pause_card.visible = true
	if pause_settings_panel:
		pause_settings_panel.visible = false
	get_tree().paused = will_pause
	_duck_active_bgm(will_pause)
	if will_pause and resume_button:
		resume_button.grab_focus()

func _on_resume_pressed() -> void:
	_cancel_rebind()
	if pause_settings_panel:
		pause_settings_panel.visible = false
	if pause_card:
		pause_card.visible = true
	if pause_overlay:
		pause_overlay.visible = false
	get_tree().paused = false
	_duck_active_bgm(false)

func _on_pause_settings_pressed() -> void:
	SFX.play("ui_popup_in")
	_sync_audio_ui()
	_build_controls_list()
	if pause_card:
		pause_card.visible = false
	if pause_settings_panel:
		pause_settings_panel.visible = true
	if settings_back_button:
		settings_back_button.grab_focus()

func _on_pause_settings_back_pressed() -> void:
	SFX.play("ui_back")
	_cancel_rebind()
	if pause_settings_panel:
		pause_settings_panel.visible = false
	if pause_card:
		pause_card.visible = true
	if pause_settings_button:
		pause_settings_button.grab_focus()

func _on_new_map_pressed() -> void:
	_cancel_rebind()
	_close_overlays_and_unpause()
	_play_normal_bgm_immediate()
	restart_requested.emit()

func _on_open_menu_pressed() -> void:
	_cancel_rebind()
	_stop_all_bgm_immediate()
	if _level1_clear_cutscene and _level1_clear_cutscene.has_method(&"stop_cutscene"):
		_level1_clear_cutscene.stop_cutscene()
	if _boss_intro_cutscene and _boss_intro_cutscene.has_method(&"stop_cutscene"):
		_boss_intro_cutscene.stop_cutscene()
	_game_ended = false
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)

func _close_overlays_and_unpause() -> void:
	_in_menu = false
	if _level1_clear_cutscene and _level1_clear_cutscene.has_method(&"stop_cutscene"):
		_level1_clear_cutscene.stop_cutscene()
	if _boss_intro_cutscene and _boss_intro_cutscene.has_method(&"stop_cutscene"):
		_boss_intro_cutscene.stop_cutscene()
	if start_menu_overlay:
		start_menu_overlay.visible = false
	if pause_settings_panel:
		pause_settings_panel.visible = false
	if pause_card:
		pause_card.visible = true
	if pause_overlay:
		pause_overlay.visible = false
	if game_over_overlay:
		game_over_overlay.visible = false
	if win_overlay:
		win_overlay.visible = false
	get_tree().paused = false

func _setup_audio_buses() -> void:
	_master_bus_idx = AudioServer.get_bus_index(&"Master")
	if _master_bus_idx < 0:
		_master_bus_idx = 0

	_music_bus_idx = AudioServer.get_bus_index(MUSIC_BUS_NAME)
	if _music_bus_idx < 0:
		_music_bus_idx = AudioServer.bus_count
		AudioServer.add_bus(_music_bus_idx)
		AudioServer.set_bus_name(_music_bus_idx, MUSIC_BUS_NAME)
		AudioServer.set_bus_send(_music_bus_idx, &"Master")

	_sfx_bus_idx = AudioServer.get_bus_index(&"SFX")
	if _sfx_bus_idx < 0:
		_sfx_bus_idx = AudioServer.bus_count
		AudioServer.add_bus(_sfx_bus_idx)
		AudioServer.set_bus_name(_sfx_bus_idx, &"SFX")
		AudioServer.set_bus_send(_sfx_bus_idx, &"Master")

func _setup_bgm_players() -> void:
	var bus_name: StringName = MUSIC_BUS_NAME if AudioServer.get_bus_index(MUSIC_BUS_NAME) >= 0 else &"Master"
	for player in [normal_bgm_player, boss_bgm_player]:
		if not player:
			continue
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		player.bus = bus_name
		if player.stream is AudioStreamMP3:
			player.stream.loop = true
	if normal_bgm_player and not normal_bgm_player.finished.is_connected(_on_normal_bgm_finished):
		normal_bgm_player.finished.connect(_on_normal_bgm_finished)
	if boss_bgm_player and not boss_bgm_player.finished.is_connected(_on_boss_bgm_finished):
		boss_bgm_player.finished.connect(_on_boss_bgm_finished)

func _kill_bgm_tween() -> void:
	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_tween = null

func _target_bgm_db() -> float:
	return BGM_PAUSED_DB if get_tree().paused else BGM_NORMAL_DB

func _play_normal_bgm_immediate() -> void:
	_kill_bgm_tween()
	_active_bgm = BGMTrack.NORMAL
	if boss_bgm_player:
		boss_bgm_player.stop()
		boss_bgm_player.volume_db = BGM_SILENT_DB
	if normal_bgm_player:
		normal_bgm_player.volume_db = _target_bgm_db()
		if not normal_bgm_player.playing:
			normal_bgm_player.play()

func _crossfade_to(target: BGMTrack) -> void:
	if _active_bgm == target:
		return
	_kill_bgm_tween()
	_active_bgm = target

	var incoming: AudioStreamPlayer = boss_bgm_player if target == BGMTrack.BOSS else normal_bgm_player
	var outgoing: AudioStreamPlayer = normal_bgm_player if target == BGMTrack.BOSS else boss_bgm_player
	var dest_db: float = _target_bgm_db()

	_bgm_tween = create_tween()
	_bgm_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_bgm_tween.set_parallel(true)

	if incoming:
		incoming.volume_db = BGM_SILENT_DB
		incoming.play()
		_bgm_tween.tween_property(incoming, "volume_db", dest_db, BGM_FADE_DURATION)

	if outgoing and outgoing.playing:
		_bgm_tween.tween_property(outgoing, "volume_db", BGM_SILENT_DB, BGM_FADE_DURATION)
		_bgm_tween.chain().tween_callback(outgoing.stop)

func _fade_out_all_bgm() -> void:
	if _active_bgm == BGMTrack.NONE:
		return
	_kill_bgm_tween()
	_active_bgm = BGMTrack.NONE

	var any_playing := false
	_bgm_tween = create_tween()
	_bgm_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_bgm_tween.set_parallel(true)

	for player in [normal_bgm_player, boss_bgm_player]:
		if player and player.playing:
			any_playing = true
			_bgm_tween.tween_property(player, "volume_db", BGM_SILENT_DB, BGM_FADE_DURATION)

	if any_playing:
		_bgm_tween.chain().tween_callback(_stop_all_bgm_immediate)
	else:
		_kill_bgm_tween()

func _stop_all_bgm_immediate() -> void:
	_kill_bgm_tween()
	_active_bgm = BGMTrack.NONE
	if normal_bgm_player:
		normal_bgm_player.stop()
	if boss_bgm_player:
		boss_bgm_player.stop()

func _duck_active_bgm(paused: bool) -> void:
	if _game_ended or _active_bgm == BGMTrack.NONE:
		return
	var active_player: AudioStreamPlayer = boss_bgm_player if _active_bgm == BGMTrack.BOSS else normal_bgm_player
	if not active_player or not active_player.playing:
		return
	_kill_bgm_tween()
	_bgm_tween = create_tween()
	_bgm_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var target_db: float = BGM_PAUSED_DB if paused else BGM_NORMAL_DB
	_bgm_tween.tween_property(active_player, "volume_db", target_db, BGM_DUCK_DURATION)

func _on_normal_bgm_finished() -> void:
	if _active_bgm == BGMTrack.NORMAL and normal_bgm_player and is_inside_tree():
		normal_bgm_player.play()

func _on_boss_bgm_finished() -> void:
	if _active_bgm == BGMTrack.BOSS and boss_bgm_player and is_inside_tree():
		boss_bgm_player.play()

func _sync_audio_ui() -> void:
	if not master_slider or not music_slider or not mute_toggle:
		return
	var master_linear := db_to_linear(AudioServer.get_bus_volume_db(_master_bus_idx))
	master_slider.set_value_no_signal(clampf(master_linear, 0.0, 1.0))
	if master_value_label:
		master_value_label.text = "%d%%" % roundi(master_slider.value * 100.0)

	var music_linear := db_to_linear(AudioServer.get_bus_volume_db(_music_bus_idx))
	music_slider.set_value_no_signal(clampf(music_linear, 0.0, 1.0))
	if music_value_label:
		music_value_label.text = "%d%%" % roundi(music_slider.value * 100.0)

	if sfx_slider and _sfx_bus_idx >= 0:
		var sfx_linear := db_to_linear(AudioServer.get_bus_volume_db(_sfx_bus_idx))
		sfx_slider.set_value_no_signal(clampf(sfx_linear, 0.0, 1.0))
		if sfx_value_label:
			sfx_value_label.text = "%d%%" % roundi(sfx_slider.value * 100.0)

	mute_toggle.set_pressed_no_signal(AudioServer.is_bus_mute(_master_bus_idx))

func _set_bus_linear_volume(bus_idx: int, linear_value: float) -> void:
	if bus_idx < 0:
		return
	if linear_value <= 0.001:
		AudioServer.set_bus_volume_db(bus_idx, -80.0)
	else:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(linear_value))

func _on_master_volume_changed(value: float) -> void:
	_set_bus_linear_volume(_master_bus_idx, value)
	if master_value_label:
		master_value_label.text = "%d%%" % roundi(value * 100.0)

func _on_music_volume_changed(value: float) -> void:
	_set_bus_linear_volume(_music_bus_idx, value)
	if music_value_label:
		music_value_label.text = "%d%%" % roundi(value * 100.0)

func _on_sfx_volume_changed(value: float) -> void:
	_set_bus_linear_volume(_sfx_bus_idx, value)
	if sfx_value_label:
		sfx_value_label.text = "%d%%" % roundi(value * 100.0)
	SFX.play_sample()

func _on_mute_toggled(toggled_on: bool) -> void:
	AudioServer.set_bus_mute(_master_bus_idx, toggled_on)

func _build_controls_list() -> void:
	if not controls_list:
		return
	for child in controls_list.get_children():
		child.queue_free()
	_action_buttons.clear()

	for entry in ACTION_LABELS:
		var action: StringName = entry["action"]
		var label_text: String = entry["label"]

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 12)

		var name_label := Label.new()
		name_label.text = label_text
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 14)
		name_label.add_theme_color_override("font_color", Color(0.88, 0.86, 0.80, 1.0))
		row.add_child(name_label)

		var bind_button := Button.new()
		bind_button.custom_minimum_size = Vector2(210, 30)
		bind_button.text = _format_action_events(action)
		bind_button.tooltip_text = "Click to rebind %s" % label_text
		bind_button.add_theme_font_size_override("font_size", 13)
		bind_button.pressed.connect(_on_rebind_button_pressed.bind(action))
		row.add_child(bind_button)

		_action_buttons[action] = bind_button
		controls_list.add_child(row)

	var static_hints := [
		{"name": "Pause / Menu", "keys": "Esc"},
		{"name": "Controls Overlay (In-Game)", "keys": "H"},
	]
	for hint in static_hints:
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 12)

		var name_label := Label.new()
		name_label.text = hint["name"]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 14)
		name_label.add_theme_color_override("font_color", Color(0.70, 0.72, 0.78, 1.0))
		row.add_child(name_label)

		var key_label := Label.new()
		key_label.custom_minimum_size = Vector2(210, 28)
		key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key_label.text = hint["keys"]
		key_label.add_theme_font_size_override("font_size", 13)
		key_label.add_theme_color_override("font_color", Color(0.65, 0.68, 0.75, 1.0))
		row.add_child(key_label)

		controls_list.add_child(row)

func _format_action_events(action: StringName) -> String:
	if not InputMap.has_action(action):
		return "Unbound"
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		return "Unbound"

	var names: Array[String] = []
	for ev in events:
		if ev is InputEventKey:
			var code: Key = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
			names.append(OS.get_keycode_string(code))
		elif ev is InputEventMouseButton:
			names.append(_mouse_button_name(ev.button_index))
		else:
			names.append(ev.as_text())
	return ", ".join(names)

func _mouse_button_name(button_index: MouseButton) -> String:
	match button_index:
		MOUSE_BUTTON_LEFT:
			return "Left Click"
		MOUSE_BUTTON_RIGHT:
			return "Right Click"
		MOUSE_BUTTON_MIDDLE:
			return "Middle Click"
		_:
			return "Mouse %d" % button_index

func _on_rebind_button_pressed(action: StringName) -> void:
	if _rebinding_action != &"":
		_cancel_rebind()
	_rebinding_action = action
	var btn: Button = _action_buttons.get(action)
	if btn:
		btn.text = "Press key/mouse... (Esc cancel)"

func _cancel_rebind() -> void:
	if _rebinding_action == &"":
		return
	var prev_action := _rebinding_action
	_rebinding_action = &""
	var btn: Button = _action_buttons.get(prev_action)
	if btn:
		btn.text = _format_action_events(prev_action)

func _apply_rebind(action: StringName, event: InputEvent) -> void:
	InputMap.action_erase_events(action)
	var new_event: InputEvent
	if event is InputEventKey:
		var key_ev := InputEventKey.new()
		key_ev.physical_keycode = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		new_event = key_ev
	elif event is InputEventMouseButton:
		var mouse_ev := InputEventMouseButton.new()
		mouse_ev.button_index = event.button_index
		new_event = mouse_ev

	if new_event:
		InputMap.action_add_event(action, new_event)

	_rebinding_action = &""
	var btn: Button = _action_buttons.get(action)
	if btn:
		btn.text = _format_action_events(action)

func _on_reset_controls_pressed() -> void:
	_cancel_rebind()
	for action_name in DEFAULT_KEY_BINDINGS:
		var action := StringName(action_name)
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action)
		var key_list: Array = DEFAULT_KEY_BINDINGS.get(action_name, [])
		for key in key_list:
			var key_ev := InputEventKey.new()
			key_ev.physical_keycode = key
			InputMap.action_add_event(action, key_ev)
		var mouse_list: Array = DEFAULT_MOUSE_BINDINGS.get(action_name, [])
		for btn in mouse_list:
			var mouse_ev := InputEventMouseButton.new()
			mouse_ev.button_index = btn
			InputMap.action_add_event(action, mouse_ev)
	_build_controls_list()
