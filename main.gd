extends Node2D
class_name MainGame

## Coordinates the DungeonGenerator, Player, Enemies, and GameHUD.

@onready var generator: DungeonGenerator = $DungeonGenerator
@onready var enemies_root: Node2D = $WorldSort/Enemies
@onready var player: Player = $WorldSort/Player
@onready var hud: GameHUD = $UI

const MAX_LEVEL := 6

var _current_level: int = 1

func _ready() -> void:
	if hud:
		hud.bind_player(player)
		hud.start_game_requested.connect(_on_new_run_requested)
		hud.restart_requested.connect(_on_restart_requested)
		hud.next_level_requested.connect(_on_next_level_requested)
		hud.debug_level_requested.connect(_on_debug_level_requested)
	if generator:
		generator.room_entered.connect(_on_room_entered)
		generator.room_cleared.connect(_on_room_cleared)

	# Build an initial preview dungeon behind the Start Menu
	_build_run()

func _on_new_run_requested() -> void:
	_current_level = 1
	_build_run()

func _on_restart_requested() -> void:
	_build_run()

func _on_next_level_requested() -> void:
	if _current_level >= MAX_LEVEL:
		return
	_current_level += 1
	_build_run()

func _on_debug_level_requested(level: int) -> void:
	_current_level = clampi(level, 1, MAX_LEVEL)
	_build_run()

func _build_run() -> void:
	if not generator:
		return

	var room_count := 7 + (_current_level - 1) * 2
	var info := generator.generate_dungeon(room_count, _current_level)

	# Wait one idle frame for queued-free old enemies to clear before wiring new ones
	call_deferred("_wire_run_entities", info)

func _wire_run_entities(info: Dictionary) -> void:
	if player:
		player.reset_for_new_run(info.get("spawn_pos", Vector2(450, 440)))
	if hud:
		hud.set_dungeon_info(info)

	if enemies_root:
		for node in enemies_root.get_children():
			if node is Enemy and not node.is_queued_for_deletion():
				if not node.defeated.is_connected(_on_enemy_defeated):
					node.defeated.connect(_on_enemy_defeated)
				if not node.health_changed.is_connected(_on_enemy_health_changed):
					node.health_changed.connect(_on_enemy_health_changed)

func _on_room_entered(room_data: Dictionary) -> void:
	if hud:
		hud.on_room_entered(room_data)

func _on_room_cleared(room_data: Dictionary) -> void:
	if hud:
		hud.on_room_cleared(room_data)

func _on_enemy_defeated(enemy: Enemy) -> void:
	if hud:
		hud.on_enemy_defeated(enemy)

func _on_enemy_health_changed(enemy: Enemy, cur_hp: int, max_hp: int) -> void:
	if hud:
		hud.on_enemy_health_changed(enemy, cur_hp, max_hp)
