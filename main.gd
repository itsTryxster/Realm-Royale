extends Node2D
class_name MainGame

## Coordinates the DungeonGenerator, Player, Enemies, and GameHUD.

@onready var generator: DungeonGenerator = $DungeonGenerator
@onready var props_root: Node2D = $WorldSort/Props
@onready var enemies_root: Node2D = $WorldSort/Enemies
@onready var player: Player = $WorldSort/Player
@onready var hud: GameHUD = $UI

const MAX_LEVEL := 7
const CHEST_SCENE := preload("res://chest.tscn")
const STAGE_PORTAL_SCENE := preload("res://level6_portal.tscn")

var _current_level: int = 1
var _reset_progression_next_build: bool = false
var _pending_boss_chest_count: int = 0
var _pending_boss_warp_level: int = 0
var _stage_portal: Level6Portal = null

func _ready() -> void:
	if hud:
		hud.bind_player(player)
		hud.start_game_requested.connect(_on_new_run_requested)
		hud.restart_requested.connect(_on_restart_requested)
		hud.next_level_requested.connect(_on_next_level_requested)
		hud.debug_level_requested.connect(_on_debug_level_requested)
		hud.debug_boss_warp_requested.connect(_on_debug_boss_warp_requested)
		hud.boss_reward_claimed.connect(_on_boss_reward_claimed)
		hud.element_selected.connect(_on_element_selected)
		hud.level6_portal_ready.connect(_on_level6_portal_ready)
		hud.level6_portal_entered.connect(_on_level6_portal_entered)
		hud.level7_portal_ready.connect(_on_level7_portal_ready)
	if generator:
		generator.room_entered.connect(_on_room_entered)
		generator.room_cleared.connect(_on_room_cleared)
		generator.room_enemies_spawned.connect(_on_room_enemies_spawned)
		generator.princess_rescued.connect(_on_princess_rescued)

	# Build an initial preview dungeon behind the Start Menu
	_build_run()

func _on_new_run_requested() -> void:
	_current_level = 1
	_reset_progression_next_build = true
	_build_run()

func _on_restart_requested() -> void:
	randomize()
	_build_run()

func _on_next_level_requested() -> void:
	if _current_level >= MAX_LEVEL:
		return
	_current_level += 1
	_build_run()

func _on_debug_level_requested(level: int) -> void:
	_current_level = clampi(level, 1, MAX_LEVEL)
	_build_run()

func _on_debug_boss_warp_requested(level: int) -> void:
	_current_level = clampi(level, 1, MAX_LEVEL)
	_pending_boss_warp_level = _current_level
	_build_run()

func _build_run() -> void:
	if not generator:
		return

	_pending_boss_chest_count = 0
	_stage_portal = null
	if player:
		player.global_position = Vector2(-99999, -99999)
	var room_count := 7 + (_current_level - 1) * 2
	var info := generator.generate_dungeon(room_count, _current_level)
	var warp_level := _pending_boss_warp_level
	_pending_boss_warp_level = 0
	var spawn_target: Vector2 = info.get("spawn_pos", Vector2(450, 440))
	if warp_level > 0 and generator:
		var outside_pos := generator.get_boss_entrance_outside_pos()
		if outside_pos != Vector2.ZERO:
			spawn_target = outside_pos
	if player:
		player.reset_for_new_run(spawn_target, _reset_progression_next_build)
	_reset_progression_next_build = false

	# Wait one idle frame for queued-free old enemies to clear before wiring new ones
	call_deferred("_wire_run_entities", info, warp_level, spawn_target)

func _wire_run_entities(info: Dictionary, warp_level: int = 0, spawn_target: Vector2 = Vector2.ZERO) -> void:
	if hud:
		hud.set_dungeon_info(info)
		if warp_level > 0:
			print("[DEBUG] Warped outside Level %d Boss Room at %s" % [warp_level, str(spawn_target)])
			hud.show_banner("DEBUG: LV %d BOSS ENTRANCE" % warp_level, Color(0.95, 0.78, 0.28))
		elif player:
			player.equip_element(player.active_element)

	if enemies_root:
		_wire_enemy_list(enemies_root.get_children())
	if _current_level == 6 and generator and is_instance_valid(generator.level6_portal):
		if not generator.level6_portal.portal_interacted.is_connected(_on_level6_portal_interacted):
			generator.level6_portal.portal_interacted.connect(_on_level6_portal_interacted)
	if _current_level == 7 and generator and is_instance_valid(generator.level7_portal):
		if not generator.level7_portal.portal_interacted.is_connected(_on_level7_portal_interacted):
			generator.level7_portal.portal_interacted.connect(_on_level7_portal_interacted)

func _on_room_enemies_spawned(enemies: Array[Enemy]) -> void:
	_wire_enemy_list(enemies)

func _wire_enemy_list(enemies: Array) -> void:
	for node in enemies:
		if node is Enemy and is_instance_valid(node) and not node.is_queued_for_deletion():
			if not node.defeated.is_connected(_on_enemy_defeated):
				node.defeated.connect(_on_enemy_defeated)
			if not node.boss_defeated.is_connected(_on_boss_defeated):
				node.boss_defeated.connect(_on_boss_defeated)
			if not node.health_changed.is_connected(_on_enemy_health_changed):
				node.health_changed.connect(_on_enemy_health_changed)

func _on_element_selected(element_id: String) -> void:
	if player:
		player.equip_element(element_id)

func _on_room_entered(room_data: Dictionary) -> void:
	if hud:
		hud.on_room_entered(room_data)

func _on_room_cleared(room_data: Dictionary) -> void:
	if _current_level == 7 and room_data.get("kind", 0) == DungeonGenerator.RoomKind.ENTRANCE:
		SFX.play("block_break")
		SFX.play("chest_open")
		if player and player.has_method("_trigger_shake"):
			player._trigger_shake(6.0, 0.25)
		if hud:
			hud.show_banner("THE BOSS GATE IS OPEN!", Color(1.0, 0.78, 0.28))
	if hud:
		hud.on_room_cleared(room_data)

func _on_princess_rescued() -> void:
	if hud and hud.has_method("on_princess_rescued"):
		hud.on_princess_rescued()

func _on_enemy_defeated(enemy: Enemy) -> void:
	if hud:
		hud.on_enemy_defeated(enemy)

func _on_boss_defeated(enemy: Enemy) -> void:
	if not props_root or _current_level < 1 or _current_level >= MAX_LEVEL:
		return

	var portal_pos := enemy.global_position
	if generator:
		var boss_center := generator.get_boss_room_center_pos()
		if boss_center != Vector2.ZERO:
			portal_pos = boss_center

	if not is_instance_valid(_stage_portal):
		var portal := STAGE_PORTAL_SCENE.instantiate() as Level6Portal
		if portal:
			portal.portal_interacted.connect(_on_stage_portal_interacted)
			props_root.call_deferred("add_child", portal)
			portal.set_deferred("global_position", portal_pos)
			portal.call_deferred("activate")
			_stage_portal = portal
			if hud:
				hud.show_banner("PORTAL OPENED IN THE BOSS ROOM!", Color(0.55, 0.88, 1.0))

	var ability_id := ""
	match _current_level:
		2:
			ability_id = "water"
		4:
			ability_id = "fire"
		6:
			ability_id = "earth"
		_:
			return
	var chest := CHEST_SCENE.instantiate() as DungeonChest
	chest.boss_reward_ability = ability_id
	chest.boss_reward_level = _current_level
	chest.locked = false
	chest.boss_reward_chest_opened.connect(_on_boss_reward_chest_opened)
	props_root.call_deferred("add_child", chest)
	var chest_pos := enemy.global_position
	if chest_pos.distance_to(portal_pos) < 56.0:
		chest_pos = portal_pos + Vector2(0.0, 64.0)
	chest.set_deferred("global_position", chest_pos)
	_pending_boss_chest_count += 1
	if hud:
		hud.set_pending_boss_chest(true)
		hud.show_banner("REWARD CHEST & PORTAL SPAWNED!", Color(0.95, 0.82, 0.35))

func _on_boss_reward_chest_opened(_chest: DungeonChest, ability_id: String, reward_level: int) -> void:
	if hud:
		hud.show_boss_reward_overlay(ability_id, reward_level)

func _on_boss_reward_claimed(ability_id: String) -> void:
	_pending_boss_chest_count = maxi(0, _pending_boss_chest_count - 1)
	if player:
		player.unlock_elemental_ability(ability_id)
	if hud:
		hud.set_pending_boss_chest(_pending_boss_chest_count > 0)
		hud.resume_bgm_after_reward()
		if _pending_boss_chest_count <= 0:
			hud.show_banner("ENTER THE PORTAL TO ADVANCE!", Color(0.55, 0.88, 1.0))

func _on_stage_portal_interacted() -> void:
	if _current_level >= 1 and _current_level < MAX_LEVEL:
		_on_next_level_requested()

func _on_level6_portal_ready() -> void:
	if _current_level == 6 and generator and is_instance_valid(generator.level6_portal):
		generator.level6_portal.activate()

func _on_level6_portal_interacted() -> void:
	if _current_level != 6 or not generator or not hud:
		return
	if generator.are_all_combat_rooms_cleared():
		hud.show_level6_portal_choice()
	else:
		var counts := generator.get_cleared_combat_room_counts()
		hud.show_level6_portal_warning(counts.x, counts.y)

func _on_level6_portal_entered() -> void:
	if _current_level == 6:
		_on_next_level_requested()

func _on_level7_portal_ready() -> void:
	if _current_level == 7 and generator and is_instance_valid(generator.level7_portal):
		generator.level7_portal.activate()

func _on_level7_portal_interacted() -> void:
	if _current_level == 7 and hud and hud.has_method("complete_level7_victory"):
		hud.complete_level7_victory()

func _on_enemy_health_changed(enemy: Enemy, cur_hp: int, max_hp: int) -> void:
	if hud:
		hud.on_enemy_health_changed(enemy, cur_hp, max_hp)
