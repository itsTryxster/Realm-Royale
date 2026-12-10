extends Node2D
class_name DungeonGenerator

## Generates a procedural random dungeon using Godot TileMapLayers,
## animated props, and traps.

signal dungeon_generated(info: Dictionary)
signal room_entered(room_data: Dictionary)
signal room_cleared(room_data: Dictionary)
signal room_enemies_spawned(enemies: Array[Enemy])
signal princess_rescued

const TILE_SIZE := 64 # World tile size (16px native * 4x TileMapLayer scale)
const ATLAS_TILE_SIZE := 16 # Native pixel size in PNG/walls_floor.png
const CELL_STRIDE := Vector2i(24, 15) # Macro-grid spacing in tiles (1536 x 960 px)

# Source 0: PNG/walls_floor.png (13 x 23 grid of 16x16 tiles)
const FLOOR_MAIN := Vector2i(1, 10)
const FLOOR_TOP_EDGE := Vector2i(1, 9)
const FLOOR_BRICK_A := Vector2i(0, 21)
const FLOOR_BRICK_B := Vector2i(1, 21)
const FLOOR_BRICK_C := Vector2i(0, 22)
const FLOOR_BRICK_D := Vector2i(1, 22)
const VOID_TILE := Vector2i(1, 1)

const WALL_TOP_UPPER := Vector2i(4, 13)
const WALL_TOP_LOWER := Vector2i(4, 14)
const WALL_LEFT := Vector2i(0, 1)
const WALL_RIGHT := Vector2i(2, 1)
const WALL_BOTTOM := Vector2i(1, 2)
const WALL_SOLID := Vector2i(4, 13)

const CORNER_NW := Vector2i(0, 0)
const CORNER_NE := Vector2i(2, 0)
const CORNER_SW := Vector2i(0, 2)
const CORNER_SE := Vector2i(2, 2)
const CORNER_INNER := Vector2i(1, 13)
const ARCH_LEFT_TOP := Vector2i(5, 13)
const ARCH_LEFT_BOT := Vector2i(5, 14)
const ARCH_RIGHT_TOP := Vector2i(3, 13)
const ARCH_RIGHT_BOT := Vector2i(3, 14)
const DOOR_THRESHOLD := Vector2i(1, 9)

# Decorative solid wall doors & alcoves from Source 0 (PNG/walls_floor.png)
const WF_WOOD_DOOR_TL := Vector2i(5, 19)
const WF_WOOD_DOOR_TR := Vector2i(6, 19)
const WF_WOOD_DOOR_BL := Vector2i(5, 20)
const WF_WOOD_DOOR_BR := Vector2i(6, 20)
const WF_GATE_DOOR_TL := Vector2i(7, 19)
const WF_GATE_DOOR_TR := Vector2i(8, 19)
const WF_GATE_DOOR_BL := Vector2i(7, 20)
const WF_GATE_DOOR_BR := Vector2i(8, 20)
const WF_ALCOVE_TOP := Vector2i(9, 19)
const WF_ALCOVE_BOT := Vector2i(9, 20)

# Raised stone dais (9-slice on CarpetDecorLayer)
const DAIS_TL := Vector2i(0, 5)
const DAIS_T := Vector2i(1, 5)
const DAIS_TR := Vector2i(2, 5)
const DAIS_L := Vector2i(0, 6)
const DAIS_C := Vector2i(1, 6)
const DAIS_R := Vector2i(2, 6)
const DAIS_BL := Vector2i(0, 7)
const DAIS_B := Vector2i(1, 7)
const DAIS_BR := Vector2i(2, 7)

const WALLS_FLOOR_TEX := preload("res://PNG/walls_floor.png")
const CRACKS_FLOOR_TEX := preload("res://PNG/decorative_cracks_floor.png")
const WATER_COAST_TEX := preload("res://PNG/Water_coasts_animation.png")
const WALL_CRACKS_TEX := preload("res://PNG/decorative_cracks_walls.png")
const FIRE_ZONE_TEX := preload("res://Dungeon tileset.png")
const CREEPY_CRYPT_TEX := preload("res://assets/dungeon/level5to6/TGOD_CreepyCrypt.png")
const ENEMY_SCENE := preload("res://enemy.tscn")
const ENEMY_CRIMSON_IMP_SCENE := preload("res://enemies/crimson_imp.tscn")
const ENEMY_DEMON_HAMMER_SCENE := preload("res://enemies/demon_hammer_warrior.tscn")
const ENEMY_DEMON_WINGBLADE_SCENE := preload("res://enemies/demon_wingblade.tscn")
const BOSS_DEMONIC_REAPER_SCENE := preload("res://enemies/demonic_reaper_boss.tscn")
const BOSS_PIXEL_DEMONESS_SCENE := preload("res://enemies/pixel_demoness_boss.tscn")
const ENEMY_DARK_KNIGHT_SHIELD_SCENE := preload("res://enemies/dark_knight_shield.tscn")
const ENEMY_DARK_KNIGHT_SPEAR_SCENE := preload("res://enemies/dark_knight_spear.tscn")
const ENEMY_MINOTAUR_WARRIOR_SCENE := preload("res://enemies/minotaur_warrior.tscn")
const BOSS_MAGMA_GOLEM_SCENE := preload("res://enemies/magma_golem_boss.tscn")
const BOSS_DEMONIC_KNIGHT_SCENE := preload("res://enemies/demonic_knight_boss.tscn")
const BOSS_CRIMSON_WARLOCK_SCENE := preload("res://enemies/crimson_warlock_boss.tscn")
const BOSS_DEMON_SLIME_SCENE := preload("res://enemies/boss_demon_slime.tscn")
const PRINCESS_SCRIPT := preload("res://princess.gd")
const BOSS_KEY_SCRIPT := preload("res://boss_key.gd")
const PROP_SCENE := preload("res://dungeon_prop.tscn")
const CHEST_SCENE := preload("res://chest.tscn")
const LEVEL6_PORTAL_SCENE := preload("res://level6_portal.tscn")
const BARRIER_SCRIPT := preload("res://room_barrier.gd")
const ROOM_CTRL_SCRIPT := preload("res://room_controller.gd")
const DUNGEON_FX_SCRIPT := preload("res://dungeon_fx.gd")
const DUNGEON_TRAP_SCRIPT := preload("res://dungeon_trap.gd")
const TORCH_GLOW_SCRIPT := preload("res://torch_glow.gd")

# Source 2: Dungeon tileset.png (24 x 12 grid of 16x16 tiles, used for Levels 3 & 4)
const FZ_VOID := Vector2i(0, 0)
const FZ_FLOOR_MAIN := Vector2i(10, 8)
const FZ_STAIRS := Vector2i(9, 1)
const FZ_GRATE := Vector2i(9, 2)

const FZ_WALL_TOP_UPPER := Vector2i(0, 1)
const FZ_WALL_TOP_UPPER_ALT := Vector2i(1, 1)
const FZ_WALL_TOP_LOWER := Vector2i(0, 2)
const FZ_WALL_TOP_LOWER_ALT := Vector2i(1, 2)
const FZ_WALL_TOP_CRACK := Vector2i(2, 3)
const FZ_WALL_LEFT := Vector2i(2, 1)
const FZ_WALL_RIGHT := Vector2i(2, 1)
const FZ_WALL_BOTTOM_CAP := Vector2i(0, 1)
const FZ_WALL_BOTTOM_FACE := Vector2i(0, 2)

const FZ_CORNER_NW := Vector2i(2, 0)
const FZ_CORNER_NE := Vector2i(4, 0)
const FZ_CORNER_SW := Vector2i(2, 1)
const FZ_CORNER_SE := Vector2i(2, 1)
const FZ_CORNER_INNER := Vector2i(2, 1)
const FZ_ARCH_UPPER := Vector2i(5, 0)
const FZ_ARCH_LOWER := Vector2i(5, 1)

const FZ_WALL_BANNER_RED_TOP := Vector2i(0, 3)
const FZ_WALL_BANNER_RED_BOT := Vector2i(0, 4)
const FZ_WALL_BANNER_BLUE_TOP := Vector2i(5, 3)
const FZ_WALL_BANNER_BLUE_BOT := Vector2i(5, 4)
const FZ_WALL_GRATE_TOP := Vector2i(1, 3)
const FZ_WALL_GRATE_BOT := Vector2i(1, 4)
const FZ_WALL_ALCOVE_TOP := Vector2i(4, 3)
const FZ_WALL_ALCOVE_BOT := Vector2i(4, 4)
const FZ_WALL_FIRE_TOP := Vector2i(8, 3)
const FZ_WALL_FIRE_BOT := Vector2i(8, 4)
const FZ_WALL_TORCH_TOP := Vector2i(11, 5)
const FZ_WALL_TORCH_BOT := Vector2i(11, 6)
const FZ_GOLD_DOOR_TL := Vector2i(0, 5)
const FZ_GOLD_DOOR_TC := Vector2i(1, 5)
const FZ_GOLD_DOOR_TR := Vector2i(2, 5)
const FZ_GOLD_DOOR_BL := Vector2i(0, 6)
const FZ_GOLD_DOOR_BC := Vector2i(1, 6)
const FZ_GOLD_DOOR_BR := Vector2i(2, 6)

const FZ_DAIS_TL := Vector2i(4, 9)
const FZ_DAIS_T := Vector2i(5, 9)
const FZ_DAIS_TR := Vector2i(6, 9)
const FZ_DAIS_L := Vector2i(4, 10)
const FZ_DAIS_C := Vector2i(5, 10)
const FZ_DAIS_R := Vector2i(6, 10)
const FZ_DAIS_BL := Vector2i(4, 11)
const FZ_DAIS_B := Vector2i(5, 11)
const FZ_DAIS_BR := Vector2i(6, 11)

# Source 3: TGOD_CreepyCrypt.png (20 x 21 grid of 16x16 tiles, used for Levels 5 & 6)
const CC_VOID := Vector2i(1, 10)
const CC_FLOOR_MAIN := Vector2i(1, 1)
const CC_WALL_TOP_CAP := Vector2i(1, 11)
const CC_WALL_BRICK_UPPER := Vector2i(4, 5)
const CC_WALL_BRICK_UPPER_L := Vector2i(3, 5)
const CC_WALL_BRICK_UPPER_R := Vector2i(5, 5)
const CC_WALL_BRICK_LOWER := Vector2i(4, 7)
const CC_WALL_BRICK_LOWER_L := Vector2i(3, 7)
const CC_WALL_BRICK_LOWER_R := Vector2i(5, 7)
const CC_WALL_LEFT := Vector2i(2, 10)
const CC_WALL_RIGHT := Vector2i(0, 10)
const CC_WALL_BOTTOM := Vector2i(1, 9)

const CC_CORNER_NW := Vector2i(6, 11)
const CC_CORNER_NE := Vector2i(5, 11)
const CC_CORNER_SW := Vector2i(6, 10)
const CC_CORNER_SE := Vector2i(5, 10)
const CC_CORNER_OUTER_SW := Vector2i(2, 9)
const CC_CORNER_OUTER_SE := Vector2i(0, 9)

const CC_ARCH_L_TOP := Vector2i(17, 13)
const CC_ARCH_L_BOT := Vector2i(17, 14)
const CC_ARCH_R_TOP := Vector2i(19, 13)
const CC_ARCH_R_BOT := Vector2i(19, 14)

const CC_ANGEL_L_TOP := Vector2i(3, 8)
const CC_ANGEL_R_TOP := Vector2i(4, 8)
const CC_ANGEL_L_BOT := Vector2i(3, 9)
const CC_ANGEL_R_BOT := Vector2i(4, 9)
const CC_URN_TOP := Vector2i(5, 8)
const CC_URN_BOT := Vector2i(5, 9)
const CC_TABLET_L_TOP := Vector2i(4, 14)
const CC_TABLET_R_TOP := Vector2i(5, 14)
const CC_TABLET_L_BOT := Vector2i(4, 15)
const CC_TABLET_R_BOT := Vector2i(5, 15)
const CC_OSSUARY_TL := Vector2i(3, 12)
const CC_OSSUARY_TC := Vector2i(4, 12)
const CC_OSSUARY_TR := Vector2i(5, 12)
const CC_OSSUARY_BL := Vector2i(3, 13)
const CC_OSSUARY_BC := Vector2i(4, 13)
const CC_OSSUARY_BR := Vector2i(5, 13)

enum RoomKind {
	ENTRANCE,
	EMBER,
	PILLAR_HALL,
	VAULT,
	BARRACKS,
	BOSS,
}

const ROOM_DISPLAY_NAMES := {
	RoomKind.ENTRANCE: "Entrance Hall",
	RoomKind.EMBER: "Ember Chamber",
	RoomKind.PILLAR_HALL: "Pillar Hall",
	RoomKind.VAULT: "Storage Vault",
	RoomKind.BARRACKS: "Guard Barracks",
	RoomKind.BOSS: "Throne Sanctum",
}

const MAX_LEVEL := 7

const LEVEL2_ROOM_DISPLAY_NAMES := {
	RoomKind.ENTRANCE: "Crypt Entrance",
	RoomKind.EMBER: "Ashen Gallery",
	RoomKind.PILLAR_HALL: "Burial Hall",
	RoomKind.VAULT: "Relic Vault",
	RoomKind.BARRACKS: "Ashen Barracks",
	RoomKind.BOSS: "Warden's Sanctum",
}

const LEVEL3_ROOM_DISPLAY_NAMES := {
	RoomKind.ENTRANCE: "Cavern Gate",
	RoomKind.EMBER: "Crimson Gallery",
	RoomKind.PILLAR_HALL: "Bloodstone Hall",
	RoomKind.VAULT: "Smuggler's Vault",
	RoomKind.BARRACKS: "Warband Barracks",
	RoomKind.BOSS: "Crimson Sanctum",
}

const LEVEL4_ROOM_DISPLAY_NAMES := {
	RoomKind.ENTRANCE: "Abyssal Gate",
	RoomKind.EMBER: "Rift Chamber",
	RoomKind.PILLAR_HALL: "Obsidian Hall",
	RoomKind.VAULT: "Forbidden Vault",
	RoomKind.BARRACKS: "Doom Barracks",
	RoomKind.BOSS: "Warlock's Sanctum",
}

const LEVEL5_ROOM_DISPLAY_NAMES := {
	RoomKind.ENTRANCE: "Crypt Vestibule",
	RoomKind.EMBER: "Catacomb Nave",
	RoomKind.PILLAR_HALL: "Ossuary Hall",
	RoomKind.VAULT: "Cursed Reliquary",
	RoomKind.BARRACKS: "Boneguard Keep",
	RoomKind.BOSS: "Bone Throne",
}

const LEVEL6_ROOM_DISPLAY_NAMES := {
	RoomKind.ENTRANCE: "Catacomb Abyss",
	RoomKind.EMBER: "Lich's Gallery",
	RoomKind.PILLAR_HALL: "Sepulcher Hall",
	RoomKind.VAULT: "Phylactery Vault",
	RoomKind.BARRACKS: "Deathknight Bastion",
	RoomKind.BOSS: "Warlock's Ossuary",
}

const LEVEL7_ROOM_DISPLAY_NAMES := {
	RoomKind.ENTRANCE: "Vanguard Chamber",
	RoomKind.EMBER: "Ember Chamber",
	RoomKind.PILLAR_HALL: "Pillar Hall",
	RoomKind.VAULT: "Storage Vault",
	RoomKind.BARRACKS: "Guard Barracks",
	RoomKind.BOSS: "Throne Sanctum",
}

const LEVEL_LAYER_TINTS := {
	1: Color.WHITE,
	2: Color(0.90, 0.94, 1.05),
	3: Color.WHITE,
	4: Color(0.92, 0.84, 1.06),
	5: Color.WHITE,
	6: Color(0.90, 0.85, 1.06),
	7: Color(1.02, 0.88, 0.86),
}

@export var ground_layer_path: NodePath
@export var decor_layer_path: NodePath
@export var props_root_path: NodePath
@export var triggers_root_path: NodePath
@export var barriers_root_path: NodePath
@export var enemies_root_path: NodePath
@export var lights_root_path: NodePath

var rng := RandomNumberGenerator.new()
var rooms: Dictionary = {} # Vector2i -> Dictionary
var corridors: Array[Dictionary] = [] # {a: Vector2i, b: Vector2i}
var _walkable: Dictionary = {} # Vector2i -> true
var _torch_tiles: Dictionary = {} # Vector2i -> true

var _ground_layer: TileMapLayer
var _decor_layer: TileMapLayer
var _props_root: Node2D
var _triggers_root: Node2D
var _barriers_root: Node2D
var _enemies_root: Node2D
var _lights_root: Node2D
var _runtime_tileset: TileSet = null
var _base_atlas_source_id: int = 0
var _atlas_source_id: int = 0
var _cracks_source_id: int = 1
var _firezone_source_id: int = 2
var _crypt_source_id: int = 3
var _water_source_id: int = 4
var _wall_cracks_source_id: int = 5
var _current_level: int = 1
var level6_portal: Level6Portal = null
var level7_portal: Level6Portal = null

func _is_fire_zone_level() -> bool:
	return _current_level == 3 or _current_level == 4 or _current_level == 7

func _is_creepy_crypt_level() -> bool:
	return _current_level == 5 or _current_level == 6

func _active_source_id() -> int:
	if _is_creepy_crypt_level():
		return _crypt_source_id
	if _is_fire_zone_level():
		return _firezone_source_id
	return _base_atlas_source_id

func _ensure_tileset() -> TileSet:
	if _runtime_tileset != null:
		_atlas_source_id = _active_source_id()
		return _runtime_tileset

	var ts := TileSet.new()
	ts.tile_size = Vector2i(ATLAS_TILE_SIZE, ATLAS_TILE_SIZE)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var atlas := TileSetAtlasSource.new()
	atlas.resource_name = "WallsFloorAtlas"
	atlas.texture = WALLS_FLOOR_TEX
	atlas.texture_region_size = Vector2i(ATLAS_TILE_SIZE, ATLAS_TILE_SIZE)
	_base_atlas_source_id = ts.add_source(atlas, 0)

	var cracks := TileSetAtlasSource.new()
	cracks.resource_name = "FloorCracksAtlas"
	cracks.texture = CRACKS_FLOOR_TEX
	cracks.texture_region_size = Vector2i(ATLAS_TILE_SIZE, ATLAS_TILE_SIZE)
	_cracks_source_id = ts.add_source(cracks, 1)

	var fz := TileSetAtlasSource.new()
	fz.resource_name = "FireZoneAtlas"
	fz.texture = FIRE_ZONE_TEX
	fz.texture_region_size = Vector2i(ATLAS_TILE_SIZE, ATLAS_TILE_SIZE)
	_firezone_source_id = ts.add_source(fz, 2)

	var cc := TileSetAtlasSource.new()
	cc.resource_name = "CreepyCryptAtlas"
	cc.texture = CREEPY_CRYPT_TEX
	cc.texture_region_size = Vector2i(ATLAS_TILE_SIZE, ATLAS_TILE_SIZE)
	_crypt_source_id = ts.add_source(cc, 3)

	var full_box := PackedVector2Array([
		Vector2(-8, -8),
		Vector2(8, -8),
		Vector2(8, 8),
		Vector2(-8, 8),
	])

	var solid_tiles: Array[Vector2i] = [
		VOID_TILE,
		WALL_TOP_UPPER, WALL_TOP_LOWER,
		WALL_LEFT, WALL_RIGHT, WALL_BOTTOM, WALL_SOLID,
		CORNER_NW, CORNER_NE, CORNER_SW, CORNER_SE, CORNER_INNER,
		ARCH_LEFT_TOP, ARCH_LEFT_BOT, ARCH_RIGHT_TOP, ARCH_RIGHT_BOT,
		WF_WOOD_DOOR_TL, WF_WOOD_DOOR_TR, WF_WOOD_DOOR_BL, WF_WOOD_DOOR_BR,
		WF_GATE_DOOR_TL, WF_GATE_DOOR_TR, WF_GATE_DOOR_BL, WF_GATE_DOOR_BR,
		WF_ALCOVE_TOP, WF_ALCOVE_BOT,
	]

	for y in range(23):
		for x in range(13):
			var coord := Vector2i(x, y)
			atlas.create_tile(coord)
			if solid_tiles.has(coord):
				var td: TileData = atlas.get_tile_data(coord, 0)
				if td:
					td.add_collision_polygon(0)
					td.set_collision_polygon_points(0, 0, full_box)

	for y in range(15):
		for x in range(8):
			cracks.create_tile(Vector2i(x, y))

	var solid_fz_tiles: Array[Vector2i] = [
		FZ_VOID,
		FZ_WALL_TOP_UPPER, FZ_WALL_TOP_UPPER_ALT,
		FZ_WALL_TOP_LOWER, FZ_WALL_TOP_LOWER_ALT, FZ_WALL_TOP_CRACK,
		FZ_WALL_LEFT, FZ_WALL_RIGHT,
		FZ_CORNER_NW, FZ_CORNER_NE,
		FZ_ARCH_UPPER, FZ_ARCH_LOWER,
		FZ_WALL_BANNER_RED_TOP, FZ_WALL_BANNER_RED_BOT,
		FZ_WALL_BANNER_BLUE_TOP, FZ_WALL_BANNER_BLUE_BOT,
		FZ_WALL_GRATE_TOP, FZ_WALL_GRATE_BOT,
		FZ_WALL_ALCOVE_TOP, FZ_WALL_ALCOVE_BOT,
		FZ_WALL_FIRE_TOP, FZ_WALL_FIRE_BOT,
		FZ_GOLD_DOOR_TL, FZ_GOLD_DOOR_TC, FZ_GOLD_DOOR_TR,
		FZ_GOLD_DOOR_BL, FZ_GOLD_DOOR_BC, FZ_GOLD_DOOR_BR,
	]

	for y in range(12):
		for x in range(24):
			var coord := Vector2i(x, y)
			fz.create_tile(coord)
			if solid_fz_tiles.has(coord):
				var td: TileData = fz.get_tile_data(coord, 0)
				if td:
					td.add_collision_polygon(0)
					td.set_collision_polygon_points(0, 0, full_box)

	var solid_cc_tiles: Array[Vector2i] = [
		CC_VOID,
		CC_WALL_TOP_CAP,
		CC_WALL_BRICK_UPPER, CC_WALL_BRICK_UPPER_L, CC_WALL_BRICK_UPPER_R,
		CC_WALL_BRICK_LOWER, CC_WALL_BRICK_LOWER_L, CC_WALL_BRICK_LOWER_R,
		CC_WALL_LEFT, CC_WALL_RIGHT, CC_WALL_BOTTOM,
		CC_CORNER_NW, CC_CORNER_NE, CC_CORNER_SW, CC_CORNER_SE,
		CC_CORNER_OUTER_SW, CC_CORNER_OUTER_SE,
		CC_ARCH_L_TOP, CC_ARCH_L_BOT, CC_ARCH_R_TOP, CC_ARCH_R_BOT,
		CC_ANGEL_L_TOP, CC_ANGEL_R_TOP, CC_ANGEL_L_BOT, CC_ANGEL_R_BOT,
		CC_URN_TOP, CC_URN_BOT,
		CC_TABLET_L_TOP, CC_TABLET_R_TOP, CC_TABLET_L_BOT, CC_TABLET_R_BOT,
		CC_OSSUARY_TL, CC_OSSUARY_TC, CC_OSSUARY_TR,
		CC_OSSUARY_BL, CC_OSSUARY_BC, CC_OSSUARY_BR,
	]

	for y in range(21):
		for x in range(20):
			var coord := Vector2i(x, y)
			cc.create_tile(coord)
			if solid_cc_tiles.has(coord):
				var td: TileData = cc.get_tile_data(coord, 0)
				if td:
					td.add_collision_polygon(0)
					td.set_collision_polygon_points(0, 0, full_box)

	var water := TileSetAtlasSource.new()
	water.resource_name = "WaterCoastsAtlas"
	water.texture = WATER_COAST_TEX
	water.texture_region_size = Vector2i(ATLAS_TILE_SIZE, ATLAS_TILE_SIZE)
	_water_source_id = ts.add_source(water, 4)
	for y in range(28):
		for x in range(22):
			var wcoord := Vector2i(x, y)
			water.create_tile(wcoord)
			if x <= 2 and y <= 2:
				var wtd: TileData = water.get_tile_data(wcoord, 0)
				if wtd:
					wtd.add_collision_polygon(0)
					wtd.set_collision_polygon_points(0, 0, full_box)

	var wall_cracks := TileSetAtlasSource.new()
	wall_cracks.resource_name = "WallCracksAtlas"
	wall_cracks.texture = WALL_CRACKS_TEX
	wall_cracks.texture_region_size = Vector2i(ATLAS_TILE_SIZE, ATLAS_TILE_SIZE)
	_wall_cracks_source_id = ts.add_source(wall_cracks, 5)
	for y in range(32):
		for x in range(8):
			wall_cracks.create_tile(Vector2i(x, y))

	_atlas_source_id = _active_source_id()
	_runtime_tileset = ts
	return ts

func _resolve_nodes() -> void:
	_ground_layer = get_node_or_null(ground_layer_path) as TileMapLayer
	_decor_layer = get_node_or_null(decor_layer_path) as TileMapLayer
	var ts := _ensure_tileset()
	if _ground_layer:
		_ground_layer.tile_set = ts
		_ground_layer.scale = Vector2(4, 4)
	if _decor_layer:
		_decor_layer.tile_set = ts
		_decor_layer.scale = Vector2(4, 4)
	_props_root = get_node_or_null(props_root_path) as Node2D
	_triggers_root = get_node_or_null(triggers_root_path) as Node2D
	_barriers_root = get_node_or_null(barriers_root_path) as Node2D
	_enemies_root = get_node_or_null(enemies_root_path) as Node2D
	_lights_root = get_node_or_null(lights_root_path) as Node2D

func clear_dungeon() -> void:
	_resolve_nodes()
	if _ground_layer:
		_ground_layer.clear()
	if _decor_layer:
		_decor_layer.clear()
	for container in [_props_root, _triggers_root, _barriers_root, _enemies_root, _lights_root]:
		if container:
			for child in container.get_children():
				container.remove_child(child)
				child.queue_free()
	rooms.clear()
	corridors.clear()
	_walkable.clear()
	_torch_tiles.clear()
	level6_portal = null
	level7_portal = null

func generate_dungeon(room_count: int = 7, level: int = 1) -> Dictionary:
	_current_level = clampi(level, 1, MAX_LEVEL)
	clear_dungeon()
	rng.randomize()
	if _current_level == 7:
		_build_level7_layout()
	else:
		_build_random_graph(clampi(room_count, 6, 19))

	_paint_all_tiles()
	_populate_all_rooms()

	var start_room: Dictionary = rooms[Vector2i.ZERO]
	var spawn_pos: Vector2 = start_room["center_world"]
	if _current_level == 7:
		spawn_pos = _tile_to_world(Vector2i(start_room["ix0"] + 2, start_room["center_tile"].y))
	var total_enemies := _count_all_enemies()
	var info := {
		"level": _current_level,
		"room_count": rooms.size(),
		"combat_room_count": _count_combat_rooms(),
		"enemy_count": total_enemies,
		"spawn_pos": spawn_pos,
		"start_room_name": start_room["name"],
		"rooms": rooms,
		"corridors": corridors,
	}
	dungeon_generated.emit(info)
	return info

func _build_level7_layout() -> void:
	var vanguard := _make_room_data(Vector2i(0, 0), RoomKind.ENTRANCE, 0)
	vanguard["cleared"] = false
	vanguard["visited"] = true
	rooms[Vector2i(0, 0)] = vanguard

	var throne := _make_room_data(Vector2i(1, 0), RoomKind.BOSS, 1)
	throne["half_w"] = 11
	throne["half_h"] = 6
	var ct: Vector2i = throne["center_tile"]
	throne["ix0"] = ct.x - 11
	throne["ix1"] = ct.x + 11
	throne["iy0"] = ct.y - 6
	throne["iy1"] = ct.y + 6
	rooms[Vector2i(1, 0)] = throne

	_connect_rooms(Vector2i(0, 0), Vector2i(1, 0))

# ==============================================================================
# GRAPH BUILDER
# ==============================================================================

func _build_random_graph(target_rooms: int) -> void:
	var occupied: Array[Vector2i] = [Vector2i.ZERO]
	var edges: Array[Array] = []
	var dirs := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

	var guard_iters := 0
	while occupied.size() < target_rooms and guard_iters < 200:
		guard_iters += 1
		var base_idx := rng.randi_range(0, occupied.size() - 1)
		if occupied.size() > 2 and rng.randf() < 0.55:
			base_idx = rng.randi_range(1, occupied.size() - 1)
		var base: Vector2i = occupied[base_idx]
		var dir: Vector2i = dirs[rng.randi_range(0, dirs.size() - 1)]
		var next_cell := base + dir
		if not occupied.has(next_cell):
			occupied.append(next_cell)
			edges.append([base, next_cell])

	var adj: Dictionary = {}
	for c in occupied:
		adj[c] = []
	for e in edges:
		adj[e[0]].append(e[1])
		adj[e[1]].append(e[0])

	var dist: Dictionary = {Vector2i.ZERO: 0}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		for nb in adj[cur]:
			if not dist.has(nb):
				dist[nb] = dist[cur] + 1
				queue.append(nb)

	var boss_cell := Vector2i.ZERO
	var max_dist := -1
	for c in occupied:
		if c != Vector2i.ZERO and dist.get(c, 0) > max_dist:
			max_dist = dist[c]
			boss_cell = c

	var vault_cell := Vector2i(999, 999)
	for c in occupied:
		if c != Vector2i.ZERO and c != boss_cell and adj[c].size() == 1:
			vault_cell = c
			break
	if vault_cell == Vector2i(999, 999):
		var best_deg := 999
		for c in occupied:
			if c != Vector2i.ZERO and c != boss_cell and adj[c].size() < best_deg:
				best_deg = adj[c].size()
				vault_cell = c

	var combat_kinds := [RoomKind.EMBER, RoomKind.PILLAR_HALL, RoomKind.BARRACKS]
	var kind_idx := 0
	for c in occupied:
		var kind := RoomKind.EMBER
		if c == Vector2i.ZERO:
			kind = RoomKind.ENTRANCE
		elif c == boss_cell:
			kind = RoomKind.BOSS
		elif c == vault_cell:
			kind = RoomKind.VAULT
		else:
			kind = combat_kinds[(kind_idx + rng.randi_range(0, 1)) % combat_kinds.size()]
			kind_idx += 1
		rooms[c] = _make_room_data(c, kind, dist.get(c, 1))

	for e in edges:
		_connect_rooms(e[0], e[1])

func _make_room_data(grid_pos: Vector2i, kind: RoomKind, depth: int) -> Dictionary:
	var half_w := 9
	var half_h := 4
	if kind == RoomKind.VAULT:
		half_w = 7
		half_h = 4
	elif kind == RoomKind.BOSS:
		half_w = 9
		half_h = 5

	var center_tile := Vector2i(grid_pos.x * CELL_STRIDE.x, grid_pos.y * CELL_STRIDE.y)
	var ix0 := center_tile.x - half_w
	var ix1 := center_tile.x + half_w
	var iy0 := center_tile.y - half_h
	var iy1 := center_tile.y + half_h

	var display_names: Dictionary = _get_room_display_names(_current_level)
	return {
		"grid": grid_pos,
		"kind": kind,
		"name": display_names[kind],
		"level": _current_level,
		"depth": depth,
		"half_w": half_w,
		"half_h": half_h,
		"center_tile": center_tile,
		"center_world": Vector2(center_tile.x * TILE_SIZE + TILE_SIZE * 0.5, center_tile.y * TILE_SIZE + TILE_SIZE * 0.5),
		"ix0": ix0,
		"ix1": ix1,
		"iy0": iy0,
		"iy1": iy1,
		"doors": {"N": false, "S": false, "W": false, "E": false},
		"visited": grid_pos == Vector2i.ZERO,
		"cleared": kind == RoomKind.ENTRANCE,
		"chests": [],
	}

func _connect_rooms(a: Vector2i, b: Vector2i) -> void:
	corridors.append({"a": a, "b": b})
	var diff := b - a
	if diff == Vector2i.UP:
		rooms[a]["doors"]["N"] = true
		rooms[b]["doors"]["S"] = true
	elif diff == Vector2i.DOWN:
		rooms[a]["doors"]["S"] = true
		rooms[b]["doors"]["N"] = true
	elif diff == Vector2i.LEFT:
		rooms[a]["doors"]["W"] = true
		rooms[b]["doors"]["E"] = true
	elif diff == Vector2i.RIGHT:
		rooms[a]["doors"]["E"] = true
		rooms[b]["doors"]["W"] = true

# ==============================================================================
# TILEMAP PAINTING
# ==============================================================================

func _paint_all_tiles() -> void:
	if not _ground_layer:
		return
	_atlas_source_id = _active_source_id()

	# Pass 1: Carve all room floors and corridor floors
	for g in rooms.keys():
		var r: Dictionary = rooms[g]
		for x in range(r["ix0"], r["ix1"] + 1):
			for y in range(r["iy0"], r["iy1"] + 1):
				_set_walkable_floor(Vector2i(x, y), y == r["iy0"])
		_paint_room_floor_texture(r)
		_paint_room_dais(r)

	for corr in corridors:
		_carve_corridor_floor(rooms[corr["a"]], rooms[corr["b"]])

	# Pass 2: Paint perimeter walls ONLY on non-walkable tiles
	for g in rooms.keys():
		_paint_room_walls(rooms[g])

	for corr in corridors:
		_paint_corridor_walls(rooms[corr["a"]], rooms[corr["b"]])

	# Pass 3: Spawn wall torch FX / warm glow
	if _lights_root:
		for tpos in _torch_tiles.keys():
			if _is_creepy_crypt_level():
				var torch_fx: DungeonFx = DUNGEON_FX_SCRIPT.new()
				torch_fx.kind = DungeonFx.FxKind.WALL_TORCH
				torch_fx.creepy_crypt_style = true
				torch_fx.position = Vector2(tpos.x * TILE_SIZE + 32.0, tpos.y * TILE_SIZE + 32.0)
				_lights_root.add_child(torch_fx)
				var glow: TorchGlow = TORCH_GLOW_SCRIPT.new()
				glow.position = Vector2(tpos.x * TILE_SIZE + 32.0, tpos.y * TILE_SIZE + 24.0)
				_lights_root.add_child(glow)
			elif _is_fire_zone_level():
				var glow: TorchGlow = TORCH_GLOW_SCRIPT.new()
				glow.position = Vector2(tpos.x * TILE_SIZE + 32.0, tpos.y * TILE_SIZE + 24.0)
				_lights_root.add_child(glow)
			else:
				var torch_fx: DungeonFx = DUNGEON_FX_SCRIPT.new()
				torch_fx.kind = DungeonFx.FxKind.WALL_TORCH
				torch_fx.position = Vector2(tpos.x * TILE_SIZE + 32.0, tpos.y * TILE_SIZE + 28.0)
				_lights_root.add_child(torch_fx)

	var layer_tint: Color = LEVEL_LAYER_TINTS.get(_current_level, Color.WHITE)
	_ground_layer.modulate = layer_tint
	_ground_layer.update_internals()
	if _decor_layer:
		_decor_layer.modulate = layer_tint
		_decor_layer.update_internals()

func _set_walkable_floor(tile: Vector2i, is_top_edge: bool) -> void:
	_walkable[tile] = true
	if _is_creepy_crypt_level():
		_ground_layer.set_cell(tile, _atlas_source_id, CC_FLOOR_MAIN)
		return
	if _is_fire_zone_level():
		_ground_layer.set_cell(tile, _atlas_source_id, FZ_FLOOR_MAIN)
		return
	var chosen := FLOOR_TOP_EDGE if is_top_edge else FLOOR_MAIN
	_ground_layer.set_cell(tile, _atlas_source_id, chosen)

func _paint_room_floor_texture(r: Dictionary) -> void:
	var ix0: int = r["ix0"]
	var ix1: int = r["ix1"]
	var iy0: int = r["iy0"]
	var iy1: int = r["iy1"]
	var cx: int = r["center_tile"].x
	var cy: int = r["center_tile"].y
	var kind: RoomKind = r["kind"]

	if _is_creepy_crypt_level():
		var cc_alts: Array[Vector2i] = [
			Vector2i(3, 2), Vector2i(4, 2), Vector2i(6, 1),
			Vector2i(8, 2), Vector2i(9, 2),
		]
		var patch_count: int = rng.randi_range(9, 15)
		for _i in range(patch_count):
			var tx: int = rng.randi_range(ix0 + 1, ix1 - 1)
			var ty: int = rng.randi_range(iy0 + 1, iy1 - 1)
			if (kind == RoomKind.BOSS or kind == RoomKind.PILLAR_HALL) and absi(tx - cx) <= 1 and absi(ty - cy) <= 1:
				continue
			var ftile: Vector2i = cc_alts[rng.randi_range(0, cc_alts.size() - 1)]
			_ground_layer.set_cell(Vector2i(tx, ty), _atlas_source_id, ftile)

		# Small rubble cobblestone clusters
		for _c in range(2):
			var rx: int = rng.randi_range(ix0 + 2, ix1 - 3)
			var ry: int = rng.randi_range(iy0 + 1, iy1 - 2)
			if (kind == RoomKind.BOSS or kind == RoomKind.PILLAR_HALL or kind == RoomKind.ENTRANCE) and absi(rx - cx) <= 2 and absi(ry - cy) <= 2:
				continue
			_ground_layer.set_cell(Vector2i(rx, ry), _atlas_source_id, Vector2i(6, 1))
			_ground_layer.set_cell(Vector2i(rx + 1, ry), _atlas_source_id, Vector2i(8, 2))
		return

	if _is_fire_zone_level():
		var fz_alts: Array[Vector2i] = [
			Vector2i(9, 8), Vector2i(11, 8), Vector2i(12, 8),
			Vector2i(9, 9), Vector2i(10, 9), Vector2i(11, 9), Vector2i(12, 9),
		]
		var patch_count: int = rng.randi_range(8, 13)
		for _i in range(patch_count):
			var tx: int = rng.randi_range(ix0 + 1, ix1 - 1)
			var ty: int = rng.randi_range(iy0 + 1, iy1 - 1)
			var ftile: Vector2i = fz_alts[rng.randi_range(0, fz_alts.size() - 1)]
			_ground_layer.set_cell(Vector2i(tx, ty), _atlas_source_id, ftile)

		# 2x2 floor craters/cracks from Dungeon tileset.png (cols 7-8, rows 10-11)
		for _c in range(2):
			var kx: int = rng.randi_range(ix0 + 2, ix1 - 3)
			var ky: int = rng.randi_range(iy0 + 1, iy1 - 2)
			if (kind == RoomKind.BOSS or kind == RoomKind.PILLAR_HALL or kind == RoomKind.ENTRANCE) and absi(kx - cx) <= 2 and absi(ky - cy) <= 2:
				continue
			_ground_layer.set_cell(Vector2i(kx, ky), _atlas_source_id, Vector2i(7, 10))
			_ground_layer.set_cell(Vector2i(kx + 1, ky), _atlas_source_id, Vector2i(8, 10))
			_ground_layer.set_cell(Vector2i(kx, ky + 1), _atlas_source_id, Vector2i(7, 11))
			_ground_layer.set_cell(Vector2i(kx + 1, ky + 1), _atlas_source_id, Vector2i(8, 11))
		return

	var brick_choices: Array[Vector2i] = [FLOOR_BRICK_A, FLOOR_BRICK_B, FLOOR_BRICK_C, FLOOR_BRICK_D]

	# Paint cohesive stone-brick flagstone clusters on #5C697F base
	var cluster_count: int = rng.randi_range(6, 9)
	for _i in range(cluster_count):
		var bx: int = rng.randi_range(ix0 + 1, ix1 - 2)
		var by: int = rng.randi_range(iy0 + 1, iy1 - 1)
		var w: int = rng.randi_range(1, 2)
		var h: int = rng.randi_range(1, 2)
		for dx in range(w):
			for dy in range(h):
				var tx: int = bx + dx
				var ty: int = by + dy
				if tx <= ix1 and ty <= iy1 and ty > iy0:
					var btile: Vector2i = brick_choices[(dx + dy * 2 + rng.randi_range(0, 3)) % brick_choices.size()]
					_ground_layer.set_cell(Vector2i(tx, ty), _atlas_source_id, btile)

	# Entrance Hall central flagstone medallion around player spawn
	if kind == RoomKind.ENTRANCE:
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				if absi(dx) + absi(dy) <= 1:
					var btile: Vector2i = brick_choices[(dx + 1 + (dy + 1) * 2) % brick_choices.size()]
					_ground_layer.set_cell(Vector2i(cx + dx, cy + dy), _atlas_source_id, btile)

	# Subtle 2x2 weathered floor cracks on CarpetDecorLayer (matching #5C697F palette, rows 12-13)
	if not _decor_layer:
		return
	var crack_bases: Array[Vector2i] = [
		Vector2i(0, 12),
		Vector2i(2, 12),
		Vector2i(4, 12),
		Vector2i(6, 12),
	]
	var crack_count: int = 3
	for _c in range(crack_count):
		var kx: int = rng.randi_range(ix0 + 2, ix1 - 3)
		var ky: int = rng.randi_range(iy0 + 1, iy1 - 2)
		# Keep center clear in BOSS (for dais) and ENTRANCE (spawn)
		if (kind == RoomKind.BOSS or kind == RoomKind.ENTRANCE) and absi(kx - cx) <= 2 and absi(ky - cy) <= 2:
			continue
		var cbase: Vector2i = crack_bases[rng.randi_range(0, crack_bases.size() - 1)]
		for dx in range(2):
			for dy in range(2):
				_decor_layer.set_cell(Vector2i(kx + dx, ky + dy), _cracks_source_id, Vector2i(cbase.x + dx, cbase.y + dy))

func _paint_room_dais(r: Dictionary) -> void:
	if not _decor_layer:
		return
	var kind: RoomKind = r["kind"]
	if _is_creepy_crypt_level():
		if kind != RoomKind.BOSS and kind != RoomKind.PILLAR_HALL:
			return
		var tile_c: Vector2i = r["center_tile"]
		for y in range(tile_c.y - 1, tile_c.y + 2):
			for x in range(tile_c.x - 1, tile_c.x + 2):
				var lx := x - (tile_c.x - 1)
				var ly := y - (tile_c.y - 1)
				_decor_layer.set_cell(Vector2i(x, y), _atlas_source_id, Vector2i(lx, ly))
		return

	if _is_fire_zone_level():
		if kind != RoomKind.BOSS and kind != RoomKind.PILLAR_HALL:
			return
		var tile_c: Vector2i = r["center_tile"]
		for y in range(tile_c.y - 1, tile_c.y + 2):
			for x in range(tile_c.x - 1, tile_c.x + 2):
				var tile := FZ_DAIS_C
				if y == tile_c.y - 1:
					tile = FZ_DAIS_TL if x == tile_c.x - 1 else (FZ_DAIS_TR if x == tile_c.x + 1 else FZ_DAIS_T)
				elif y == tile_c.y + 1:
					tile = FZ_DAIS_BL if x == tile_c.x - 1 else (FZ_DAIS_BR if x == tile_c.x + 1 else FZ_DAIS_B)
				else:
					tile = FZ_DAIS_L if x == tile_c.x - 1 else (FZ_DAIS_R if x == tile_c.x + 1 else FZ_GRATE)
				_decor_layer.set_cell(Vector2i(x, y), _atlas_source_id, tile)
		return

	if kind != RoomKind.BOSS:
		return
	var c: Vector2i = r["center_tile"]
	var x0: int = c.x - 1
	var x1: int = c.x + 1
	var y_top: int = c.y - 1
	var y_bot: int = c.y + 1
	for y in range(y_top, y_bot + 1):
		for x in range(x0, x1 + 1):
			var tile := DAIS_C
			if y == y_top:
				tile = DAIS_TL if x == x0 else (DAIS_TR if x == x1 else DAIS_T)
			elif y == y_bot:
				tile = DAIS_BL if x == x0 else (DAIS_BR if x == x1 else DAIS_B)
			else:
				tile = DAIS_L if x == x0 else (DAIS_R if x == x1 else DAIS_C)
			_decor_layer.set_cell(Vector2i(x, y), _atlas_source_id, tile)

func _carve_corridor_floor(ra: Dictionary, rb: Dictionary) -> void:
	var ca: Vector2i = ra["center_tile"]
	var cb: Vector2i = rb["center_tile"]
	if ca.x == cb.x:
		var top_r := ra if ca.y < cb.y else rb
		var bot_r := rb if ca.y < cb.y else ra
		var y_start: int = top_r["iy1"] + 1
		var y_end: int = bot_r["iy0"] - 1
		for y in range(y_start, y_end + 1):
			for dx in [-1, 0, 1]:
				var t := Vector2i(ca.x + dx, y)
				_walkable[t] = true
				if _is_creepy_crypt_level():
					var f := Vector2i(3, 2) if (y == y_start or y >= y_end - 1) else CC_FLOOR_MAIN
					_ground_layer.set_cell(t, _atlas_source_id, f)
				elif _is_fire_zone_level():
					var f := FZ_STAIRS if (y == y_start or y >= y_end - 1) else FZ_FLOOR_MAIN
					_ground_layer.set_cell(t, _atlas_source_id, f)
				else:
					var f := DOOR_THRESHOLD if (y == y_start or y >= y_end - 1) else (FLOOR_BRICK_A if dx == 0 else FLOOR_MAIN)
					_ground_layer.set_cell(t, _atlas_source_id, f)
	else:
		var left_r := ra if ca.x < cb.x else rb
		var right_r := rb if ca.x < cb.x else ra
		var x_start: int = left_r["ix1"] + 1
		var x_end: int = right_r["ix0"] - 1
		for x in range(x_start, x_end + 1):
			for dy in [-1, 0, 1]:
				var t := Vector2i(x, ca.y + dy)
				_walkable[t] = true
				if _is_creepy_crypt_level():
					_ground_layer.set_cell(t, _atlas_source_id, CC_FLOOR_MAIN)
				elif _is_fire_zone_level():
					_ground_layer.set_cell(t, _atlas_source_id, FZ_FLOOR_MAIN)
				else:
					var f := FLOOR_TOP_EDGE if dy == -1 else (DOOR_THRESHOLD if (x == x_start or x == x_end) else (FLOOR_BRICK_B if dy == 0 else FLOOR_MAIN))
					_ground_layer.set_cell(t, _atlas_source_id, f)

func _set_wall_if_solid(tile: Vector2i, atlas_coord: Vector2i) -> void:
	if _walkable.has(tile):
		return
	_ground_layer.set_cell(tile, _atlas_source_id, atlas_coord)

func _paint_room_walls(r: Dictionary) -> void:
	if _is_creepy_crypt_level():
		_paint_creepy_crypt_room_walls(r)
		return
	if _is_fire_zone_level():
		_paint_fire_zone_room_walls(r)
		return

	var ix0: int = r["ix0"]
	var ix1: int = r["ix1"]
	var iy0: int = r["iy0"]
	var iy1: int = r["iy1"]
	var cx: int = r["center_tile"].x
	var cy: int = r["center_tile"].y
	var kind: RoomKind = r["kind"]

	# Top wall (2 tiles high) with animated wall torches, sealed doors, alcoves, and cracks
	for x in range(ix0, ix1 + 1):
		var upper: Vector2i = WALL_TOP_UPPER
		var lower: Vector2i = WALL_TOP_LOWER
		var offset: int = absi(x - cx)
		var near_north_door: bool = r["doors"]["N"] and offset <= 2
		var inner_x: bool = (x >= ix0 + 1 and x <= ix1 - 1)
		var is_torch: bool = (offset == 3 or offset == 6) and inner_x and not near_north_door
		var _has_feature := false

		if inner_x and not near_north_door and not is_torch:
			if not r["doors"]["N"] and (kind == RoomKind.BOSS or kind == RoomKind.VAULT or kind == RoomKind.BARRACKS) and (x == cx or x == cx + 1):
				_has_feature = true
				if kind == RoomKind.BARRACKS:
					upper = WF_GATE_DOOR_TL if x == cx else WF_GATE_DOOR_TR
					lower = WF_GATE_DOOR_BL if x == cx else WF_GATE_DOOR_BR
				else:
					upper = WF_WOOD_DOOR_TL if x == cx else WF_WOOD_DOOR_TR
					lower = WF_WOOD_DOOR_BL if x == cx else WF_WOOD_DOOR_BR
			elif offset == 4 and (kind == RoomKind.BARRACKS or kind == RoomKind.PILLAR_HALL or kind == RoomKind.VAULT or kind == RoomKind.BOSS):
				_has_feature = true
				upper = WF_ALCOVE_TOP
				lower = WF_ALCOVE_BOT

		_set_wall_if_solid(Vector2i(x, iy0 - 2), upper)
		_set_wall_if_solid(Vector2i(x, iy0 - 1), lower)
		if is_torch and not _walkable.has(Vector2i(x, iy0 - 1)):
			_torch_tiles[Vector2i(x, iy0 - 1)] = true

	# North doorway archway jambs
	if r["doors"]["N"]:
		_set_wall_if_solid(Vector2i(cx - 2, iy0 - 2), ARCH_LEFT_TOP)
		_set_wall_if_solid(Vector2i(cx - 2, iy0 - 1), ARCH_LEFT_BOT)
		_set_wall_if_solid(Vector2i(cx + 2, iy0 - 2), ARCH_RIGHT_TOP)
		_set_wall_if_solid(Vector2i(cx + 2, iy0 - 1), ARCH_RIGHT_BOT)

	# Bottom wall
	for x in range(ix0, ix1 + 1):
		_set_wall_if_solid(Vector2i(x, iy1 + 1), WALL_BOTTOM)

	# Left and Right walls
	for y in range(iy0 - 1, iy1 + 1):
		_set_wall_if_solid(Vector2i(ix0 - 1, y), WALL_LEFT)
		_set_wall_if_solid(Vector2i(ix1 + 1, y), WALL_RIGHT)

	# West / East doorway side-caps
	if r["doors"]["W"]:
		_set_wall_if_solid(Vector2i(ix0 - 1, cy - 2), CORNER_INNER)
		_set_wall_if_solid(Vector2i(ix0 - 1, cy + 2), CORNER_INNER)
	if r["doors"]["E"]:
		_set_wall_if_solid(Vector2i(ix1 + 1, cy - 2), CORNER_INNER)
		_set_wall_if_solid(Vector2i(ix1 + 1, cy + 2), CORNER_INNER)

	# Corners
	_set_wall_if_solid(Vector2i(ix0 - 1, iy0 - 2), CORNER_NW)
	_set_wall_if_solid(Vector2i(ix1 + 1, iy0 - 2), CORNER_NE)
	_set_wall_if_solid(Vector2i(ix0 - 1, iy1 + 1), CORNER_SW)
	_set_wall_if_solid(Vector2i(ix1 + 1, iy1 + 1), CORNER_SE)

func _paint_fire_zone_room_walls(r: Dictionary) -> void:
	var ix0: int = r["ix0"]
	var ix1: int = r["ix1"]
	var iy0: int = r["iy0"]
	var iy1: int = r["iy1"]
	var cx: int = r["center_tile"].x
	var kind: RoomKind = r["kind"]

	for x in range(ix0, ix1 + 1):
		var offset: int = absi(x - cx)
		var upper: Vector2i = FZ_WALL_TOP_UPPER_ALT if (x % 2 == 0) else FZ_WALL_TOP_UPPER
		var lower: Vector2i = FZ_WALL_TOP_LOWER_ALT if (x % 3 == 0) else FZ_WALL_TOP_LOWER
		var near_north_door: bool = r["doors"]["N"] and offset <= 2
		var inner_x: bool = (x >= ix0 + 1 and x <= ix1 - 1)

		if inner_x and not near_north_door:
			if not r["doors"]["N"] and (kind == RoomKind.VAULT or kind == RoomKind.BOSS) and absi(x - cx) <= 1:
				if x == cx - 1:
					upper = FZ_GOLD_DOOR_TL
					lower = FZ_GOLD_DOOR_BL
				elif x == cx:
					upper = FZ_GOLD_DOOR_TC
					lower = FZ_GOLD_DOOR_BC
				else:
					upper = FZ_GOLD_DOOR_TR
					lower = FZ_GOLD_DOOR_BR
			elif offset == 3 or offset == 6:
				upper = FZ_WALL_FIRE_TOP
				lower = FZ_WALL_FIRE_BOT
				if not _walkable.has(Vector2i(x, iy0 - 1)):
					_torch_tiles[Vector2i(x, iy0 - 1)] = true
			elif offset == 4:
				var use_red := (_current_level == 3) or (kind == RoomKind.BOSS)
				upper = FZ_WALL_BANNER_RED_TOP if use_red else FZ_WALL_BANNER_BLUE_TOP
				lower = FZ_WALL_BANNER_RED_BOT if use_red else FZ_WALL_BANNER_BLUE_BOT
			elif offset == 1 and not r["doors"]["N"]:
				upper = FZ_WALL_GRATE_TOP
				lower = FZ_WALL_GRATE_BOT
			elif offset == 7:
				upper = FZ_WALL_ALCOVE_TOP
				lower = FZ_WALL_ALCOVE_BOT

		_set_wall_if_solid(Vector2i(x, iy0 - 2), upper)
		_set_wall_if_solid(Vector2i(x, iy0 - 1), lower)

	if r["doors"]["N"]:
		_set_wall_if_solid(Vector2i(cx - 2, iy0 - 2), FZ_ARCH_UPPER)
		_set_wall_if_solid(Vector2i(cx - 2, iy0 - 1), FZ_ARCH_LOWER)
		_set_wall_if_solid(Vector2i(cx + 2, iy0 - 2), FZ_ARCH_UPPER)
		_set_wall_if_solid(Vector2i(cx + 2, iy0 - 1), FZ_ARCH_LOWER)

	for x in range(ix0, ix1 + 1):
		_set_wall_if_solid(Vector2i(x, iy1 + 1), FZ_WALL_BOTTOM_CAP)
		_set_wall_if_solid(Vector2i(x, iy1 + 2), FZ_WALL_BOTTOM_FACE)

	for y in range(iy0 - 1, iy1 + 1):
		_set_wall_if_solid(Vector2i(ix0 - 1, y), FZ_WALL_LEFT)
		_set_wall_if_solid(Vector2i(ix1 + 1, y), FZ_WALL_RIGHT)

	_set_wall_if_solid(Vector2i(ix0 - 1, iy0 - 2), FZ_CORNER_NW)
	_set_wall_if_solid(Vector2i(ix1 + 1, iy0 - 2), FZ_CORNER_NE)
	_set_wall_if_solid(Vector2i(ix0 - 1, iy1 + 1), FZ_CORNER_SW)
	_set_wall_if_solid(Vector2i(ix1 + 1, iy1 + 1), FZ_CORNER_SE)
	_set_wall_if_solid(Vector2i(ix0 - 1, iy1 + 2), FZ_WALL_BOTTOM_FACE)
	_set_wall_if_solid(Vector2i(ix1 + 1, iy1 + 2), FZ_WALL_BOTTOM_FACE)

func _paint_creepy_crypt_room_walls(r: Dictionary) -> void:
	var ix0: int = r["ix0"]
	var ix1: int = r["ix1"]
	var iy0: int = r["iy0"]
	var iy1: int = r["iy1"]
	var cx: int = r["center_tile"].x
	var kind: RoomKind = r["kind"]

	# North wall: 3 tiles high (iy0-3 cap, iy0-2 upper brick, iy0-1 lower brick)
	for x in range(ix0, ix1 + 1):
		var offset: int = absi(x - cx)
		var upper: Vector2i = CC_WALL_BRICK_UPPER_L if (x % 3 == 0) else (CC_WALL_BRICK_UPPER_R if (x % 3 == 1) else CC_WALL_BRICK_UPPER)
		var lower: Vector2i = CC_WALL_BRICK_LOWER_L if (x % 3 == 0) else (CC_WALL_BRICK_LOWER_R if (x % 3 == 1) else CC_WALL_BRICK_LOWER)
		var near_north_door: bool = r["doors"]["N"] and offset <= 2
		var inner_x: bool = (x >= ix0 + 1 and x <= ix1 - 1)

		if inner_x and not near_north_door:
			if not r["doors"]["N"] and (kind == RoomKind.BOSS or kind == RoomKind.BARRACKS or kind == RoomKind.VAULT) and absi(x - cx) <= 1:
				if x == cx - 1:
					upper = CC_OSSUARY_TL
					lower = CC_OSSUARY_BL
				elif x == cx:
					upper = CC_OSSUARY_TC
					lower = CC_OSSUARY_BC
				else:
					upper = CC_OSSUARY_TR
					lower = CC_OSSUARY_BR
			elif x == cx - 5:
				upper = CC_ANGEL_L_TOP
				lower = CC_ANGEL_L_BOT
			elif x == cx - 4:
				upper = CC_ANGEL_R_TOP
				lower = CC_ANGEL_R_BOT
			elif x == cx + 4:
				upper = CC_TABLET_L_TOP
				lower = CC_TABLET_L_BOT
			elif x == cx + 5:
				upper = CC_TABLET_R_TOP
				lower = CC_TABLET_R_BOT
			elif offset == 7:
				upper = CC_URN_TOP
				lower = CC_URN_BOT

		_set_wall_if_solid(Vector2i(x, iy0 - 3), CC_WALL_TOP_CAP)
		_set_wall_if_solid(Vector2i(x, iy0 - 2), upper)
		_set_wall_if_solid(Vector2i(x, iy0 - 1), lower)

		if inner_x and not near_north_door and (offset == 3 or offset == 6):
			if not _walkable.has(Vector2i(x, iy0 - 1)):
				_torch_tiles[Vector2i(x, iy0 - 1)] = true

	if r["doors"]["N"]:
		_set_wall_if_solid(Vector2i(cx - 2, iy0 - 2), CC_ARCH_L_TOP)
		_set_wall_if_solid(Vector2i(cx - 2, iy0 - 1), CC_ARCH_L_BOT)
		_set_wall_if_solid(Vector2i(cx + 2, iy0 - 2), CC_ARCH_R_TOP)
		_set_wall_if_solid(Vector2i(cx + 2, iy0 - 1), CC_ARCH_R_BOT)

	# South wall
	for x in range(ix0, ix1 + 1):
		_set_wall_if_solid(Vector2i(x, iy1 + 1), CC_WALL_BOTTOM)

	# West & East walls
	for y in range(iy0 - 2, iy1 + 1):
		_set_wall_if_solid(Vector2i(ix0 - 1, y), CC_WALL_LEFT)
		_set_wall_if_solid(Vector2i(ix1 + 1, y), CC_WALL_RIGHT)

	# Corners
	_set_wall_if_solid(Vector2i(ix0 - 1, iy0 - 3), CC_CORNER_NW)
	_set_wall_if_solid(Vector2i(ix1 + 1, iy0 - 3), CC_CORNER_NE)
	_set_wall_if_solid(Vector2i(ix0 - 1, iy1 + 1), CC_CORNER_SW)
	_set_wall_if_solid(Vector2i(ix1 + 1, iy1 + 1), CC_CORNER_SE)

func _paint_corridor_walls(ra: Dictionary, rb: Dictionary) -> void:
	var ca: Vector2i = ra["center_tile"]
	var cb: Vector2i = rb["center_tile"]
	var is_fz := _is_fire_zone_level()
	var is_cc := _is_creepy_crypt_level()
	if ca.x == cb.x:
		var top_r := ra if ca.y < cb.y else rb
		var bot_r := rb if ca.y < cb.y else ra
		var y_start: int = top_r["iy1"] + 1
		var y_end: int = bot_r["iy0"] - 1
		if is_cc:
			for y in range(y_start + 1, y_end):
				_set_wall_if_solid(Vector2i(ca.x - 2, y), CC_WALL_LEFT)
				_set_wall_if_solid(Vector2i(ca.x + 2, y), CC_WALL_RIGHT)
			_set_wall_if_solid(Vector2i(ca.x - 2, y_start), CC_CORNER_OUTER_SW)
			_set_wall_if_solid(Vector2i(ca.x + 2, y_start), CC_CORNER_OUTER_SE)
		elif is_fz:
			for y in range(y_start, y_end):
				_set_wall_if_solid(Vector2i(ca.x - 2, y), FZ_WALL_LEFT)
				_set_wall_if_solid(Vector2i(ca.x + 2, y), FZ_WALL_RIGHT)
		else:
			for y in range(y_start + 1, y_end - 1):
				_set_wall_if_solid(Vector2i(ca.x - 2, y), WALL_LEFT)
				_set_wall_if_solid(Vector2i(ca.x + 2, y), WALL_RIGHT)
			_set_wall_if_solid(Vector2i(ca.x - 2, y_start), CORNER_INNER)
			_set_wall_if_solid(Vector2i(ca.x + 2, y_start), CORNER_INNER)
	else:
		var left_r := ra if ca.x < cb.x else rb
		var right_r := rb if ca.x < cb.x else ra
		var x_start: int = left_r["ix1"] + 1
		var x_end: int = right_r["ix0"] - 1
		if is_cc:
			for x in range(x_start, x_end + 1):
				_set_wall_if_solid(Vector2i(x, ca.y - 3), CC_WALL_TOP_CAP)
				_set_wall_if_solid(Vector2i(x, ca.y - 2), CC_WALL_BRICK_LOWER)
				_set_wall_if_solid(Vector2i(x, ca.y + 2), CC_WALL_BOTTOM)
		elif is_fz:
			for x in range(x_start, x_end + 1):
				_set_wall_if_solid(Vector2i(x, ca.y - 3), FZ_WALL_TOP_UPPER)
				_set_wall_if_solid(Vector2i(x, ca.y - 2), FZ_WALL_TOP_LOWER)
				_set_wall_if_solid(Vector2i(x, ca.y + 2), FZ_WALL_BOTTOM_CAP)
				_set_wall_if_solid(Vector2i(x, ca.y + 3), FZ_WALL_BOTTOM_FACE)
		else:
			for x in range(x_start + 1, x_end):
				_set_wall_if_solid(Vector2i(x, ca.y - 3), WALL_TOP_UPPER)
				_set_wall_if_solid(Vector2i(x, ca.y - 2), WALL_TOP_LOWER)
				_set_wall_if_solid(Vector2i(x, ca.y + 2), WALL_BOTTOM)

# ==============================================================================
# ROOM PROPS, CHESTS, BARRIERS, TRIGGERS & ENEMIES
# ==============================================================================

func _populate_all_rooms() -> void:
	var room_idx := 0
	for g in rooms.keys():
		var r: Dictionary = rooms[g]
		room_idx += 1
		var group_name := StringName("room_%d_enemies" % room_idx)
		r["enemy_group"] = group_name

		_spawn_room_props(r)
		_spawn_room_enemies(r, group_name)
		_spawn_room_controller_and_barriers(r, group_name, room_idx)

	if _current_level >= 2:
		var corr_idx := 0
		for corr in corridors:
			if corr_idx % 2 == 0:
				var ra: Dictionary = rooms[corr["a"]]
				var rb: Dictionary = rooms[corr["b"]]
				var ca: Vector2i = ra["center_tile"]
				var cb: Vector2i = rb["center_tile"]
				if ca.x == cb.x:
					var top_r := ra if ca.y < cb.y else rb
					var bot_r := rb if ca.y < cb.y else ra
					var y_start: int = top_r["iy1"] + 1
					var y_end: int = bot_r["iy0"] - 1
					if y_end - y_start >= 3:
						_spawn_trap(Vector2i(ca.x, int(float(y_start + y_end) / 2.0)), corr_idx % 3)
				else:
					var left_r := ra if ca.x < cb.x else rb
					var right_r := rb if ca.x < cb.x else ra
					var x_start: int = left_r["ix1"] + 1
					var x_end: int = right_r["ix0"] - 1
					if x_end - x_start >= 3:
						_spawn_trap(Vector2i(int(float(x_start + x_end) / 2.0), ca.y), corr_idx % 3)
			corr_idx += 1

func _tile_to_world(tile: Vector2i) -> Vector2:
	return Vector2(tile.x * TILE_SIZE + 32.0, tile.y * TILE_SIZE + 40.0)

func _spawn_prop(tile: Vector2i, prop_type: DungeonProp.PropType, offset: Vector2 = Vector2.ZERO) -> void:
	if not _props_root:
		return
	var p := PROP_SCENE.instantiate() as DungeonProp
	p.fire_zone_style = _is_fire_zone_level()
	p.creepy_crypt_style = _is_creepy_crypt_level()
	p.prop_type = prop_type
	p.position = _tile_to_world(tile) + offset
	_props_root.add_child(p)

func _spawn_chest(r: Dictionary, tile: Vector2i, locked: bool, reward_type: String = "auto") -> void:
	if not _props_root:
		return
	var chest := CHEST_SCENE.instantiate() as DungeonChest
	chest.creepy_crypt_style = _is_creepy_crypt_level()
	chest.position = _tile_to_world(tile)
	chest.reward_type = reward_type
	chest.set_locked(locked)
	_props_root.add_child(chest)
	r["chests"].append(chest)

func _spawn_fx(tile: Vector2i, fx_kind: DungeonFx.FxKind, offset: Vector2 = Vector2.ZERO) -> void:
	if not _props_root:
		return
	var fx: DungeonFx = DUNGEON_FX_SCRIPT.new()
	fx.kind = fx_kind
	fx.creepy_crypt_style = _is_creepy_crypt_level()
	fx.position = _tile_to_world(tile) + offset
	_props_root.add_child(fx)

func _spawn_trap(tile: Vector2i, trap_col_override: int = -1) -> void:
	if not _lights_root:
		return
	var trap: DungeonTrap = DUNGEON_TRAP_SCRIPT.new()
	trap.fire_zone_style = _is_fire_zone_level() or _is_creepy_crypt_level()
	trap.trap_col = trap_col_override if trap_col_override >= 0 else rng.randi_range(0, 2)
	trap.position = Vector2(tile.x * TILE_SIZE + 32.0, tile.y * TILE_SIZE + 32.0)
	_lights_root.add_child(trap)

func _spawn_room_props(r: Dictionary) -> void:
	var cx: int = r["center_tile"].x
	var cy: int = r["center_tile"].y
	var ix0: int = r["ix0"]
	var ix1: int = r["ix1"]
	var iy0: int = r["iy0"]
	var iy1: int = r["iy1"]
	var kind: RoomKind = r["kind"]
	var is_cc := _is_creepy_crypt_level()
	var is_classic := (not is_cc) and (not _is_fire_zone_level())

	match kind:
		RoomKind.ENTRANCE:
			_spawn_prop(Vector2i(ix0, iy0), DungeonProp.PropType.CRATE_STACK)
			_spawn_prop(Vector2i(ix0 + 2, iy0), DungeonProp.PropType.BARREL)

			_spawn_prop(Vector2i(ix0, iy1), DungeonProp.PropType.CRATE)
			_spawn_prop(Vector2i(ix0 + 1, iy1), DungeonProp.PropType.CRATE)
			_spawn_prop(Vector2i(ix0 + 2, iy1), DungeonProp.PropType.PILLAR_BROKEN)

			_spawn_prop(Vector2i(cx - 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx + 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_chest(r, Vector2i(ix1, iy0), false, "damage")
			_spawn_prop(Vector2i(ix1, iy1), DungeonProp.PropType.SACKS, Vector2(-12, 0))
			if is_classic:
				_spawn_prop(Vector2i(cx - 5, iy0 - 1), DungeonProp.PropType.WALL_SHIELD)
				_spawn_prop(Vector2i(cx + 5, iy0 - 1), DungeonProp.PropType.WALL_LADDER)
				if not r["doors"]["N"]:
					_spawn_prop(Vector2i(cx + 2, iy0 - 1), DungeonProp.PropType.WALL_SHIELD)

			_spawn_fx(Vector2i(cx - 2, iy0 + 1), DungeonFx.FxKind.CANDLES_TRIPLE)
			_spawn_fx(Vector2i(cx + 2, iy0 + 1), DungeonFx.FxKind.CANDLES_TRIPLE)
			_spawn_fx(Vector2i(ix1 - 2, iy0), DungeonFx.FxKind.BRAZIER_SMALL)
			_spawn_fx(Vector2i(ix0 + 3, iy1), DungeonFx.FxKind.BRAZIER_SMALL)
			if _current_level == 7:
				_spawn_trap(Vector2i(cx - 2, cy - 2), 0)
				_spawn_trap(Vector2i(cx + 2, cy + 2), 2)

		RoomKind.EMBER:
			_spawn_prop(Vector2i(cx - 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx + 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx - 5, cy + 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx + 5, cy + 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(ix0, iy0), DungeonProp.PropType.BARREL)
			_spawn_prop(Vector2i(ix1, iy1), DungeonProp.PropType.CRATE)
			if is_classic:
				_spawn_prop(Vector2i(cx - 5, iy0 - 1), DungeonProp.PropType.WALL_LADDER)
				_spawn_prop(Vector2i(cx + 5, iy0 - 1), DungeonProp.PropType.WALL_SHIELD)
			_spawn_fx(Vector2i(ix0 + 1, iy0), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_fx(Vector2i(ix1 - 1, iy1), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_trap(Vector2i(cx - 3, cy), 0)
			_spawn_trap(Vector2i(cx + 3, cy), 2)
			if _current_level >= 2:
				_spawn_trap(Vector2i(cx, cy), 1)

		RoomKind.PILLAR_HALL:
			_spawn_prop(Vector2i(cx - 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx + 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx - 5, cy + 2), DungeonProp.PropType.PILLAR_BROKEN)
			_spawn_prop(Vector2i(cx + 5, cy + 2), DungeonProp.PropType.PILLAR_BROKEN)
			_spawn_prop(Vector2i(ix0, iy0), DungeonProp.PropType.CRATE)
			_spawn_prop(Vector2i(ix0, iy0 + 1), DungeonProp.PropType.BARREL)
			_spawn_prop(Vector2i(ix1, iy0), DungeonProp.PropType.CRATE)
			_spawn_prop(Vector2i(ix1, iy0 + 1), DungeonProp.PropType.BARREL)
			if is_classic:
				_spawn_prop(Vector2i(cx - 5, iy0 - 1), DungeonProp.PropType.WALL_SHIELD)
				_spawn_prop(Vector2i(cx + 5, iy0 - 1), DungeonProp.PropType.WALL_LADDER)
			_spawn_prop(Vector2i(cx - 4, iy0), DungeonProp.PropType.LEVER)
			_spawn_chest(r, Vector2i(cx - 1, iy0), true, "heart")
			_spawn_chest(r, Vector2i(cx + 1, iy0), true, "auto")
			_spawn_fx(Vector2i(cx - 3, iy0), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_fx(Vector2i(cx + 3, iy0), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_trap(Vector2i(cx - 2, cy), 0)
			_spawn_trap(Vector2i(cx + 2, cy), 2)
			_spawn_trap(Vector2i(cx - 3, cy + 2), 1)

		RoomKind.VAULT:
			_spawn_prop(Vector2i(ix0, iy0), DungeonProp.PropType.CRATE_STACK)
			_spawn_prop(Vector2i(ix0 + 2, iy0), DungeonProp.PropType.BARREL)
			_spawn_prop(Vector2i(ix0, iy1), DungeonProp.PropType.CRATE)
			_spawn_prop(Vector2i(ix0 + 1, iy1), DungeonProp.PropType.SACKS, Vector2(12, 0))
			_spawn_prop(Vector2i(ix1 - 1, iy1), DungeonProp.PropType.GOLD_PILE)
			_spawn_prop(Vector2i(ix1, iy1 - 1), DungeonProp.PropType.SACKS, Vector2(-8, 0))
			_spawn_prop(Vector2i(cx - 1, cy), DungeonProp.PropType.PILLAR_BROKEN)
			_spawn_prop(Vector2i(ix1 - 1, iy0), DungeonProp.PropType.LEVER)
			if is_classic and not r["doors"]["N"]:
				_spawn_prop(Vector2i(cx - 2, iy0 - 1), DungeonProp.PropType.WALL_SHIELD)
				_spawn_prop(Vector2i(cx + 2, iy0 - 1), DungeonProp.PropType.WALL_LADDER)
			_spawn_chest(r, Vector2i(cx, iy0), true, "auto")
			_spawn_fx(Vector2i(cx - 1, iy0), DungeonFx.FxKind.CANDLES_DOUBLE)
			_spawn_fx(Vector2i(cx + 1, iy0), DungeonFx.FxKind.CANDLES_DOUBLE)
			_spawn_fx(Vector2i(ix1, iy0), DungeonFx.FxKind.CANDLE_SINGLE)
			_spawn_trap(Vector2i(cx - 4, cy), 1)
			_spawn_trap(Vector2i(cx + 4, cy), 2)

		RoomKind.BARRACKS:
			_spawn_prop(Vector2i(cx - 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx + 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx - 5, cy + 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx + 5, cy + 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(ix1, iy0), DungeonProp.PropType.CRATE)
			_spawn_prop(Vector2i(ix1, iy0 + 1), DungeonProp.PropType.BARREL)
			if is_classic:
				_spawn_prop(Vector2i(cx - 5, iy0 - 1), DungeonProp.PropType.WALL_SHIELD)
				_spawn_prop(Vector2i(cx + 5, iy0 - 1), DungeonProp.PropType.WALL_LADDER)
			_spawn_prop(Vector2i(ix0 + 1, iy0), DungeonProp.PropType.LEVER)
			_spawn_chest(r, Vector2i(ix1, iy1), true, "heart")
			_spawn_fx(Vector2i(cx - 3, iy0), DungeonFx.FxKind.BRAZIER_SMALL)
			_spawn_fx(Vector2i(cx + 3, iy0), DungeonFx.FxKind.BRAZIER_SMALL)
			if is_cc:
				_spawn_fx(Vector2i(cx - 2, iy1), DungeonFx.FxKind.CANDLES_DOUBLE)
			_spawn_trap(Vector2i(cx - 3, cy), 0)
			_spawn_trap(Vector2i(cx + 3, cy), 1)
			_spawn_trap(Vector2i(cx, cy - 1), 2)

		RoomKind.BOSS:
			_spawn_prop(Vector2i(cx - 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx + 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx - 5, cy + 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx + 5, cy + 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(ix0 + 1, iy0), DungeonProp.PropType.GOLD_PILE)
			_spawn_prop(Vector2i(ix1 - 1, iy0), DungeonProp.PropType.GOLD_PILE)
			if is_classic:
				_spawn_prop(Vector2i(cx - 5, iy0 - 1), DungeonProp.PropType.WALL_SHIELD)
				_spawn_prop(Vector2i(cx + 5, iy0 - 1), DungeonProp.PropType.WALL_SHIELD)
			else:
				_spawn_prop(Vector2i(cx - 4, iy0), DungeonProp.PropType.IRON_FENCE)
				_spawn_prop(Vector2i(cx + 4, iy0), DungeonProp.PropType.IRON_FENCE)
			_spawn_chest(r, Vector2i(cx - 2, iy1), true, "heart")
			_spawn_chest(r, Vector2i(cx + 2, iy1), true, "damage")
			_spawn_fx(Vector2i(cx - 3, cy - 2), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_fx(Vector2i(cx + 3, cy - 2), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_fx(Vector2i(cx - 3, cy + 2), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_fx(Vector2i(cx + 3, cy + 2), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_fx(Vector2i(cx - 2, iy0 + 1), DungeonFx.FxKind.CANDLES_TRIPLE)
			_spawn_fx(Vector2i(cx + 2, iy0 + 1), DungeonFx.FxKind.CANDLES_TRIPLE)
			_spawn_trap(Vector2i(ix0 + 2, cy - 2), 0)
			_spawn_trap(Vector2i(ix1 - 2, cy + 2), 1)
			_spawn_trap(Vector2i(ix1 - 2, cy - 2), 2)
			_spawn_trap(Vector2i(ix0 + 2, cy + 2), 1)
			if _current_level == 6 and _props_root:
				var portal := LEVEL6_PORTAL_SCENE.instantiate() as Level6Portal
				if portal:
					portal.position = _tile_to_world(Vector2i(cx, cy - 1))
					_props_root.add_child(portal)
					level6_portal = portal

func _spawn_room_enemies(r: Dictionary, group_name: StringName) -> void:
	if not _enemies_root:
		return
	var kind: RoomKind = r["kind"]
	if _current_level == 7:
		_spawn_level7_room_entities(r, group_name)
		return
	if kind == RoomKind.ENTRANCE:
		return

	var cx: int = r["center_tile"].x
	var cy: int = r["center_tile"].y
	var depth: int = r["depth"]

	var spawns: Array[Dictionary] = []
	match kind:
		RoomKind.EMBER:
			spawns = [
				{"tile": Vector2i(cx - 3, cy - 1), "type": Enemy.Type.RED_HOOD, "boss": false},
				{"tile": Vector2i(cx + 3, cy - 1), "type": Enemy.Type.YELLOW_FIGHTER, "boss": false},
				{"tile": Vector2i(cx, cy + 1), "type": Enemy.Type.MOSS_GOLEM, "boss": false},
			]
			if depth >= 2 or _current_level >= 2:
				spawns.append({"tile": Vector2i(cx + 2, cy + 2), "type": Enemy.Type.BARBARIAN, "boss": false})
			if _current_level >= 3:
				spawns.append({"tile": Vector2i(cx - 2, cy + 2), "type": Enemy.Type.EYEBAT, "boss": false})
				spawns.append({"tile": Vector2i(cx, cy - 2), "type": Enemy.Type.YELLOW_FIGHTER, "boss": false})
			if _current_level >= 4:
				spawns.append({"tile": Vector2i(cx - 6, cy - 1), "type": Enemy.Type.EYEBAT, "boss": false})
				spawns.append({"tile": Vector2i(cx + 6, cy + 1), "type": Enemy.Type.ARMORED_KNIGHT, "boss": false})
			if _current_level >= 5:
				spawns.append({"tile": Vector2i(cx - 6, cy + 1), "type": Enemy.Type.BARBARIAN, "boss": false})
			if _current_level >= 6:
				spawns.append({"tile": Vector2i(cx + 6, cy - 1), "type": Enemy.Type.EXECUTIONER, "boss": false})
		RoomKind.PILLAR_HALL:
			spawns = [
				{"tile": Vector2i(cx - 3, cy - 1), "type": Enemy.Type.ARMORED_KNIGHT, "boss": false},
				{"tile": Vector2i(cx + 3, cy - 1), "type": Enemy.Type.ARMORED_KNIGHT, "boss": false},
				{"tile": Vector2i(cx, cy + 1), "type": Enemy.Type.BARBARIAN, "boss": false},
			]
			if depth >= 2 or _current_level >= 2:
				spawns.append({"tile": Vector2i(cx - 2, cy + 2), "type": Enemy.Type.RED_HOOD, "boss": false})
			if _current_level >= 3:
				spawns.append({"tile": Vector2i(cx + 2, cy + 2), "type": Enemy.Type.BARBARIAN, "boss": false})
				spawns.append({"tile": Vector2i(cx, cy - 2), "type": Enemy.Type.EYEBAT, "boss": false})
			if _current_level >= 4:
				spawns.append({"tile": Vector2i(cx - 6, cy), "type": Enemy.Type.EYEBAT, "boss": false})
				spawns.append({"tile": Vector2i(cx + 6, cy), "type": Enemy.Type.MOSS_GOLEM, "boss": false})
			if _current_level >= 5:
				spawns.append({"tile": Vector2i(cx - 4, cy), "type": Enemy.Type.YELLOW_FIGHTER, "boss": false})
			if _current_level >= 6:
				spawns.append({"tile": Vector2i(cx + 4, cy), "type": Enemy.Type.EXECUTIONER, "boss": false})
		RoomKind.VAULT:
			spawns = [
				{"tile": Vector2i(cx + 2, cy - 1), "type": Enemy.Type.RED_HOOD, "boss": false},
				{"tile": Vector2i(cx + 1, cy + 1), "type": Enemy.Type.BARBARIAN, "boss": false},
			]
			if _current_level >= 2:
				spawns.append({"tile": Vector2i(cx - 3, cy - 1), "type": Enemy.Type.EYEBAT, "boss": false})
			if _current_level >= 3:
				spawns.append({"tile": Vector2i(cx - 3, cy + 1), "type": Enemy.Type.YELLOW_FIGHTER, "boss": false})
			if _current_level >= 4:
				spawns.append({"tile": Vector2i(cx + 3, cy + 1), "type": Enemy.Type.ARMORED_KNIGHT, "boss": false})
				spawns.append({"tile": Vector2i(cx + 1, cy - 2), "type": Enemy.Type.EYEBAT, "boss": false})
			if _current_level >= 5:
				spawns.append({"tile": Vector2i(cx - 2, cy - 2), "type": Enemy.Type.MOSS_GOLEM, "boss": false})
			if _current_level >= 6:
				spawns.append({"tile": Vector2i(cx + 3, cy - 1), "type": Enemy.Type.EXECUTIONER, "boss": false})
		RoomKind.BARRACKS:
			spawns = [
				{"tile": Vector2i(cx - 2, cy - 1), "type": Enemy.Type.YELLOW_FIGHTER, "boss": false},
				{"tile": Vector2i(cx + 2, cy + 1), "type": Enemy.Type.ARMORED_KNIGHT, "boss": false},
				{"tile": Vector2i(cx - 3, cy + 2), "type": Enemy.Type.RED_HOOD, "boss": false},
			]
			if _current_level >= 2:
				spawns.append({"tile": Vector2i(cx + 2, cy - 1), "type": Enemy.Type.BARBARIAN, "boss": false})
			if _current_level >= 3:
				spawns.append({"tile": Vector2i(cx, cy + 1), "type": Enemy.Type.ARMORED_KNIGHT, "boss": false})
				spawns.append({"tile": Vector2i(cx - 2, cy - 2), "type": Enemy.Type.EYEBAT, "boss": false})
			if _current_level >= 4:
				spawns.append({"tile": Vector2i(cx + 6, cy - 1), "type": Enemy.Type.EYEBAT, "boss": false})
				spawns.append({"tile": Vector2i(cx - 6, cy + 1), "type": Enemy.Type.EXECUTIONER, "boss": false})
			if _current_level >= 5:
				spawns.append({"tile": Vector2i(cx + 6, cy + 1), "type": Enemy.Type.MOSS_GOLEM, "boss": false})
			if _current_level >= 6:
				spawns.append({"tile": Vector2i(cx - 6, cy - 1), "type": Enemy.Type.ARMORED_KNIGHT, "boss": false})
				spawns.append({"tile": Vector2i(cx + 2, cy - 2), "type": Enemy.Type.EYEBAT, "boss": false})
		RoomKind.BOSS:
			var boss_type := Enemy.Type.EYEBAT if (_current_level == 3 or _current_level == 4) else Enemy.Type.EXECUTIONER
			spawns = [
				{"tile": Vector2i(cx, cy), "type": boss_type, "boss": true},
				{"tile": Vector2i(cx - 3, cy - 1), "type": Enemy.Type.ARMORED_KNIGHT, "boss": false},
				{"tile": Vector2i(cx + 3, cy - 1), "type": Enemy.Type.ARMORED_KNIGHT, "boss": false},
			]
			if _current_level >= 2:
				spawns.append({"tile": Vector2i(cx - 2, cy + 2), "type": Enemy.Type.EYEBAT, "boss": false})
			if _current_level >= 3:
				spawns.append({"tile": Vector2i(cx + 2, cy + 2), "type": Enemy.Type.BARBARIAN, "boss": false})
				spawns.append({"tile": Vector2i(cx, cy - 2), "type": Enemy.Type.EYEBAT, "boss": false})
			if _current_level >= 4:
				spawns.append({"tile": Vector2i(cx - 6, cy), "type": Enemy.Type.MOSS_GOLEM, "boss": false})
				spawns.append({"tile": Vector2i(cx + 6, cy), "type": Enemy.Type.ARMORED_KNIGHT, "boss": false})
			if _current_level >= 5:
				spawns.append({"tile": Vector2i(cx - 4, cy), "type": Enemy.Type.EYEBAT, "boss": false})
			if _current_level >= 6:
				spawns.append({"tile": Vector2i(cx + 4, cy), "type": Enemy.Type.MOSS_GOLEM, "boss": false})

	r["enemy_spawns"] = spawns
	r["enemies_spawned"] = false

func spawn_enemies_for_room(r: Dictionary) -> Array[Enemy]:
	var spawned: Array[Enemy] = []
	if r.get("enemies_spawned", false) or not _enemies_root:
		return spawned
	r["enemies_spawned"] = true
	var group_name: StringName = r.get("enemy_group", &"")
	var spawns: Array = r.get("enemy_spawns", [])
	for s in spawns:
		var scene := _get_enemy_scene_for_spawn(_current_level, s["type"], s["boss"])
		var enemy := scene.instantiate() as Enemy
		enemy.enemy_type = s["type"]
		enemy.is_boss = s["boss"]
		enemy.stage_level = _current_level
		enemy.position = _tile_to_world(s["tile"])
		if group_name != &"":
			enemy.add_to_group(group_name)
			_enemies_root.add_child(enemy)
		spawned.append(enemy)
	if not spawned.is_empty():
		room_enemies_spawned.emit(spawned)
	return spawned

func _spawn_level7_room_entities(r: Dictionary, group_name: StringName) -> void:
	var kind: RoomKind = r["kind"]
	var cx: int = r["center_tile"].x
	var cy: int = r["center_tile"].y
	var bounds := Rect2(
		r["ix0"] * TILE_SIZE,
		r["iy0"] * TILE_SIZE,
		(r["ix1"] - r["ix0"] + 1) * TILE_SIZE,
		(r["iy1"] - r["iy0"] + 1) * TILE_SIZE
	)

	if kind == RoomKind.ENTRANCE:
		var warlock := BOSS_CRIMSON_WARLOCK_SCENE.instantiate() as Enemy
		warlock.position = _tile_to_world(Vector2i(r["ix1"] - 3, cy))
		warlock.stage_level = 7
		if warlock.get("room_bounds") != null:
			warlock.room_bounds = bounds
		warlock.add_to_group(group_name)
		_enemies_root.add_child(warlock)
		if warlock.sprite:
			warlock.sprite.flip_h = true
	elif kind == RoomKind.BOSS:
		var slime_boss := BOSS_DEMON_SLIME_SCENE.instantiate() as Enemy
		slime_boss.position = _tile_to_world(Vector2i(cx - 1, cy))
		slime_boss.stage_level = 7
		if slime_boss.get("room_bounds") != null:
			slime_boss.room_bounds = bounds
		slime_boss.add_to_group(group_name)
		_enemies_root.add_child(slime_boss)

		var princess := Area2D.new()
		princess.set_script(PRINCESS_SCRIPT)
		princess.position = _tile_to_world(Vector2i(r["ix1"] - 2, cy))
		if _props_root:
			_props_root.add_child(princess)
		else:
			add_child(princess)

		var l7_portal := LEVEL6_PORTAL_SCENE.instantiate() as Level6Portal
		if l7_portal:
			l7_portal.auto_enter_on_touch = true
			l7_portal.position = _tile_to_world(Vector2i(r["ix0"] + 3, cy))
			if _props_root:
				_props_root.add_child(l7_portal)
			else:
				add_child(l7_portal)
			level7_portal = l7_portal

		slime_boss.defeated.connect(func(e: Enemy):
			if is_instance_valid(princess) and princess.has_method("on_boss_defeated"):
				princess.on_boss_defeated()
			var key := Area2D.new()
			key.set_script(BOSS_KEY_SCRIPT)
			var drop_pos := e.global_position
			drop_pos.x = clampf(drop_pos.x, bounds.position.x + 64.0, bounds.end.x - 64.0)
			drop_pos.y = clampf(drop_pos.y, bounds.position.y + 64.0, bounds.end.y - 64.0)
			key.position = drop_pos
			if _props_root:
				_props_root.call_deferred("add_child", key)
			else:
				call_deferred("add_child", key)
			key.collected.connect(func(_p: Player):
				if is_instance_valid(princess) and princess.has_method("give_key"):
					princess.give_key()
			)
		)
		princess.rescued.connect(func(_p):
			princess_rescued.emit()
		)

func _get_enemy_scene_for_spawn(level: int, etype: Enemy.Type, is_boss_unit: bool) -> PackedScene:
	if level <= 2:
		return ENEMY_SCENE
	if level == 3 or level == 4:
		if is_boss_unit:
			return BOSS_DEMONIC_REAPER_SCENE if level == 3 else BOSS_PIXEL_DEMONESS_SCENE
		match etype:
			Enemy.Type.RED_HOOD, Enemy.Type.EYEBAT:
				return ENEMY_CRIMSON_IMP_SCENE
			Enemy.Type.MOSS_GOLEM, Enemy.Type.BARBARIAN:
				return ENEMY_DEMON_HAMMER_SCENE
			_:
				return ENEMY_DEMON_WINGBLADE_SCENE
	if level >= 7 and is_boss_unit:
		return BOSS_CRIMSON_WARLOCK_SCENE
	if is_boss_unit:
		return BOSS_MAGMA_GOLEM_SCENE if level == 5 else BOSS_DEMONIC_KNIGHT_SCENE
	match etype:
		Enemy.Type.RED_HOOD, Enemy.Type.EYEBAT, Enemy.Type.YELLOW_FIGHTER:
			return ENEMY_DARK_KNIGHT_SPEAR_SCENE
		Enemy.Type.BARBARIAN, Enemy.Type.MOSS_GOLEM:
			return ENEMY_MINOTAUR_WARRIOR_SCENE
		_:
			return ENEMY_DARK_KNIGHT_SHIELD_SCENE

func _spawn_room_controller_and_barriers(r: Dictionary, group_name: StringName, room_idx: int) -> void:
	if not _triggers_root or not _barriers_root:
		return

	var barriers_holder := Node2D.new()
	barriers_holder.name = "Room_%d_Barriers" % room_idx
	_barriers_root.add_child(barriers_holder)

	var cx: float = r["center_world"].x
	var cy: float = r["center_world"].y
	var doors: Dictionary = r["doors"]
	var style: String = "wood" if (r["kind"] == RoomKind.BOSS or r["kind"] == RoomKind.VAULT) else "bars"
	var theme: int = 2 if _is_creepy_crypt_level() else (1 if _is_fire_zone_level() else 0)

	if doors["N"]:
		var show_north := (theme == 2) or (theme == 0 and style == "wood")
		_add_barrier(barriers_holder, "Barrier_N", Vector2(cx, (r["iy0"] - 1) * TILE_SIZE + 32.0), "horizontal", style, theme, true, show_north)
	if doors["S"]:
		_add_barrier(barriers_holder, "Barrier_S", Vector2(cx, (r["iy1"] + 1) * TILE_SIZE + 32.0), "horizontal", style, theme, false, false)
	if doors["W"]:
		_add_barrier(barriers_holder, "Barrier_W", Vector2((r["ix0"] - 1) * TILE_SIZE + 32.0, cy), "vertical", style, theme, false, false)
	if doors["E"]:
		_add_barrier(barriers_holder, "Barrier_E", Vector2((r["ix1"] + 1) * TILE_SIZE + 32.0, cy), "vertical", style, theme, false, false)

	var trigger := Area2D.new()
	trigger.name = "Room_%d_Trigger" % room_idx
	trigger.set_script(ROOM_CTRL_SCRIPT)
	trigger.enemy_group = group_name
	trigger.barriers_node = barriers_holder.get_path()
	trigger.room_data = r
	trigger.generator = self
	trigger.position = r["center_world"]

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	var room_w := float((r["ix1"] - r["ix0"] + 1) * TILE_SIZE) - 72.0
	var room_h := float((r["iy1"] - r["iy0"] + 1) * TILE_SIZE) - 72.0
	shape.size = Vector2(max(200.0, room_w), max(200.0, room_h))
	col.shape = shape
	trigger.add_child(col)
	_triggers_root.add_child(trigger)

	trigger.player_entered_room.connect(func(rd: Dictionary):
		rd["visited"] = true
		room_entered.emit(rd)
	)
	trigger.room_cleared_signal.connect(func(rd: Dictionary):
		rd["cleared"] = true
		for ch in rd.get("chests", []):
			if is_instance_valid(ch) and ch is DungeonChest:
				ch.set_locked(false)
		room_cleared.emit(rd)
	)

func _add_barrier(parent: Node2D, bname: String, pos: Vector2, orient: String, style: String = "bars", theme: int = 0, is_north: bool = false, show_open: bool = false) -> void:
	var b := StaticBody2D.new()
	b.name = bname
	b.set_script(BARRIER_SCRIPT)
	b.orientation = orient
	b.door_style = style
	b.level_theme = theme
	b.is_north_door = is_north
	b.always_show_frame = show_open
	b.position = pos
	parent.add_child(b)

func _count_all_enemies() -> int:
	var total := 0
	for g in rooms.keys():
		total += rooms[g].get("enemy_spawns", []).size()
	return total

func _get_room_display_names(level: int) -> Dictionary:
	match level:
		2:
			return LEVEL2_ROOM_DISPLAY_NAMES
		3:
			return LEVEL3_ROOM_DISPLAY_NAMES
		4:
			return LEVEL4_ROOM_DISPLAY_NAMES
		5:
			return LEVEL5_ROOM_DISPLAY_NAMES
		6:
			return LEVEL6_ROOM_DISPLAY_NAMES
		7:
			return LEVEL7_ROOM_DISPLAY_NAMES
		_:
			return ROOM_DISPLAY_NAMES

func _count_combat_rooms() -> int:
	if _current_level == 7:
		return rooms.size()
	var cnt := 0
	for g in rooms.keys():
		if rooms[g]["kind"] != RoomKind.ENTRANCE:
			cnt += 1
	return cnt

func are_all_combat_rooms_cleared() -> bool:
	for g in rooms.keys():
		var r: Dictionary = rooms[g]
		if r.get("kind", 0) != RoomKind.ENTRANCE and not r.get("cleared", false):
			return false
	return true

func get_cleared_combat_room_counts() -> Vector2i:
	var cleared := 0
	var total := 0
	for g in rooms.keys():
		var r: Dictionary = rooms[g]
		if r.get("kind", 0) != RoomKind.ENTRANCE:
			total += 1
			if r.get("cleared", false):
				cleared += 1
	return Vector2i(cleared, total)

func get_boss_entrance_outside_pos() -> Vector2:
	if _current_level == 7 and rooms.has(Vector2i.ZERO):
		var start_r: Dictionary = rooms[Vector2i.ZERO]
		return _tile_to_world(Vector2i(int(start_r["ix0"]) + 2, int(start_r["center_tile"].y)))
	for g in rooms.keys():
		var r: Dictionary = rooms[g]
		if r.get("kind", -1) != RoomKind.BOSS:
			continue
		var doors: Dictionary = r.get("doors", {})
		var cw: Vector2 = r.get("center_world", Vector2.ZERO)
		if doors.get("N", false):
			return Vector2(cw.x, (int(r["iy0"]) - 3) * TILE_SIZE + 32.0)
		if doors.get("S", false):
			return Vector2(cw.x, (int(r["iy1"]) + 3) * TILE_SIZE + 32.0)
		if doors.get("W", false):
			return Vector2((int(r["ix0"]) - 3) * TILE_SIZE + 32.0, cw.y)
		if doors.get("E", false):
			return Vector2((int(r["ix1"]) + 3) * TILE_SIZE + 32.0, cw.y)
		return cw
	return Vector2.ZERO
