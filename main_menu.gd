extends Control

const GAME_SCENE_PATH := "res://intro_cutscene.tscn"
const MUSIC_BUS_NAME := &"Music"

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

@onready var menu_container: Control = $CenterContainer/MenuPanel
@onready var start_button: Button = $CenterContainer/MenuPanel/MarginContainer/VBoxContainer/ButtonsVBox/StartButton
@onready var settings_button: Button = $CenterContainer/MenuPanel/MarginContainer/VBoxContainer/ButtonsVBox/SettingsButton
@onready var quit_button: Button = $CenterContainer/MenuPanel/MarginContainer/VBoxContainer/ButtonsVBox/QuitButton

@onready var settings_overlay: Control = $SettingsOverlay
@onready var master_slider: HSlider = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBoxContainer/AudioSection/MasterRow/MasterSlider
@onready var master_value_label: Label = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBoxContainer/AudioSection/MasterRow/MasterValueLabel
@onready var music_slider: HSlider = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBoxContainer/AudioSection/MusicRow/MusicSlider
@onready var music_value_label: Label = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBoxContainer/AudioSection/MusicRow/MusicValueLabel
@onready var sfx_slider: HSlider = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBoxContainer/AudioSection/SFXRow/SFXSlider
@onready var sfx_value_label: Label = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBoxContainer/AudioSection/SFXRow/SFXValueLabel
@onready var mute_toggle: CheckButton = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBoxContainer/AudioSection/MuteRow/MuteToggle
@onready var controls_list: VBoxContainer = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBoxContainer/ControlsSection/ControlsScroll/ControlsList
@onready var reset_controls_button: Button = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBoxContainer/ControlsSection/ControlsHeaderRow/ResetControlsButton
@onready var back_button: Button = $SettingsOverlay/CenterContainer/SettingsPanel/MarginContainer/VBoxContainer/BackButton

@onready var music_player: AudioStreamPlayer = $MenuMusicPlayer

var _master_bus_idx: int = 0
var _music_bus_idx: int = -1
var _sfx_bus_idx: int = -1
var _rebinding_action: StringName = &""
var _action_buttons: Dictionary = {}


func _ready() -> void:
	_setup_audio_buses()
	_ensure_default_inputs()
	_setup_music()
	_sync_audio_ui()
	_build_controls_list()
	_connect_signals()

	if settings_overlay:
		settings_overlay.visible = false
	if menu_container:
		menu_container.visible = true
	if start_button:
		start_button.grab_focus()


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

	if settings_overlay and settings_overlay.visible:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_on_back_pressed()
			return

	if InputManager.gamepad_active and get_viewport().gui_get_focus_owner() == null:
		if settings_overlay and settings_overlay.visible and back_button:
			back_button.grab_focus()
		elif start_button:
			start_button.grab_focus()


func _connect_signals() -> void:
	start_button.pressed.connect(_on_start_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	back_button.pressed.connect(_on_back_pressed)

	master_slider.value_changed.connect(_on_master_volume_changed)
	music_slider.value_changed.connect(_on_music_volume_changed)
	if sfx_slider:
		sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	mute_toggle.toggled.connect(_on_mute_toggled)
	reset_controls_button.pressed.connect(_on_reset_controls_pressed)

	if music_player and not music_player.finished.is_connected(_on_music_finished):
		music_player.finished.connect(_on_music_finished)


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


func _setup_music() -> void:
	if not music_player:
		return
	music_player.bus = MUSIC_BUS_NAME
	if music_player.stream is AudioStreamMP3:
		music_player.stream.loop = true
	if not music_player.playing:
		music_player.play()


func _on_music_finished() -> void:
	if music_player and is_inside_tree():
		music_player.play()


func _sync_audio_ui() -> void:
	var master_linear := db_to_linear(AudioServer.get_bus_volume_db(_master_bus_idx))
	master_slider.set_value_no_signal(clampf(master_linear, 0.0, 1.0))
	master_value_label.text = "%d%%" % roundi(master_slider.value * 100.0)

	var music_linear := db_to_linear(AudioServer.get_bus_volume_db(_music_bus_idx))
	music_slider.set_value_no_signal(clampf(music_linear, 0.0, 1.0))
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
	master_value_label.text = "%d%%" % roundi(value * 100.0)


func _on_music_volume_changed(value: float) -> void:
	_set_bus_linear_volume(_music_bus_idx, value)
	music_value_label.text = "%d%%" % roundi(value * 100.0)


func _on_sfx_volume_changed(value: float) -> void:
	_set_bus_linear_volume(_sfx_bus_idx, value)
	if sfx_value_label:
		sfx_value_label.text = "%d%%" % roundi(value * 100.0)
	SFX.play_sample()


func _on_mute_toggled(toggled_on: bool) -> void:
	AudioServer.set_bus_mute(_master_bus_idx, toggled_on)


func _ensure_default_inputs() -> void:
	for action_name in DEFAULT_KEY_BINDINGS:
		var action := StringName(action_name)
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		if InputMap.action_get_events(action).is_empty():
			_populate_default_action(action)


func _populate_default_action(action: StringName) -> void:
	var key_list: Array = DEFAULT_KEY_BINDINGS.get(String(action), [])
	for key in key_list:
		var key_ev := InputEventKey.new()
		key_ev.physical_keycode = key
		InputMap.action_add_event(action, key_ev)

	var mouse_list: Array = DEFAULT_MOUSE_BINDINGS.get(String(action), [])
	for btn in mouse_list:
		var mouse_ev := InputEventMouseButton.new()
		mouse_ev.button_index = btn
		InputMap.action_add_event(action, mouse_ev)


func _build_controls_list() -> void:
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
		_populate_default_action(action)
	_build_controls_list()


func _on_start_pressed() -> void:
	SFX.play("ui_countdown_go")
	if music_player and music_player.playing:
		music_player.stop()
	get_tree().change_scene_to_file(GAME_SCENE_PATH)


func _on_settings_pressed() -> void:
	SFX.play("ui_popup_in")
	_sync_audio_ui()
	_build_controls_list()
	if menu_container:
		menu_container.visible = false
	if settings_overlay:
		settings_overlay.visible = true
	if back_button:
		back_button.grab_focus()


func _on_back_pressed() -> void:
	SFX.play("ui_back")
	_cancel_rebind()
	if settings_overlay:
		settings_overlay.visible = false
	if menu_container:
		menu_container.visible = true
	if settings_button:
		settings_button.grab_focus()


func _on_quit_pressed() -> void:
	if music_player and music_player.playing:
		music_player.stop()
	get_tree().quit()
