extends CanvasLayer
class_name GameHUD

signal start_game_requested
signal restart_requested
signal next_level_requested
signal debug_level_requested(level: int)
signal debug_boss_warp_requested(level: int)
signal boss_reward_claimed(ability_id: String)
signal element_selected(element_id: String)
signal level6_portal_ready
signal level6_portal_entered
signal level7_portal_ready

const ENABLE_DEBUG_BOSS_WARP := true
const HEART_FULL := preload("res://assets/ui/heart_full.png")
const HEART_EMPTY := preload("res://assets/ui/heart_empty.png")
const FULL_SWORDS_TEX := preload("res://sprites/weapons/full_swords.png")
const MAX_LEVEL := 7
const BOSS_HEALTH_BY_LEVEL := [300, 405, 525, 660, 810, 975, 2400]
const BOSS_NAMES_BY_LEVEL := [
	"ARCHDEMON BOSS",
	"WARDEN ARCHDEMON",
	"DEMONIC REAPER",
	"ABYSSAL DEMONESS",
	"MAGMA GOLEM",
	"DEMONIC KNIGHT",
	"DEMON SLIME (FINAL BOSS)",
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
@onready var shield_panel: PanelContainer = $ShieldPanel
@onready var shield_label: Label = $ShieldPanel/VBox/ShieldLabel
@onready var shield_bar: ProgressBar = $ShieldPanel/VBox/ShieldBar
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

@onready var boss_reward_overlay: ColorRect = $BossRewardOverlay
@onready var reward_ability_title: Label = $BossRewardOverlay/CenterBox/RewardCard/MarginContainer/VBox/AbilityTitleLabel
@onready var reward_sword_icon: TextureRect = $BossRewardOverlay/CenterBox/RewardCard/MarginContainer/VBox/SwordPreviewRow/SwordIconRect
@onready var reward_description: Label = $BossRewardOverlay/CenterBox/RewardCard/MarginContainer/VBox/DescriptionLabel
@onready var reward_claim_button: Button = $BossRewardOverlay/CenterBox/RewardCard/MarginContainer/VBox/ClaimButton

@onready var element_select_overlay: ColorRect = $ElementSelectOverlay
@onready var element_select_header: Label = $ElementSelectOverlay/CenterBox/SelectCard/MarginContainer/VBox/HeaderLabel
@onready var element_cards_row: HBoxContainer = $ElementSelectOverlay/CenterBox/SelectCard/MarginContainer/VBox/ElementCardsRow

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
var _warlock_intro_played: bool = false
var _warlock_defeat_played: bool = false
var _demonslime_clear_played: bool = false
var _level3_clear_played: bool = false
var _level6_clear_played: bool = false
var _portal_prompt_overlay: ColorRect = null
var _portal_prompt_title: Label = null
var _portal_prompt_body: Label = null
var _portal_enter_button: Button = null
var _portal_stay_button: Button = null
var _boss_reward_active: bool = false
var _pending_boss_chest: bool = false
var _element_select_active: bool = false
var _pending_reward_ability: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	if game_over_overlay:
		game_over_overlay.visible = false
	if win_overlay:
		win_overlay.visible = false
	if boss_reward_overlay:
		boss_reward_overlay.visible = false
	if element_select_overlay:
		element_select_overlay.visible = false
	if shield_panel:
		shield_panel.visible = false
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
	if reward_claim_button:
		reward_claim_button.pressed.connect(_on_boss_reward_claim_pressed)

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

	_build_portal_prompt_overlay()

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

	if event is InputEventKey and event.pressed and not event.echo and event.shift_pressed and (event.physical_keycode == KEY_Z or event.physical_keycode == KEY_G):
		get_viewport().set_input_as_handled()
		var p := get_tree().get_first_node_in_group("player")
		if p and p.has_method("toggle_god_mode"):
			var enabled: bool = p.toggle_god_mode()
			show_banner("GOD MODE: ON" if enabled else "GOD MODE: OFF", Color(1.0, 0.86, 0.25) if enabled else Color(0.75, 0.8, 0.9))
		return

	if ENABLE_DEBUG_BOSS_WARP and event is InputEventKey and event.pressed and not event.echo and event.shift_pressed:
		var warp_level := 0
		match event.physical_keycode:
			KEY_1:
				warp_level = 1
			KEY_2:
				warp_level = 2
			KEY_3:
				warp_level = 3
			KEY_4:
				warp_level = 4
			KEY_5:
				warp_level = 5
			KEY_6:
				warp_level = 6
			KEY_7:
				warp_level = 7
		if warp_level > 0:
			get_viewport().set_input_as_handled()
			_close_overlays_and_unpause()
			debug_boss_warp_requested.emit(warp_level)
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
			KEY_7:
				debug_level = 7
		if debug_level > 0:
			get_viewport().set_input_as_handled()
			_close_overlays_and_unpause()
			debug_level_requested.emit(debug_level)
			return

	if _portal_prompt_overlay and _portal_prompt_overlay.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_on_portal_stay_pressed()
		return

	if _in_menu or _game_ended or _boss_reward_active or _element_select_active or (_boss_intro_cutscene and _boss_intro_cutscene.visible):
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
	if not player.shield_changed.is_connected(_on_player_shield_changed):
		player.shield_changed.connect(_on_player_shield_changed)
	if not player.died.is_connected(_on_player_died):
		player.died.connect(_on_player_died)
	_on_player_health_changed(player.hearts, player.max_hearts)
	_on_player_shield_changed(player.shield, player.max_shield)

func set_dungeon_info(info: Dictionary) -> void:
	_game_ended = false
	_boss_reward_active = false
	_pending_boss_chest = false
	_element_select_active = false
	_pending_reward_ability = ""
	if element_select_overlay:
		element_select_overlay.visible = false
	_current_level = int(info.get("level", 1))
	_boss_intro_played = false
	_warlock_intro_played = false
	_warlock_defeat_played = false
	_demonslime_clear_played = false
	_level3_clear_played = false
	_level6_clear_played = false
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
	if room_data.get("kind", 0) != DungeonGenerator.RoomKind.ENTRANCE or _current_level == 7:
		show_banner(rname.to_upper(), Color(0.95, 0.82, 0.35))
	if _current_level == 7 and room_data.get("kind", 0) == DungeonGenerator.RoomKind.ENTRANCE and not room_data.get("cleared", false):
		if boss_panel:
			boss_panel.visible = true
		if boss_name_label:
			boss_name_label.text = "CRIMSON WARLOCK"
		if boss_bar:
			boss_bar.max_value = 1250
			boss_bar.value = 1250
		if not _warlock_intro_played and _boss_intro_cutscene and _boss_intro_cutscene.has_method(&"start_cutscene"):
			_warlock_intro_played = true
			_fade_out_all_bgm()
			get_tree().paused = true
			_boss_intro_cutscene.start_cutscene(7)
		else:
			_crossfade_to(BGMTrack.BOSS)
	elif room_data.get("kind", 0) == DungeonGenerator.RoomKind.BOSS and not room_data.get("cleared", false):
		if boss_panel:
			boss_panel.visible = true
		if boss_name_label:
			boss_name_label.text = BOSS_NAMES_BY_LEVEL[clampi(_current_level - 1, 0, BOSS_NAMES_BY_LEVEL.size() - 1)]
		if boss_bar:
			var boss_health: int = BOSS_HEALTH_BY_LEVEL[clampi(_current_level - 1, 0, BOSS_HEALTH_BY_LEVEL.size() - 1)]
			boss_bar.max_value = boss_health
			boss_bar.value = boss_health
		if _current_level in [1, 3, 4, 5, 6, 7] and not _boss_intro_played and _boss_intro_cutscene and _boss_intro_cutscene.has_method(&"start_cutscene"):
			_boss_intro_played = true
			_fade_out_all_bgm()
			get_tree().paused = true
			_boss_intro_cutscene.start_cutscene(8 if _current_level == 7 else _current_level)
		else:
			_crossfade_to(BGMTrack.BOSS)
	elif room_data.get("kind", 0) != DungeonGenerator.RoomKind.BOSS:
		_crossfade_to(BGMTrack.NORMAL)

func _on_boss_intro_cutscene_finished() -> void:
	get_tree().paused = false
	_crossfade_to(BGMTrack.BOSS)

func on_room_cleared(room_data: Dictionary) -> void:
	if room_data.get("kind", 0) != DungeonGenerator.RoomKind.ENTRANCE or _current_level == 7:
		_cleared_combat_rooms += 1
		_refresh_progress_label()
		if not (_current_level == 7 and room_data.get("kind", 0) == DungeonGenerator.RoomKind.ENTRANCE):
			show_banner("ROOM CLEARED!", Color(0.45, 0.95, 0.55))
	if minimap:
		minimap.refresh()
	if room_data.get("kind", 0) == DungeonGenerator.RoomKind.BOSS or _current_level == 7:
		if boss_panel:
			boss_panel.visible = false
		_fade_out_all_bgm()
	if room_data.get("kind", 0) == DungeonGenerator.RoomKind.BOSS and (_current_level == 3 or _current_level == 6) and not _game_ended:
		var already_played := _level3_clear_played if _current_level == 3 else _level6_clear_played
		if not already_played and _level1_clear_cutscene and _level1_clear_cutscene.has_method(&"start_cutscene"):
			if _current_level == 3:
				_level3_clear_played = true
			else:
				_level6_clear_played = true
			get_tree().paused = true
			_level1_clear_cutscene.start_cutscene(_current_level)
	elif _current_level == 7 and room_data.get("kind", 0) == DungeonGenerator.RoomKind.ENTRANCE and not _warlock_defeat_played and not _game_ended:
		if _level1_clear_cutscene and _level1_clear_cutscene.has_method(&"start_cutscene"):
			_warlock_defeat_played = true
			get_tree().paused = true
			_level1_clear_cutscene.start_cutscene(7)

func on_enemy_health_changed(enemy: Enemy, cur_hp: int, max_hp: int) -> void:
	if not enemy.is_boss or not boss_panel:
		return
	boss_panel.visible = cur_hp > 0
	if cur_hp <= 0:
		_fade_out_all_bgm()
	if boss_name_label:
		if _current_level == 7 and enemy is CrimsonWarlock:
			boss_name_label.text = "CRIMSON WARLOCK"
		else:
			boss_name_label.text = BOSS_NAMES_BY_LEVEL[clampi(_current_level - 1, 0, BOSS_NAMES_BY_LEVEL.size() - 1)]
	if boss_bar:
		boss_bar.max_value = max_hp
		boss_bar.value = cur_hp

func on_enemy_defeated(_enemy: Enemy) -> void:
	if _game_ended:
		return
	_enemies_remaining = maxi(0, _enemies_remaining - 1)
	_refresh_progress_label()

	if _enemies_remaining <= 0:
		if _current_level == 7:
			_fade_out_all_bgm()
			if boss_panel:
				boss_panel.visible = false
			show_banner("BOSS DEFEATED! GRAB THE KEY & FREE THE PRINCESS!", Color(1.0, 0.88, 0.35))
			return
		if _boss_reward_active or _pending_boss_chest:
			if _pending_boss_chest and not _boss_reward_active:
				show_banner("OPEN THE BOSS REWARD CHEST!", Color(0.95, 0.82, 0.35))
			return
		if _current_level == 6:
			if not _level6_clear_played and _level1_clear_cutscene and _level1_clear_cutscene.has_method(&"start_cutscene"):
				_level6_clear_played = true
				_fade_out_all_bgm()
				if boss_panel:
					boss_panel.visible = false
				get_tree().paused = true
				_level1_clear_cutscene.start_cutscene(6)
			else:
				show_banner("ALL ROOMS CLEARED! ENTER THE PORTAL!", Color(0.55, 0.88, 1.0))
			return
		_game_ended = true
		_fade_out_all_bgm()
		if boss_panel:
			boss_panel.visible = false
		get_tree().paused = true
		var should_play_clear := (_current_level == 1) or (_current_level == 3 and not _level3_clear_played) or (_current_level == 6 and not _level6_clear_played)
		if should_play_clear and _level1_clear_cutscene and _level1_clear_cutscene.has_method(&"start_cutscene"):
			if _current_level == 3:
				_level3_clear_played = true
			elif _current_level == 6:
				_level6_clear_played = true
			_level1_clear_cutscene.start_cutscene(_current_level)
		else:
			_show_win_overlay()

func get_enemies_remaining() -> int:
	return _enemies_remaining

func set_pending_boss_chest(pending: bool) -> void:
	_pending_boss_chest = pending

func show_boss_reward_overlay(ability_id: String, level: int) -> void:
	_pending_reward_ability = ability_id
	_boss_reward_active = true
	_fade_out_all_bgm()
	if boss_panel:
		boss_panel.visible = false

	var title_text := ""
	var title_color := Color.WHITE
	var desc_text := ""
	var btn_text := "Claim & Equip"
	var sword_region := Rect2(64, 16, 16, 16)
	var sword_tint := Color.WHITE

	match ability_id:
		"water":
			title_text = "WATER SWORD ABILITY"
			title_color = Color(0.35, 0.8, 1.0, 1.0)
			desc_text = "Tide-forged blade: No knockback; every 3rd-slash wave chills enemies, slowing them by 50% for 2.5s (0 wave damage)."
			sword_region = Rect2(64, 112, 16, 16)
			sword_tint = Color(0.85, 0.96, 1.0, 1.0)
		"fire":
			title_text = "FIRE SWORD ABILITY"
			title_color = Color(1.0, 0.45, 0.2, 1.0)
			desc_text = "Blazing greatsword: Enlarged blade & hitbox, igniting enemies with Burn damage over time."
			sword_region = Rect2(64, 96, 16, 16)
			sword_tint = Color(1.0, 0.78, 0.62, 1.0)
		"earth":
			title_text = "EARTH SWORD ABILITY"
			title_color = Color(0.85, 0.72, 0.35, 1.0)
			desc_text = "Stoneward greatsword: Enlarged blade & hitbox, restores HP on enemy hits, and grants +2 Max Hearts while equipped."
			sword_region = Rect2(64, 16, 16, 16)
			sword_tint = Color(0.85, 0.72, 0.35, 1.0)
			btn_text = "Equip Earth Sword" if level >= MAX_LEVEL else "Claim & Equip"

	if reward_ability_title:
		reward_ability_title.text = title_text
		reward_ability_title.add_theme_color_override("font_color", title_color)
	if reward_description:
		reward_description.text = desc_text
	if reward_claim_button:
		reward_claim_button.text = btn_text
	if reward_sword_icon:
		var atlas := AtlasTexture.new()
		atlas.atlas = FULL_SWORDS_TEX
		atlas.region = sword_region
		reward_sword_icon.texture = atlas
		reward_sword_icon.modulate = sword_tint

	if boss_reward_overlay:
		boss_reward_overlay.visible = true
	if has_node("/root/SFX"):
		get_node("/root/SFX").play("stage_clear")
	get_tree().paused = true
	if reward_claim_button:
		reward_claim_button.grab_focus()

func _on_boss_reward_claim_pressed() -> void:
	if not _boss_reward_active:
		return
	var claimed_id := _pending_reward_ability
	_pending_reward_ability = ""
	_boss_reward_active = false
	if boss_reward_overlay:
		boss_reward_overlay.visible = false
	SFX.play("ui_countdown_go")
	get_tree().paused = false
	boss_reward_claimed.emit(claimed_id)

func complete_level_after_boss_reward() -> void:
	if _game_ended:
		return
	_game_ended = true
	_fade_out_all_bgm()
	if boss_panel:
		boss_panel.visible = false
	_show_win_overlay()

func on_princess_rescued() -> void:
	if _game_ended:
		return
	if _current_level == 7 and not _demonslime_clear_played and _level1_clear_cutscene and _level1_clear_cutscene.has_method(&"start_cutscene"):
		_demonslime_clear_played = true
		_fade_out_all_bgm()
		if boss_panel:
			boss_panel.visible = false
		get_tree().paused = true
		_level1_clear_cutscene.start_cutscene(8)
		return
	complete_level7_victory()

func complete_level7_victory() -> void:
	if _game_ended:
		return
	_game_ended = true
	_fade_out_all_bgm()
	if boss_panel:
		boss_panel.visible = false
	_show_win_overlay()
	if win_subtitle:
		win_subtitle.text = "You defeated the Demon Slime and rescued the Princess!"

func complete_final_level_victory() -> void:
	complete_level_after_boss_reward()

func resume_bgm_after_reward() -> void:
	_play_normal_bgm_immediate()

func show_element_select_overlay(unlocked_elements: Array[String], current_active: String, level: int) -> void:
	if not element_select_overlay or not element_cards_row:
		return

	var elemental_choices: Array[String] = []
	for elem_id in unlocked_elements:
		if elem_id == "water" or elem_id == "fire" or elem_id == "earth":
			elemental_choices.append(elem_id)
	if elemental_choices.size() < 2:
		return

	_element_select_active = true
	if element_select_header:
		element_select_header.text = "STAGE %d • PREPARE FOR BATTLE" % level
	for child in element_cards_row.get_children():
		child.queue_free()

	var element_meta := {
		"water": {
			"title": "Water Sword",
			"traits": "• 3rd Slash: Ice Wave\n• Slows enemies (No knockback)",
			"color": Color(0.35, 0.8, 1.0),
			"region": Rect2(64, 112, 16, 16),
			"tint": Color(0.85, 0.96, 1.0),
		},
		"fire": {
			"title": "Fire Sword",
			"traits": "• Giant Blade\n• Burns enemies over time",
			"color": Color(1.0, 0.45, 0.2),
			"region": Rect2(64, 96, 16, 16),
			"tint": Color(1.0, 0.78, 0.62),
		},
		"earth": {
			"title": "Earth Sword",
			"traits": "• Giant Blade\n• Heal on hit + Extra Max HP",
			"color": Color(0.85, 0.72, 0.35),
			"region": Rect2(64, 16, 16, 16),
			"tint": Color(0.85, 0.72, 0.35),
		},
	}

	var focus_btn: Button = null
	for elem_id in elemental_choices:
		var meta: Dictionary = element_meta[elem_id]
		var elem_col: Color = meta["color"]

		var card_btn := Button.new()
		card_btn.process_mode = Node.PROCESS_MODE_ALWAYS
		card_btn.custom_minimum_size = Vector2(182, 186)

		var style_normal := StyleBoxFlat.new()
		style_normal.bg_color = Color(0.06, 0.07, 0.11, 0.90)
		style_normal.set_border_width_all(2)
		style_normal.border_color = Color(elem_col.r * 0.65, elem_col.g * 0.65, elem_col.b * 0.65, 0.72)
		style_normal.set_corner_radius_all(8)

		var style_hover := StyleBoxFlat.new()
		style_hover.bg_color = Color(0.11, 0.13, 0.20, 0.96)
		style_hover.set_border_width_all(2)
		style_hover.border_color = elem_col
		style_hover.set_corner_radius_all(8)

		var style_pressed := StyleBoxFlat.new()
		style_pressed.bg_color = Color(0.04, 0.05, 0.08, 0.98)
		style_pressed.set_border_width_all(2)
		style_pressed.border_color = elem_col
		style_pressed.set_corner_radius_all(8)

		card_btn.add_theme_stylebox_override("normal", style_normal)
		card_btn.add_theme_stylebox_override("hover", style_hover)
		card_btn.add_theme_stylebox_override("focus", style_hover)
		card_btn.add_theme_stylebox_override("pressed", style_pressed)

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 12)
		margin.add_theme_constant_override("margin_top", 14)
		margin.add_theme_constant_override("margin_right", 12)
		margin.add_theme_constant_override("margin_bottom", 14)
		card_btn.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 8)
		margin.add_child(vbox)

		var icon_rect := TextureRect.new()
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.custom_minimum_size = Vector2(54, 54)
		icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var atlas := AtlasTexture.new()
		atlas.atlas = FULL_SWORDS_TEX
		atlas.region = meta["region"]
		icon_rect.texture = atlas
		icon_rect.modulate = meta["tint"]
		vbox.add_child(icon_rect)

		var title_lbl := Label.new()
		title_lbl.text = meta["title"]
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.add_theme_font_size_override("font_size", 16)
		title_lbl.add_theme_color_override("font_color", elem_col)
		vbox.add_child(title_lbl)

		var traits_lbl := Label.new()
		traits_lbl.text = meta["traits"]
		traits_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		traits_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		traits_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		traits_lbl.add_theme_font_size_override("font_size", 12)
		traits_lbl.add_theme_color_override("font_color", Color(0.84, 0.86, 0.92, 1.0))
		vbox.add_child(traits_lbl)

		card_btn.pressed.connect(_on_element_choice_pressed.bind(elem_id))
		element_cards_row.add_child(card_btn)
		if elem_id == current_active or focus_btn == null:
			focus_btn = card_btn

	element_select_overlay.visible = true
	get_tree().paused = true
	if focus_btn:
		focus_btn.grab_focus()

func _on_element_choice_pressed(element_id: String) -> void:
	if not _element_select_active:
		return
	_element_select_active = false
	if element_select_overlay:
		element_select_overlay.visible = false
	SFX.play("ui_countdown_go")
	get_tree().paused = false
	element_selected.emit(element_id)

func _on_level1_clear_cutscene_finished() -> void:
	if _current_level == 7:
		get_tree().paused = false
		_play_normal_bgm_immediate()
		if _demonslime_clear_played:
			level7_portal_ready.emit()
			show_banner("THE PORTAL TO AETHELGARD HAS OPENED!", Color(0.55, 0.88, 1.0))
		return
	if _current_level == 6:
		get_tree().paused = false
		_play_normal_bgm_immediate()
		level6_portal_ready.emit()
		show_banner("THE ARCANE PORTAL HAS OPENED!", Color(0.55, 0.88, 1.0))
		return
	if _game_ended or (_enemies_remaining <= 0 and not _pending_boss_chest and not _boss_reward_active):
		_show_win_overlay()
	else:
		get_tree().paused = false
		_play_normal_bgm_immediate()

func _show_win_overlay() -> void:
	if win_title:
		win_title.text = "CAMPAIGN VICTORY!" if _current_level >= MAX_LEVEL else ("LEVEL %d CLEARED" % _current_level)
	if win_subtitle:
		win_subtitle.text = "Conquered all 7 dungeon levels!" if _current_level >= MAX_LEVEL else ("Cleared all %d dungeon rooms!" % _total_combat_rooms)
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

func _on_player_health_changed(current_hearts: int, max_hearts: int) -> void:
	if not hearts_row:
		return
	while hearts_row.get_child_count() < max_hearts:
		var heart_icon := TextureRect.new()
		heart_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		heart_icon.custom_minimum_size = Vector2(44, 38)
		heart_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		heart_icon.texture = HEART_EMPTY
		hearts_row.add_child(heart_icon)

	var icons := hearts_row.get_children()
	for i in range(icons.size()):
		var tex_rect := icons[i] as TextureRect
		if tex_rect:
			tex_rect.visible = (i < max_hearts)
			if tex_rect.visible:
				tex_rect.texture = HEART_FULL if i < current_hearts else HEART_EMPTY

func _on_player_shield_changed(current_shield: int, max_shield: int) -> void:
	if shield_panel:
		shield_panel.visible = max_shield > 0
	if shield_bar:
		shield_bar.max_value = max(1, max_shield)
		shield_bar.value = current_shield
	if shield_label:
		shield_label.text = "EARTH SHIELD: %d / %d" % [current_shield, max_shield]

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
	if _portal_prompt_overlay:
		_portal_prompt_overlay.visible = false
	if _level1_clear_cutscene and _level1_clear_cutscene.has_method(&"stop_cutscene"):
		_level1_clear_cutscene.stop_cutscene()
	if _boss_intro_cutscene and _boss_intro_cutscene.has_method(&"stop_cutscene"):
		_boss_intro_cutscene.stop_cutscene()
	_game_ended = false
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)

func _close_overlays_and_unpause() -> void:
	_in_menu = false
	_boss_reward_active = false
	_pending_boss_chest = false
	_element_select_active = false
	_pending_reward_ability = ""
	if boss_reward_overlay:
		boss_reward_overlay.visible = false
	if element_select_overlay:
		element_select_overlay.visible = false
	if _portal_prompt_overlay:
		_portal_prompt_overlay.visible = false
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
	if boss_reward_overlay:
		boss_reward_overlay.visible = false
	if element_select_overlay:
		element_select_overlay.visible = false
	if shield_panel:
		shield_panel.visible = false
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

func _build_portal_prompt_overlay() -> void:
	_portal_prompt_overlay = ColorRect.new()
	_portal_prompt_overlay.name = "PortalPromptOverlay"
	_portal_prompt_overlay.visible = false
	_portal_prompt_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_portal_prompt_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portal_prompt_overlay.color = Color(0.02, 0.02, 0.04, 0.72)
	add_child(_portal_prompt_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portal_prompt_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 0)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.07, 0.06, 0.09, 0.94)
	card_style.set_border_width_all(2)
	card_style.border_color = Color(0.83, 0.64, 0.23, 0.92)
	card_style.set_corner_radius_all(8)
	card_style.shadow_color = Color(0, 0, 0, 0.65)
	card_style.shadow_size = 12
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_bottom", 26)
	card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	_portal_prompt_title = Label.new()
	_portal_prompt_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portal_prompt_title.add_theme_font_size_override("font_size", 26)
	_portal_prompt_title.add_theme_color_override("font_color", Color(0.95, 0.78, 0.28, 1.0))
	vbox.add_child(_portal_prompt_title)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	_portal_prompt_body = Label.new()
	_portal_prompt_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portal_prompt_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_portal_prompt_body.add_theme_font_size_override("font_size", 16)
	_portal_prompt_body.add_theme_color_override("font_color", Color(0.90, 0.88, 0.82, 1.0))
	vbox.add_child(_portal_prompt_body)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vbox.add_child(btn_row)

	var primary_style := StyleBoxFlat.new()
	primary_style.bg_color = Color(0.18, 0.14, 0.12, 0.96)
	primary_style.set_border_width_all(2)
	primary_style.border_color = Color(0.88, 0.69, 0.27, 1.0)
	primary_style.set_corner_radius_all(5)

	var normal_style := StyleBoxFlat.new()
	normal_style.bg_color = Color(0.14, 0.12, 0.17, 0.92)
	normal_style.set_border_width_all(1)
	normal_style.border_color = Color(0.58, 0.46, 0.24, 0.85)
	normal_style.set_corner_radius_all(5)

	_portal_enter_button = Button.new()
	_portal_enter_button.text = "Enter Portal"
	_portal_enter_button.custom_minimum_size = Vector2(165, 42)
	_portal_enter_button.add_theme_font_size_override("font_size", 16)
	_portal_enter_button.add_theme_stylebox_override("normal", primary_style)
	_portal_enter_button.pressed.connect(_on_portal_enter_pressed)
	btn_row.add_child(_portal_enter_button)

	_portal_stay_button = Button.new()
	_portal_stay_button.text = "Stay"
	_portal_stay_button.custom_minimum_size = Vector2(165, 42)
	_portal_stay_button.add_theme_font_size_override("font_size", 16)
	_portal_stay_button.add_theme_stylebox_override("normal", normal_style)
	_portal_stay_button.pressed.connect(_on_portal_stay_pressed)
	btn_row.add_child(_portal_stay_button)

func show_level6_portal_warning(cleared_rooms: int, total_rooms: int) -> void:
	if not _portal_prompt_overlay:
		return
	get_tree().paused = true
	if _portal_prompt_title:
		_portal_prompt_title.text = "PORTAL SEALED"
		_portal_prompt_title.add_theme_color_override("font_color", Color(0.95, 0.55, 0.30, 1.0))
	if _portal_prompt_body:
		_portal_prompt_body.text = "All rooms in this dungeon must be cleared before entering the portal!\n(%d / %d rooms cleared)" % [cleared_rooms, total_rooms]
	if _portal_enter_button:
		_portal_enter_button.visible = false
	if _portal_stay_button:
		_portal_stay_button.text = "OK"
		_portal_stay_button.grab_focus()
	_portal_prompt_overlay.visible = true
	if has_node("/root/SFX"):
		get_node("/root/SFX").play("ui_back", -4.0)

func show_level6_portal_choice() -> void:
	if not _portal_prompt_overlay:
		return
	get_tree().paused = true
	if _portal_prompt_title:
		_portal_prompt_title.text = "ARCANE PORTAL"
		_portal_prompt_title.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0, 1.0))
	if _portal_prompt_body:
		_portal_prompt_body.text = "All rooms in the Warlock's Ossuary are cleared.\nStep through the portal into the final sanctum?"
	if _portal_enter_button:
		_portal_enter_button.visible = true
		_portal_enter_button.grab_focus()
	if _portal_stay_button:
		_portal_stay_button.text = "Stay"
	_portal_prompt_overlay.visible = true
	if has_node("/root/SFX"):
		get_node("/root/SFX").play("ui_popup_in", -4.0)

func _on_portal_enter_pressed() -> void:
	if _portal_prompt_overlay:
		_portal_prompt_overlay.visible = false
	if has_node("/root/SFX"):
		get_node("/root/SFX").play("ui_countdown_go")
	get_tree().paused = false
	level6_portal_entered.emit()

func _on_portal_stay_pressed() -> void:
	if _portal_prompt_overlay:
		_portal_prompt_overlay.visible = false
	if has_node("/root/SFX"):
		get_node("/root/SFX").play("ui_back", -4.0)
	get_tree().paused = false
