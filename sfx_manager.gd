extends Node

## Global pooled SFX player (Autoload: SFX)

const SFX_DIR := "res://assets/audio/sfx/"
const SFX_BUS_NAME := &"SFX"
const POOL_SIZE := 14

const STREAMS := {
	"ui_popup_in": preload(SFX_DIR + "ui_popup_in.wav"),
	"ui_countdown_go": preload(SFX_DIR + "ui_countdown_go.wav"),
	"ui_back": preload(SFX_DIR + "ui_back.wav"),
	"dash": preload(SFX_DIR + "dash.wav"),
	"enemy_hit": preload(SFX_DIR + "enemy_hit.wav"),
	"enemy_defeat": preload(SFX_DIR + "enemy_defeat.wav"),
	"game_over": preload(SFX_DIR + "game_over.wav"),
	"hurt": preload(SFX_DIR + "hurt.wav"),
	"stage_clear": preload(SFX_DIR + "stage_clear.wav"),
	"sword_swing": preload(SFX_DIR + "sword_swing.wav"),
	"blaster_shot": preload(SFX_DIR + "blaster_shot.wav"),
	"explosion_small": preload(SFX_DIR + "explosion_small.wav"),
	"block_break": preload(SFX_DIR + "block_break.wav"),
	"chest_open": preload(SFX_DIR + "chest_open.wav"),
	"heart_collect": preload(SFX_DIR + "heart_collect.wav"),
}

var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0
var _last_sample_ms: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_sfx_bus()
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = SFX_BUS_NAME
		add_child(p)
		_players.append(p)

func _ensure_sfx_bus() -> void:
	if AudioServer.get_bus_index(SFX_BUS_NAME) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, SFX_BUS_NAME)
		AudioServer.set_bus_send(idx, &"Master")

func play(sfx_name: String, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	var stream: AudioStream = STREAMS.get(sfx_name, null)
	if stream == null or _players.is_empty():
		return
	var player := _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()

func play_sample(sfx_name: String = "sword_swing") -> void:
	var now := Time.get_ticks_msec()
	if now - _last_sample_ms < 120:
		return
	_last_sample_ms = now
	play(sfx_name)
