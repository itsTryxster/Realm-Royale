extends Node

signal device_changed(is_gamepad: bool)

const STICK_DEADZONE: float = 0.18
const MOUSE_SWITCH_THRESHOLD: float = 4.0

var gamepad_active: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_gamepad_bindings()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	if _is_steam_deck_env() or not Input.get_connected_joypads().is_empty():
		_set_gamepad_active(true)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			_set_gamepad_active(false)
	elif event is InputEventMouseButton:
		if event.pressed:
			_set_gamepad_active(false)
	elif event is InputEventMouseMotion:
		if event.relative.length() >= MOUSE_SWITCH_THRESHOLD:
			_set_gamepad_active(false)
	elif event is InputEventJoypadButton:
		if event.pressed:
			_set_gamepad_active(true)
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) >= STICK_DEADZONE:
			_set_gamepad_active(true)


func get_move_vector() -> Vector2:
	var raw := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	return _apply_radial_deadzone(raw)


func get_aim_vector() -> Vector2:
	if not gamepad_active:
		return Vector2.ZERO
	var raw := Vector2(
		Input.get_action_strength("aim_right") - Input.get_action_strength("aim_left"),
		Input.get_action_strength("aim_down") - Input.get_action_strength("aim_up")
	)
	return _apply_radial_deadzone(raw)


func _apply_radial_deadzone(raw: Vector2) -> Vector2:
	var length: float = raw.length()
	if length < STICK_DEADZONE:
		return Vector2.ZERO
	var rescaled: float = clampf((length - STICK_DEADZONE) / (1.0 - STICK_DEADZONE), 0.0, 1.0)
	return (raw / length) * rescaled


func _set_gamepad_active(active: bool) -> void:
	if gamepad_active == active:
		return
	gamepad_active = active
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN if active else Input.MOUSE_MODE_VISIBLE)
	device_changed.emit(gamepad_active)


func _on_joy_connection_changed(_device_id: int, connected: bool) -> void:
	if connected:
		_set_gamepad_active(true)
	elif Input.get_connected_joypads().is_empty():
		_set_gamepad_active(false)


func _is_steam_deck_env() -> bool:
	return OS.get_environment("SteamDeck") == "1" or OS.get_environment("STEAM_DECK") == "1"


func _ensure_gamepad_bindings() -> void:
	_bind_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_bind_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_bind_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_bind_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)
	_bind_joy_button("move_left", JOY_BUTTON_DPAD_LEFT)
	_bind_joy_button("move_right", JOY_BUTTON_DPAD_RIGHT)
	_bind_joy_button("move_up", JOY_BUTTON_DPAD_UP)
	_bind_joy_button("move_down", JOY_BUTTON_DPAD_DOWN)

	_bind_axis("aim_left", JOY_AXIS_RIGHT_X, -1.0)
	_bind_axis("aim_right", JOY_AXIS_RIGHT_X, 1.0)
	_bind_axis("aim_up", JOY_AXIS_RIGHT_Y, -1.0)
	_bind_axis("aim_down", JOY_AXIS_RIGHT_Y, 1.0)

	_bind_joy_button("attack", JOY_BUTTON_X)
	_bind_axis("attack", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_bind_joy_button("dash", JOY_BUTTON_A)
	_bind_joy_button("dash", JOY_BUTTON_RIGHT_SHOULDER)
	_bind_joy_button("interact", JOY_BUTTON_Y)
	_bind_key("pause", KEY_ESCAPE)
	_bind_joy_button("pause", JOY_BUTTON_START)

	_bind_joy_button("ui_accept", JOY_BUTTON_A)
	_bind_joy_button("ui_cancel", JOY_BUTTON_B)
	_bind_joy_button("ui_up", JOY_BUTTON_DPAD_UP)
	_bind_joy_button("ui_down", JOY_BUTTON_DPAD_DOWN)
	_bind_joy_button("ui_left", JOY_BUTTON_DPAD_LEFT)
	_bind_joy_button("ui_right", JOY_BUTTON_DPAD_RIGHT)
	_bind_axis("ui_up", JOY_AXIS_LEFT_Y, -1.0)
	_bind_axis("ui_down", JOY_AXIS_LEFT_Y, 1.0)
	_bind_axis("ui_left", JOY_AXIS_LEFT_X, -1.0)
	_bind_axis("ui_right", JOY_AXIS_LEFT_X, 1.0)


func _ensure_action(action_name: StringName) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)


func _bind_key(action_name: StringName, key: Key) -> void:
	_ensure_action(action_name)
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey and ev.physical_keycode == key:
			return
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action_name, event)


func _bind_joy_button(action_name: StringName, button: JoyButton) -> void:
	_ensure_action(action_name)
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventJoypadButton and ev.button_index == button:
			return
	var event := InputEventJoypadButton.new()
	event.button_index = button
	InputMap.action_add_event(action_name, event)


func _bind_axis(action_name: StringName, axis: JoyAxis, axis_value: float) -> void:
	_ensure_action(action_name)
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventJoypadMotion and ev.axis == axis and is_equal_approx(ev.axis_value, axis_value):
			return
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = axis_value
	InputMap.action_add_event(action_name, event)
