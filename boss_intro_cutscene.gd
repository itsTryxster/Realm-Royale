extends Control

signal cutscene_finished

const CHARS_PER_SEC := 35.0
const BGM_FADE_DURATION := 0.5
const BGM_SILENT_DB := -40.0
const EXIT_FADE_DURATION := 0.45
const MUSIC_BUS_NAME := &"Music"

const TEX_ARCHDEMON := preload("res://assets/cutscene/scene_boss_archdemon_speaking.jpeg")
const TEX_KAEL := preload("res://assets/cutscene/scene_boss_kael_speaking.jpeg")
const TEX_REAPER := preload("res://assets/cutscene/scene_boss_demonic_reaper_speaking.jpeg")
const TEX_REAPER_KAEL := preload("res://assets/cutscene/scene_boss_demonic_reaper_kael_speaking.jpeg")
const TEX_DEMONESS := preload("res://assets/cutscene/scene_boss_abyssal_demoness_speaking.jpeg")
const TEX_DEMONESS_KAEL := preload("res://assets/cutscene/scene_boss_abyssal_demoness_kael_speaking.jpeg")
const TEX_MAGMA_GOLEM := preload("res://assets/cutscene/scene_boss_magma_golem_speaking.jpeg")
const TEX_MAGMA_GOLEM_KAEL := preload("res://assets/cutscene/scene_boss_magma_golem_kael_speaking.jpeg")
const TEX_DEMONIC_KNIGHT := preload("res://assets/cutscene/scene_boss_demonic_knight_speaking.jpeg")
const TEX_DEMONIC_KNIGHT_KAEL := preload("res://assets/cutscene/scene_boss_demonic_knight_kael_speaking.jpeg")
const TEX_WARLOCK := preload("res://assets/cutscene/scene_boss_crimson_warlock_speaking.jpeg")
const TEX_WARLOCK_KAEL := preload("res://assets/cutscene/scene_boss_crimson_warlock_kael_speaking.jpeg")
const TEX_DEMONSLIME := preload("res://assets/cutscene/scene_boss_demonslime_speaking.jpeg")
const TEX_DEMONSLIME_KAEL := preload("res://assets/cutscene/scene_boss_demonslime_kael_speaking.jpeg")

const SCRIPT_LINES := [
	{
		"image": TEX_ARCHDEMON,
		"speaker": "Archdemon",
		"text": "Well, well... Look what crawled out of the shadows. A lone, trembling scout dares to step into the Throne Sanctum?",
	},
	{
		"image": TEX_KAEL,
		"speaker": "Kael",
		"text": "I'm here for Princess Lyra! Tell me where the Black Knights and the Warlock took her!",
	},
	{
		"image": TEX_ARCHDEMON,
		"speaker": "Archdemon",
		"text": "Hahaha! You're already too late, little human. She has been dragged deeper into the caverns below where her royal blood will awaken the Abyssal Rift!",
	},
	{
		"image": TEX_ARCHDEMON,
		"speaker": "Archdemon",
		"text": "You will never make it past this hall alive. Steel Demons tear this insolent boy limb from limb!",
	},
	{
		"image": TEX_KAEL,
		"speaker": "Kael",
		"text": "Three against one? Fine by me! Even if I have to cut through every demon in this cursed fortress, I won't back down!",
	},
	{
		"image": TEX_KAEL,
		"speaker": "Kael",
		"text": "Draw your blades let's end this right now!",
	},
]

const LEVEL3_SCRIPT_LINES := [
	{
		"image": TEX_REAPER,
		"speaker": "Demonic Reaper",
		"text": "Hmph... So the little Royal Scout survived the upper halls. You reek of mortal desperation, boy.",
	},
	{
		"image": TEX_REAPER_KAEL,
		"speaker": "Kael",
		"text": "Step aside, demon! I know the Warlock took Princess Lyra deeper into this fortress and I won't let anyone stand in my way!",
	},
	{
		"image": TEX_REAPER,
		"speaker": "Demonic Reaper",
		"text": "Brave words for a dead man. My scythe will harvest your soul right here before you ever reach the lower sanctum!",
	},
	{
		"image": TEX_REAPER_KAEL,
		"speaker": "Kael",
		"text": "We'll see about that. Draw your scytheI'm breaking through!",
	},
]

const LEVEL4_SCRIPT_LINES := [
	{
		"image": TEX_DEMONESS,
		"speaker": "Abyssal Demoness",
		"text": "Ahaha! Another little rat dares to crawl into the Warlock's sanctum? You're far too late, boy—the Princess's blood already feeds the abyss!",
	},
	{
		"image": TEX_DEMONESS_KAEL,
		"speaker": "Kael",
		"text": "I don't care how deep this fortress goes, demon! Tell me where the Warlock is holding Lyra, or I'll tear this sanctum apart!",
	},
	{
		"image": TEX_DEMONESS,
		"speaker": "Abyssal Demoness",
		"text": "Bold words for someone whose soul is about to be whipped into shreds. Let's see if your sword can match your foolish tongue!",
	},
	{
		"image": TEX_DEMONESS_KAEL,
		"speaker": "Kael",
		"text": "Enough talk. Lyra is coming home—and you're going back to the dark!",
	},
]

const LEVEL5_SCRIPT_LINES := [
	{
		"image": TEX_MAGMA_GOLEM,
		"speaker": "Magma Golem",
		"text": "GRRROOOH...! FLESH AND BONE DARE ENTER THE BONE THRONE? NONE SHALL PASS THE MOLTEN CORE!",
	},
	{
		"image": TEX_MAGMA_GOLEM_KAEL,
		"speaker": "Kael",
		"text": "Out of my way, stone giant! Princess Lyra is deeper below—and not even molten rock will stop me from reaching her!",
	},
	{
		"image": TEX_MAGMA_GOLEM,
		"speaker": "Magma Golem",
		"text": "THEN BURN TO ASHES, LITTLE KNIGHT! MY FISTS WILL CRUSH YOU INTO THE CATACOMB FLOOR!",
	},
	{
		"image": TEX_MAGMA_GOLEM_KAEL,
		"speaker": "Kael",
		"text": "Come on then! Let's see how your magma holds up against my blade!",
	},
]

const LEVEL6_SCRIPT_LINES := [
	{
		"image": TEX_DEMONIC_KNIGHT,
		"speaker": "Demonic Knight",
		"text": "Halt, little Royal Scout! You dare ride into the Warlock's Ossuary alone? My legion and I will trample your bones into dust!",
	},
	{
		"image": TEX_DEMONIC_KNIGHT_KAEL,
		"speaker": "Kael",
		"text": "You betrayed Aethelgard and sold your honor to the Warlock! Stand down, traitor—I'm rescuing Princess Lyra!",
	},
	{
		"image": TEX_DEMONIC_KNIGHT,
		"speaker": "Demonic Knight",
		"text": "Honor is for the dead! Feel the wrath of my molten blade and my dark cavalry!",
	},
	{
		"image": TEX_DEMONIC_KNIGHT_KAEL,
		"speaker": "Kael",
		"text": "Bring everything you've got! Nothing stops me from saving her!",
	},
]

const LEVEL7_WARLOCK_SCRIPT_LINES := [
	{
		"image": TEX_WARLOCK,
		"speaker": "Crimson Warlock",
		"text": "So, the little Royal Scout finally crawls into my inner sanctum. You fought through my demons, my beasts, and my traitors—only to deliver yourself to the end of your pitiful journey.",
	},
	{
		"image": TEX_WARLOCK_KAEL,
		"speaker": "Kael",
		"text": "It ends right here, Warlock! You corrupted Aethelgard, turned our own knights against us, and stole Princess Lyra from her coronation!",
	},
	{
		"image": TEX_WARLOCK,
		"speaker": "Crimson Warlock",
		"text": "Foolish boy. Do you truly believe a mere scout can stop the Crimson Ritual? Her royal blood is already awakening a power far darker than you can comprehend!",
	},
	{
		"image": TEX_WARLOCK_KAEL,
		"speaker": "Kael",
		"text": "I don't care what dark magic you're weaving! Once I strike you down, this curse breaks and Lyra comes home with me!",
	},
	{
		"image": TEX_WARLOCK,
		"speaker": "Crimson Warlock",
		"text": "Hmph... such blind arrogance. Come then, Kael of Aethelgard—let my crimson flames burn that hope to ash!",
	},
	{
		"image": TEX_WARLOCK_KAEL,
		"speaker": "Kael",
		"text": "For Aethelgard and Princess Lyra—draw your staff, Warlock!",
	},
]

const LEVEL7_DEMONSLIME_SCRIPT_LINES := [
	{
		"image": TEX_DEMONSLIME,
		"speaker": "Demon Slime",
		"text": "ROOOAAAR! Foolish mortal... You thought that robed puppet was the mastermind? I am the true terror of the Abyssal Rift! Your princess's soul belongs to me!",
	},
	{
		"image": TEX_DEMONSLIME_KAEL,
		"speaker": "Kael",
		"text": "Lyra! I found you! Hold on—I'm breaking you out of that cage right now!",
	},
	{
		"image": TEX_DEMONSLIME,
		"speaker": "Demon Slime",
		"text": "You will not touch her! I shall crush your bones and consume Aethelgard in flames!",
	},
	{
		"image": TEX_DEMONSLIME_KAEL,
		"speaker": "Kael",
		"text": "I've fought my way through the entire fortress for this moment! You won't take her from us!",
	},
]

@onready var background_art: TextureRect = $BackgroundArt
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
	if skip_button and not skip_button.pressed.is_connected(_on_skip_pressed):
		skip_button.pressed.connect(_on_skip_pressed)
	_setup_cutscene_bgm()
	if visible:
		start_cutscene()


func start_cutscene(level: int = 1) -> void:
	match level:
		3:
			_active_lines = LEVEL3_SCRIPT_LINES
		4:
			_active_lines = LEVEL4_SCRIPT_LINES
		5:
			_active_lines = LEVEL5_SCRIPT_LINES
		6:
			_active_lines = LEVEL6_SCRIPT_LINES
		7:
			_active_lines = LEVEL7_WARLOCK_SCRIPT_LINES
		8:
			_active_lines = LEVEL7_DEMONSLIME_SCRIPT_LINES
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
	visible = true

	if fade_overlay:
		fade_overlay.color = Color(0.0, 0.0, 0.0, 1.0)
		var entry_tween := create_tween()
		entry_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		entry_tween.tween_property(fade_overlay, "color:a", 0.0, 0.35)

	_fade_in_cutscene_bgm()
	_show_line(0)


func stop_cutscene() -> void:
	_is_typing = false
	_is_transitioning = false
	_stop_arrow_bob()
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
		name_label.add_theme_color_override("font_color", Color(0.95, 0.78, 0.28, 1.0))

	if speaker != _last_speaker:
		var had_previous := _last_speaker != ""
		_last_speaker = speaker
		if had_previous:
			_trigger_speaker_zoom_bounce()


func _update_background(new_tex: Texture2D) -> void:
	if new_tex == _current_texture:
		return
	_current_texture = new_tex
	if background_art:
		background_art.texture = new_tex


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
