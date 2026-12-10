extends Control

signal cutscene_finished

const CHARS_PER_SEC := 35.0
const CROSSFADE_DURATION := 0.45
const BGM_FADE_DURATION := 0.5
const BGM_SILENT_DB := -40.0
const EXIT_FADE_DURATION := 0.5
const MUSIC_BUS_NAME := &"Music"

const TEX_DEFEATED := preload("res://assets/cutscene/scene_4_archdemon_defeated.jpeg")
const TEX_RIBBON := preload("res://assets/cutscene/scene_5_kael_ribbon.jpeg")
const TEX_L3_REAPER_DEFEATED := preload("res://assets/cutscene/scene_boss3_clear_reaper_defeated.jpeg")
const TEX_L3_LOCKET_FLOOR := preload("res://assets/cutscene/scene_boss3_clear_locket_floor.jpeg")
const TEX_L3_LOCKET_PORTRAIT := preload("res://assets/cutscene/scene_boss3_clear_locket_portrait.jpeg")
const TEX_L6_BOSS_SPEAKS := preload("res://assets/cutscene/scene_boss6_clear_boss_speaks.jpeg")
const TEX_L6_KAEL_SPEAKS := preload("res://assets/cutscene/scene_boss6_clear_kael_speaks.jpeg")
const TEX_L6_PORTAL_SPOTTED := preload("res://assets/cutscene/scene_boss6_clear_portal_spotted.jpeg")
const TEX_L6_PORTAL_APPROACH := preload("res://assets/cutscene/scene_boss6_clear_portal_approach.jpeg")
const TEX_L7_WARLOCK_KNEELING := preload("res://assets/cutscene/scene_boss_warlock_defeat_kneeling.jpeg")
const TEX_L7_KAEL_POINTING := preload("res://assets/cutscene/scene_boss_warlock_defeat_kael_pointing.jpeg")
const TEX_L7_NEXT_CHAMBER := preload("res://assets/cutscene/scene_boss_warlock_defeat_next_chamber.jpeg")
const TEX_L7_RESCUE_KAEL := preload("res://assets/cutscene/scene_boss_demonslime_rescue_kael.jpeg")
const TEX_L7_RESCUE_PORTAL := preload("res://assets/cutscene/scene_boss_demonslime_rescue_portal.jpeg")

const SCRIPT_LINES := [
	{
		"image": TEX_DEFEATED,
		"speaker": "Archdemon",
		"text": "Grrk... Impossible! How could a mere royal scout strike down the gatekeeper of the Sunken Keep?!",
	},
	{
		"image": TEX_DEFEATED,
		"speaker": "Archdemon",
		"text": "Do not gloat, boy... The Warlock's ritual in the Crimson Cavern has already begun. Princess Lyra's royal blood is the key and the Abyssal Rift will tear this world apart before you ever reach her!",
	},
	{
		"image": TEX_RIBBON,
		"speaker": "Narrator",
		"text": "With a final roar, the Archdemon dissolves into dark purple embers leaving behind a familiar torn ribbon glowing faintly upon the stone floor.",
	},
	{
		"image": TEX_RIBBON,
		"speaker": "Kael",
		"text": "Princess Lyra's royal ribbon...! She's still alive and they've dragged her deeper into the caverns beneath the fortress.",
	},
	{
		"image": TEX_RIBBON,
		"speaker": "Kael",
		"text": "Hold on, Lyra. I promised I would never let anything happen to you and no monster in these depths is going to stop me now!",
	},
	{
		"image": TEX_RIBBON,
		"speaker": "Narrator",
		"text": "The seal leading to the Crimson Cavern has been shattered. Clutching the royal ribbon close, Kael takes a step into the darkness below...",
	},
]

const LEVEL3_CLEAR_SCRIPT_LINES := [
	{
		"image": TEX_L3_REAPER_DEFEATED,
		"speaker": "Demonic Reaper",
		"text": "Ghh... impossible... Even in shadow, you cut down my scythe... Yet the deeper depths still hunger for her royal blood...",
	},
	{
		"image": TEX_L3_LOCKET_FLOOR,
		"speaker": "Kael",
		"text": "Wait—what's that shining on the stones as your dark smoke fades? A gold locket...?",
	},
	{
		"image": TEX_L3_LOCKET_PORTRAIT,
		"speaker": "Kael",
		"text": "Princess Lyra's locket with her portrait inside...! She was dragged through here—I'm right behind you, Lyra!",
	},
	{
		"image": TEX_L3_LOCKET_PORTRAIT,
		"speaker": "Narrator",
		"text": "With the Demonic Reaper vanquished and the locket in hand, Kael steels his resolve and presses onward deeper into the fortress.",
	},
]

const LEVEL6_CLEAR_SCRIPT_LINES := [
	{
		"image": TEX_L6_BOSS_SPEAKS,
		"speaker": "Demonic Knight",
		"text": "Argh... Even fallen, my blade held the line... Yet this rift still tears open before you...",
	},
	{
		"image": TEX_L6_KAEL_SPEAKS,
		"speaker": "Kael",
		"text": "The dark knight is down—and a swirling rift is opening right here in the hall!",
	},
	{
		"image": TEX_L6_PORTAL_SPOTTED,
		"speaker": "Kael",
		"text": "Hold on... that portal wasn't there a moment ago. Could it lead straight to where they took Lyra?",
	},
	{
		"image": TEX_L6_PORTAL_APPROACH,
		"speaker": "Narrator",
		"text": "As the defeated boss fades into smoke, Kael steps closer to the swirling portal, ready to cross into what lies beyond.",
	},
]

const LEVEL7_WARLOCK_DEFEAT_SCRIPT_LINES := [
	{
		"image": TEX_L7_WARLOCK_KNEELING,
		"speaker": "Crimson Warlock",
		"text": "Ghh... impossible... How could a mere scout shatter my crimson magic...?! You think this is the end, boy...?",
	},
	{
		"image": TEX_L7_WARLOCK_KNEELING,
		"speaker": "Crimson Warlock",
		"text": "Ahaha... the true master of the Abyssal Rift still awaits beyond the inner seal... Your nightmare has only just begun...",
	},
	{
		"image": TEX_L7_KAEL_POINTING,
		"speaker": "Kael",
		"text": "Wait—he vanished into ashes, yet the room barriers are unsealing toward another chamber?! Why is there still another room past the Warlock's sanctum...?",
	},
	{
		"image": TEX_L7_KAEL_POINTING,
		"speaker": "Kael",
		"text": "Of course—that inner chamber must be where they're holding Princess Lyra! Hold on, Lyra, I'm coming!",
	},
	{
		"image": TEX_L7_NEXT_CHAMBER,
		"speaker": "Narrator",
		"text": "Believing the mastermind has fallen and Princess Lyra lies just beyond the inner gate, Kael tightens his grip on his blade and steps toward the final chamber.",
	},
]

const LEVEL7_DEMONSLIME_CLEAR_SCRIPT_LINES := [
	{
		"image": TEX_L7_RESCUE_KAEL,
		"speaker": "Kael",
		"text": "It's over... the beast is dissolving! Princess Lyra, are you alright?! Step out, you're safe now!",
	},
	{
		"image": TEX_L7_RESCUE_PORTAL,
		"speaker": "Princess Lyra",
		"text": "Kael... you actually came for me! I knew you wouldn't give up... Thank you, my brave scout!",
	},
	{
		"image": TEX_L7_RESCUE_PORTAL,
		"speaker": "Kael",
		"text": "Look—the monster's vanishing core opened a mystical portal! It leads directly back home to Aethelgard!",
	},
	{
		"image": TEX_L7_RESCUE_PORTAL,
		"speaker": "Princess Lyra",
		"text": "Let's go, Kael. It's time to bring peace back to the kingdom!",
	},
	{
		"image": TEX_L7_RESCUE_PORTAL,
		"speaker": "Narrator",
		"text": "With Princess Lyra rescued and the dark curse broken, the journey to the abyss concludes. The portal to Aethelgard awaits!",
	},
]

@onready var background_art: TextureRect = $BackgroundArt
@onready var background_crossfade: TextureRect = $BackgroundCrossfade
@onready var name_label: Label = $DialogueAnchor/NameBadge/NameLabel
@onready var dialogue_label: RichTextLabel = $DialogueAnchor/DialogueOuterBorder/MarginContainer/DialogueInnerBorder/MarginContainer/DialogueLabel
@onready var continue_hint: Label = $DialogueAnchor/ContinueHint
@onready var next_arrow: Label = $DialogueAnchor/NextArrow
@onready var skip_button: Button = $SkipButton
@onready var fade_overlay: ColorRect = $FadeOverlay
@onready var cutscene_bgm_player: AudioStreamPlayer = $CutsceneBGMPlayer

var _active_lines: Array = SCRIPT_LINES
var _current_line_idx: int = 0
var _current_texture: Texture2D = null
var _last_speaker: String = ""
var _is_typing: bool = false
var _is_transitioning: bool = false
var _char_progress: float = 0.0
var _total_chars: int = 0
var _arrow_base_y: float = 0.0
var _crossfade_tween: Tween = null
var _arrow_tween: Tween = null
var _zoom_tween: Tween = null
var _bgm_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_update_art_pivots()
	if background_art and not background_art.resized.is_connected(_update_art_pivots):
		background_art.resized.connect(_update_art_pivots)

	if next_arrow:
		_arrow_base_y = next_arrow.position.y
		next_arrow.visible = false
	if continue_hint:
		continue_hint.visible = false
	if background_crossfade:
		background_crossfade.visible = false
	if skip_button and not skip_button.pressed.is_connected(_on_skip_pressed):
		skip_button.pressed.connect(_on_skip_pressed)
	_setup_cutscene_bgm()
	if visible:
		start_cutscene()


func start_cutscene(level: int = 1) -> void:
	match level:
		3:
			_active_lines = LEVEL3_CLEAR_SCRIPT_LINES
		6:
			_active_lines = LEVEL6_CLEAR_SCRIPT_LINES
		7:
			_active_lines = LEVEL7_WARLOCK_DEFEAT_SCRIPT_LINES
		8:
			_active_lines = LEVEL7_DEMONSLIME_CLEAR_SCRIPT_LINES
		_:
			_active_lines = SCRIPT_LINES
	_is_transitioning = false
	_current_texture = null
	_last_speaker = ""
	if background_art:
		background_art.scale = Vector2(1.0, 1.0)
	_update_art_pivots()
	if skip_button:
		skip_button.disabled = false
	if background_crossfade:
		background_crossfade.visible = false
	visible = true

	if fade_overlay:
		fade_overlay.color = Color(0.0, 0.0, 0.0, 1.0)
		var entry_tween := create_tween()
		entry_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		entry_tween.tween_property(fade_overlay, "color:a", 0.0, 0.45)

	_fade_in_cutscene_bgm()
	_show_line(0)


func stop_cutscene() -> void:
	_is_typing = false
	_is_transitioning = false
	_stop_arrow_bob()
	if _crossfade_tween and _crossfade_tween.is_valid():
		_crossfade_tween.kill()
	_crossfade_tween = null
	if _zoom_tween and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_zoom_tween = null
	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_tween = null
	if cutscene_bgm_player and cutscene_bgm_player.playing:
		cutscene_bgm_player.stop()
	visible = false


func _process(delta: float) -> void:
	if not visible or not _is_typing or _is_transitioning:
		return

	_char_progress += CHARS_PER_SEC * delta
	var visible_count: int = mini(int(_char_progress), _total_chars)
	dialogue_label.visible_characters = visible_count

	if visible_count >= _total_chars:
		_finish_typing()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _is_transitioning:
		return

	var advance_pressed := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance_pressed = true
	elif event is InputEventKey and event.pressed and not event.echo:
		var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if code == KEY_SPACE or code == KEY_ENTER or code == KEY_KP_ENTER:
			advance_pressed = true

	if advance_pressed:
		get_viewport().set_input_as_handled()
		_handle_advance()


func _handle_advance() -> void:
	if _is_typing:
		_finish_typing()
		_play_ui_sfx("ui_popup_in", -8.0)
		return

	_play_ui_sfx("ui_popup_in", -6.0)
	var next_idx := _current_line_idx + 1
	if next_idx < _active_lines.size():
		_show_line(next_idx)
	else:
		_finish_cutscene()


func _show_line(index: int) -> void:
	_current_line_idx = index
	var entry: Dictionary = _active_lines[index]
	var tex: Texture2D = entry["image"]
	var speaker: String = entry["speaker"]
	var line_text: String = entry["text"]

	_update_background(tex)
	_update_speaker(speaker)

	_stop_arrow_bob()
	dialogue_label.text = line_text
	_total_chars = line_text.length()
	_char_progress = 0.0
	dialogue_label.visible_characters = 0
	_is_typing = true


func _finish_typing() -> void:
	_is_typing = false
	_char_progress = float(_total_chars)
	dialogue_label.visible_characters = -1
	_start_arrow_bob()


func _update_speaker(speaker: String) -> void:
	if name_label:
		name_label.text = speaker
		if speaker == "Narrator":
			name_label.add_theme_color_override("font_color", Color(0.92, 0.90, 0.82, 1.0))
		else:
			name_label.add_theme_color_override("font_color", Color(0.95, 0.78, 0.28, 1.0))

	if speaker != _last_speaker:
		var had_previous := _last_speaker != ""
		_last_speaker = speaker
		if had_previous:
			_trigger_speaker_zoom_bounce()


func _update_background(new_tex: Texture2D) -> void:
	if new_tex == _current_texture:
		return

	var prev_tex := _current_texture
	_current_texture = new_tex

	if prev_tex == null:
		background_art.texture = new_tex
		return

	if _crossfade_tween and _crossfade_tween.is_valid():
		_crossfade_tween.kill()

	var is_speaker_swap := (prev_tex == TEX_L6_BOSS_SPEAKS and new_tex == TEX_L6_KAEL_SPEAKS) or (prev_tex == TEX_L6_KAEL_SPEAKS and new_tex == TEX_L6_BOSS_SPEAKS)
	if is_speaker_swap:
		background_crossfade.visible = false
		background_art.texture = new_tex
		return

	background_crossfade.texture = prev_tex
	background_crossfade.modulate = Color(1.0, 1.0, 1.0, 1.0)
	background_crossfade.visible = true
	background_art.texture = new_tex

	_crossfade_tween = create_tween()
	_crossfade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_crossfade_tween.tween_property(background_crossfade, "modulate:a", 0.0, CROSSFADE_DURATION)
	_crossfade_tween.tween_callback(func() -> void:
		if background_crossfade:
			background_crossfade.visible = false
	)


func _start_arrow_bob() -> void:
	if not next_arrow:
		return
	_stop_arrow_bob()
	next_arrow.visible = true
	next_arrow.position.y = _arrow_base_y
	if continue_hint:
		continue_hint.visible = true
		continue_hint.modulate.a = 0.85

	_arrow_tween = create_tween().set_loops()
	_arrow_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_arrow_tween.set_parallel(true)
	_arrow_tween.tween_property(next_arrow, "position:y", _arrow_base_y + 4.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if continue_hint:
		_arrow_tween.tween_property(continue_hint, "modulate:a", 0.55, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_arrow_tween.chain().tween_property(next_arrow, "position:y", _arrow_base_y, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if continue_hint:
		_arrow_tween.set_parallel(true)
		_arrow_tween.tween_property(continue_hint, "modulate:a", 0.95, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_arrow_bob() -> void:
	if _arrow_tween and _arrow_tween.is_valid():
		_arrow_tween.kill()
	_arrow_tween = null
	if next_arrow:
		next_arrow.visible = false
		next_arrow.position.y = _arrow_base_y
	if continue_hint:
		continue_hint.visible = false
		continue_hint.modulate.a = 0.85


func _on_skip_pressed() -> void:
	if _is_transitioning:
		return
	_play_ui_sfx("ui_back", -4.0)
	_finish_cutscene()


func _finish_cutscene() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	_is_typing = false
	_stop_arrow_bob()
	if skip_button:
		skip_button.disabled = true

	_fade_out_cutscene_bgm()
	if fade_overlay:
		var fade_tween := create_tween()
		fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fade_tween.tween_property(fade_overlay, "color:a", 1.0, EXIT_FADE_DURATION)
		fade_tween.tween_callback(func() -> void:
			if cutscene_bgm_player and cutscene_bgm_player.playing:
				cutscene_bgm_player.stop()
			visible = false
			cutscene_finished.emit()
		)
	else:
		if cutscene_bgm_player and cutscene_bgm_player.playing:
			cutscene_bgm_player.stop()
		visible = false
		cutscene_finished.emit()


func _update_art_pivots() -> void:
	if background_art:
		background_art.pivot_offset = background_art.size / 2.0
	if background_crossfade:
		background_crossfade.pivot_offset = background_crossfade.size / 2.0


func _trigger_speaker_zoom_bounce() -> void:
	if not background_art:
		return
	_update_art_pivots()
	if _zoom_tween and _zoom_tween.is_valid():
		_zoom_tween.kill()
	background_art.scale = Vector2(1.0, 1.0)
	_zoom_tween = create_tween()
	_zoom_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_zoom_tween.tween_property(background_art, "scale", Vector2(1.02, 1.02), 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_zoom_tween.tween_property(background_art, "scale", Vector2(1.008, 1.008), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _setup_cutscene_bgm() -> void:
	if not cutscene_bgm_player:
		return
	var bus_name: StringName = MUSIC_BUS_NAME if AudioServer.get_bus_index(MUSIC_BUS_NAME) >= 0 else &"Master"
	cutscene_bgm_player.bus = bus_name
	if cutscene_bgm_player.stream is AudioStreamMP3:
		cutscene_bgm_player.stream.loop = true
	if not cutscene_bgm_player.finished.is_connected(_on_bgm_finished):
		cutscene_bgm_player.finished.connect(_on_bgm_finished)


func _fade_in_cutscene_bgm() -> void:
	if not cutscene_bgm_player:
		return
	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
	cutscene_bgm_player.volume_db = BGM_SILENT_DB
	cutscene_bgm_player.play()
	_bgm_tween = create_tween()
	_bgm_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_bgm_tween.tween_property(cutscene_bgm_player, "volume_db", 0.0, BGM_FADE_DURATION)


func _fade_out_cutscene_bgm() -> void:
	if not cutscene_bgm_player or not cutscene_bgm_player.playing:
		return
	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_tween = create_tween()
	_bgm_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_bgm_tween.tween_property(cutscene_bgm_player, "volume_db", BGM_SILENT_DB, BGM_FADE_DURATION)
	_bgm_tween.tween_callback(cutscene_bgm_player.stop)


func _on_bgm_finished() -> void:
	if visible and not _is_transitioning and cutscene_bgm_player and is_inside_tree():
		cutscene_bgm_player.play()


func _play_ui_sfx(sfx_name: String, volume_db: float) -> void:
	if has_node("/root/SFX"):
		get_node("/root/SFX").play(sfx_name, volume_db)
