extends Node2D
class_name DungeonGenerator

## Generates a procedural random dungeon using Godot TileMapLayers
## and the downloaded Craftpix PNG dungeon tileset, animated props, and traps.

signal dungeon_generated(info: Dictionary)
signal room_entered(room_data: Dictionary)
signal room_cleared(room_data: Dictionary)

const TILE_SIZE := 64       # World tile size (16px native * 4x TileMapLayer scale)
const ATLAS_TILE_SIZE := 16 # Native pixel size in PNG/walls_floor.png
const CELL_STRIDE := Vector2i(24, 15)  # Macro-grid spacing in tiles (1536 x 960 px)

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
const ENEMY_SCENE := preload("res://enemy.tscn")
const PROP_SCENE := preload("res://dungeon_prop.tscn")
const CHEST_SCENE := preload("res://chest.tscn")
const BARRIER_SCRIPT := preload("res://room_barrier.gd")
const ROOM_CTRL_SCRIPT := preload("res://room_controller.gd")
const DUNGEON_FX_SCRIPT := preload("res://dungeon_fx.gd")
const DUNGEON_TRAP_SCRIPT := preload("res://dungeon_trap.gd")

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

@export var ground_layer_path: NodePath
@export var decor_layer_path: NodePath
@export var props_root_path: NodePath
@export var triggers_root_path: NodePath
@export var barriers_root_path: NodePath
@export var enemies_root_path: NodePath
@export var lights_root_path: NodePath

var rng := RandomNumberGenerator.new()
var rooms: Dictionary = {}  # Vector2i -> Dictionary
var corridors: Array[Dictionary] = []  # {a: Vector2i, b: Vector2i}
var _walkable: Dictionary = {}  # Vector2i -> true
var _torch_tiles: Dictionary = {}  # Vector2i -> true

var _ground_layer: TileMapLayer
var _decor_layer: TileMapLayer
var _props_root: Node2D
var _triggers_root: Node2D
var _barriers_root: Node2D
var _enemies_root: Node2D
var _lights_root: Node2D
var _runtime_tileset: TileSet = null
var _atlas_source_id: int = 0
var _cracks_source_id: int = 1

func _ensure_tileset() -> TileSet:
	if _runtime_tileset != null:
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
	_atlas_source_id = ts.add_source(atlas, 0)

	var cracks := TileSetAtlasSource.new()
	cracks.resource_name = "FloorCracksAtlas"
	cracks.texture = CRACKS_FLOOR_TEX
	cracks.texture_region_size = Vector2i(ATLAS_TILE_SIZE, ATLAS_TILE_SIZE)
	_cracks_source_id = ts.add_source(cracks, 1)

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

func generate_dungeon(room_count: int = 7) -> Dictionary:
	clear_dungeon()
	rng.randomize()
	_build_random_graph(clampi(room_count, 6, 9))

	_paint_all_tiles()
	_populate_all_rooms()

	var start_room: Dictionary = rooms[Vector2i.ZERO]
	var total_enemies := _count_all_enemies()
	var info := {
		"room_count": rooms.size(),
		"combat_room_count": _count_combat_rooms(),
		"enemy_count": total_enemies,
		"spawn_pos": start_room["center_world"],
		"rooms": rooms,
		"corridors": corridors,
	}
	dungeon_generated.emit(info)
	return info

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

	return {
		"grid": grid_pos,
		"kind": kind,
		"name": ROOM_DISPLAY_NAMES[kind],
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

	# Pass 3: Spawn animated wall torches from PNG/fire_animation.png
	if _lights_root:
		for tpos in _torch_tiles.keys():
			var torch_fx: DungeonFx = DUNGEON_FX_SCRIPT.new()
			torch_fx.kind = DungeonFx.FxKind.WALL_TORCH
			torch_fx.position = Vector2(tpos.x * TILE_SIZE + 32.0, tpos.y * TILE_SIZE + 28.0)
			_lights_root.add_child(torch_fx)

	_ground_layer.update_internals()
	if _decor_layer:
		_decor_layer.update_internals()

func _set_walkable_floor(tile: Vector2i, is_top_edge: bool) -> void:
	_walkable[tile] = true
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
				var f := FLOOR_TOP_EDGE if dy == -1 else (DOOR_THRESHOLD if (x == x_start or x == x_end) else (FLOOR_BRICK_B if dy == 0 else FLOOR_MAIN))
				_ground_layer.set_cell(t, _atlas_source_id, f)

func _set_wall_if_solid(tile: Vector2i, atlas_coord: Vector2i) -> void:
	if _walkable.has(tile):
		return
	_ground_layer.set_cell(tile, _atlas_source_id, atlas_coord)

func _paint_room_walls(r: Dictionary) -> void:
	var ix0: int = r["ix0"]
	var ix1: int = r["ix1"]
	var iy0: int = r["iy0"]
	var iy1: int = r["iy1"]
	var cx: int = r["center_tile"].x
	var cy: int = r["center_tile"].y

	# Top wall (2 tiles high) with animated wall torches
	for x in range(ix0, ix1 + 1):
		_set_wall_if_solid(Vector2i(x, iy0 - 2), WALL_TOP_UPPER)
		_set_wall_if_solid(Vector2i(x, iy0 - 1), WALL_TOP_LOWER)
		var offset: int = absi(x - cx)
		var is_torch: bool = (offset == 3 or offset == 6) and (x >= ix0 + 1 and x <= ix1 - 1)
		if r["doors"]["N"] and absi(x - cx) <= 2:
			is_torch = false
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

func _paint_corridor_walls(ra: Dictionary, rb: Dictionary) -> void:
	var ca: Vector2i = ra["center_tile"]
	var cb: Vector2i = rb["center_tile"]
	if ca.x == cb.x:
		var top_r := ra if ca.y < cb.y else rb
		var bot_r := rb if ca.y < cb.y else ra
		var y_start: int = top_r["iy1"] + 1
		var y_end: int = bot_r["iy0"] - 1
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

func _tile_to_world(tile: Vector2i) -> Vector2:
	return Vector2(tile.x * TILE_SIZE + 32.0, tile.y * TILE_SIZE + 40.0)

func _spawn_prop(tile: Vector2i, prop_type: DungeonProp.PropType, offset: Vector2 = Vector2.ZERO) -> void:
	if not _props_root:
		return
	var p := PROP_SCENE.instantiate() as DungeonProp
	p.prop_type = prop_type
	p.position = _tile_to_world(tile) + offset
	_props_root.add_child(p)

func _spawn_chest(r: Dictionary, tile: Vector2i, locked: bool, reward_type: String = "auto") -> void:
	if not _props_root:
		return
	var chest := CHEST_SCENE.instantiate() as DungeonChest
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
	fx.position = _tile_to_world(tile) + offset
	_props_root.add_child(fx)

func _spawn_trap(tile: Vector2i) -> void:
	if not _lights_root:
		return
	var trap: DungeonTrap = DUNGEON_TRAP_SCRIPT.new()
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

			_spawn_fx(Vector2i(cx - 2, iy0 + 1), DungeonFx.FxKind.CANDLES_TRIPLE)
			_spawn_fx(Vector2i(cx + 2, iy0 + 1), DungeonFx.FxKind.CANDLES_TRIPLE)
			_spawn_fx(Vector2i(ix1 - 3, iy0), DungeonFx.FxKind.BRAZIER_SMALL)
			_spawn_fx(Vector2i(ix0 + 3, iy1), DungeonFx.FxKind.BRAZIER_SMALL)

		RoomKind.EMBER:
			_spawn_prop(Vector2i(cx - 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx + 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx - 5, cy + 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx + 5, cy + 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(ix0, iy0), DungeonProp.PropType.BARREL)
			_spawn_prop(Vector2i(ix1, iy1), DungeonProp.PropType.CRATE)
			_spawn_fx(Vector2i(ix0 + 1, iy0), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_fx(Vector2i(ix1 - 1, iy1), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_trap(Vector2i(cx - 3, cy))
			_spawn_trap(Vector2i(cx + 3, cy))

		RoomKind.PILLAR_HALL:
			_spawn_prop(Vector2i(cx - 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx + 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx - 5, cy + 2), DungeonProp.PropType.PILLAR_BROKEN)
			_spawn_prop(Vector2i(cx + 5, cy + 2), DungeonProp.PropType.PILLAR_BROKEN)
			_spawn_prop(Vector2i(ix0, iy0), DungeonProp.PropType.CRATE)
			_spawn_prop(Vector2i(ix0, iy0 + 1), DungeonProp.PropType.BARREL)
			_spawn_prop(Vector2i(ix1, iy0), DungeonProp.PropType.CRATE)
			_spawn_prop(Vector2i(ix1, iy0 + 1), DungeonProp.PropType.BARREL)
			_spawn_chest(r, Vector2i(cx - 1, iy0), true, "heart")
			_spawn_chest(r, Vector2i(cx + 1, iy0), true, "auto")
			_spawn_fx(Vector2i(cx - 3, iy0), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_fx(Vector2i(cx + 3, iy0), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_trap(Vector2i(cx - 2, cy))
			_spawn_trap(Vector2i(cx + 2, cy))

		RoomKind.VAULT:
			_spawn_prop(Vector2i(ix0, iy0), DungeonProp.PropType.CRATE_STACK)
			_spawn_prop(Vector2i(ix0 + 2, iy0), DungeonProp.PropType.BARREL)
			_spawn_prop(Vector2i(ix0, iy1), DungeonProp.PropType.CRATE)
			_spawn_prop(Vector2i(ix0 + 1, iy1), DungeonProp.PropType.SACKS, Vector2(12, 0))
			_spawn_prop(Vector2i(ix1 - 1, iy1), DungeonProp.PropType.GOLD_PILE)
			_spawn_prop(Vector2i(ix1, iy1 - 1), DungeonProp.PropType.SACKS, Vector2(-8, 0))
			_spawn_prop(Vector2i(cx - 1, cy), DungeonProp.PropType.PILLAR_BROKEN)
			_spawn_chest(r, Vector2i(cx, iy0), true, "auto")
			_spawn_fx(Vector2i(cx - 1, iy0), DungeonFx.FxKind.CANDLES_DOUBLE)
			_spawn_fx(Vector2i(cx + 1, iy0), DungeonFx.FxKind.CANDLES_DOUBLE)
			_spawn_fx(Vector2i(ix1, iy0), DungeonFx.FxKind.CANDLE_SINGLE)

		RoomKind.BARRACKS:
			_spawn_prop(Vector2i(cx - 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx + 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx - 5, cy + 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx + 5, cy + 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(ix1, iy0), DungeonProp.PropType.CRATE)
			_spawn_prop(Vector2i(ix1, iy0 + 1), DungeonProp.PropType.BARREL)
			_spawn_chest(r, Vector2i(ix1, iy1), true, "heart")
			_spawn_fx(Vector2i(cx - 3, iy0), DungeonFx.FxKind.BRAZIER_SMALL)
			_spawn_fx(Vector2i(cx + 3, iy0), DungeonFx.FxKind.BRAZIER_SMALL)
			_spawn_trap(Vector2i(cx - 3, cy))
			_spawn_trap(Vector2i(cx + 3, cy))

		RoomKind.BOSS:
			_spawn_prop(Vector2i(cx - 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx + 5, cy - 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx - 5, cy + 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(cx + 5, cy + 2), DungeonProp.PropType.PILLAR)
			_spawn_prop(Vector2i(ix0 + 1, iy0), DungeonProp.PropType.GOLD_PILE)
			_spawn_prop(Vector2i(ix1 - 1, iy0), DungeonProp.PropType.GOLD_PILE)
			_spawn_chest(r, Vector2i(cx - 2, iy1), true, "heart")
			_spawn_chest(r, Vector2i(cx + 2, iy1), true, "damage")
			_spawn_fx(Vector2i(cx - 3, cy - 2), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_fx(Vector2i(cx + 3, cy - 2), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_fx(Vector2i(cx - 3, cy + 2), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_fx(Vector2i(cx + 3, cy + 2), DungeonFx.FxKind.BRAZIER_LARGE)
			_spawn_fx(Vector2i(cx - 2, iy0 + 1), DungeonFx.FxKind.CANDLES_TRIPLE)
			_spawn_fx(Vector2i(cx + 2, iy0 + 1), DungeonFx.FxKind.CANDLES_TRIPLE)
			_spawn_trap(Vector2i(ix0 + 2, cy - 2))
			_spawn_trap(Vector2i(ix1 - 2, cy + 2))

func _spawn_room_enemies(r: Dictionary, group_name: StringName) -> void:
	if not _enemies_root:
		return
	var kind: RoomKind = r["kind"]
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
			if depth >= 2:
				spawns.append({"tile": Vector2i(cx + 2, cy + 2), "type": Enemy.Type.BARBARIAN, "boss": false})
		RoomKind.PILLAR_HALL:
			spawns = [
				{"tile": Vector2i(cx - 3, cy - 1), "type": Enemy.Type.ARMORED_KNIGHT, "boss": false},
				{"tile": Vector2i(cx + 3, cy - 1), "type": Enemy.Type.ARMORED_KNIGHT, "boss": false},
				{"tile": Vector2i(cx, cy + 1), "type": Enemy.Type.BARBARIAN, "boss": false},
			]
			if depth >= 2:
				spawns.append({"tile": Vector2i(cx - 2, cy + 2), "type": Enemy.Type.RED_HOOD, "boss": false})
		RoomKind.VAULT:
			spawns = [
				{"tile": Vector2i(cx + 2, cy - 1), "type": Enemy.Type.RED_HOOD, "boss": false},
				{"tile": Vector2i(cx + 1, cy + 1), "type": Enemy.Type.BARBARIAN, "boss": false},
			]
		RoomKind.BARRACKS:
			spawns = [
				{"tile": Vector2i(cx - 2, cy - 1), "type": Enemy.Type.YELLOW_FIGHTER, "boss": false},
				{"tile": Vector2i(cx + 2, cy + 1), "type": Enemy.Type.ARMORED_KNIGHT, "boss": false},
				{"tile": Vector2i(cx - 3, cy + 2), "type": Enemy.Type.RED_HOOD, "boss": false},
			]
		RoomKind.BOSS:
			spawns = [
				{"tile": Vector2i(cx, cy), "type": Enemy.Type.EXECUTIONER, "boss": true},
				{"tile": Vector2i(cx - 3, cy - 1), "type": Enemy.Type.ARMORED_KNIGHT, "boss": false},
				{"tile": Vector2i(cx + 3, cy - 1), "type": Enemy.Type.ARMORED_KNIGHT, "boss": false},
			]

	for s in spawns:
		var enemy := ENEMY_SCENE.instantiate() as Enemy
		enemy.enemy_type = s["type"]
		enemy.is_boss = s["boss"]
		enemy.position = _tile_to_world(s["tile"])
		enemy.add_to_group(group_name)
		_enemies_root.add_child(enemy)

func _spawn_room_controller_and_barriers(r: Dictionary, group_name: StringName, room_idx: int) -> void:
	if not _triggers_root or not _barriers_root:
		return

	var barriers_holder := Node2D.new()
	barriers_holder.name = "Room_%d_Barriers" % room_idx
	_barriers_root.add_child(barriers_holder)

	var cx: float = r["center_world"].x
	var cy: float = r["center_world"].y
	var doors: Dictionary = r["doors"]

	if doors["N"]:
		_add_barrier(barriers_holder, "Barrier_N", Vector2(cx, (r["iy0"] - 1) * TILE_SIZE + 32.0), "horizontal")
	if doors["S"]:
		_add_barrier(barriers_holder, "Barrier_S", Vector2(cx, (r["iy1"] + 1) * TILE_SIZE + 32.0), "horizontal")
	if doors["W"]:
		_add_barrier(barriers_holder, "Barrier_W", Vector2((r["ix0"] - 1) * TILE_SIZE + 32.0, cy), "vertical")
	if doors["E"]:
		_add_barrier(barriers_holder, "Barrier_E", Vector2((r["ix1"] + 1) * TILE_SIZE + 32.0, cy), "vertical")

	var trigger := Area2D.new()
	trigger.name = "Room_%d_Trigger" % room_idx
	trigger.set_script(ROOM_CTRL_SCRIPT)
	trigger.enemy_group = group_name
	trigger.barriers_node = barriers_holder.get_path()
	trigger.room_data = r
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

func _add_barrier(parent: Node2D, bname: String, pos: Vector2, orient: String) -> void:
	var b := StaticBody2D.new()
	b.name = bname
	b.set_script(BARRIER_SCRIPT)
	b.orientation = orient
	b.position = pos
	parent.add_child(b)

func _count_all_enemies() -> int:
	if not _enemies_root:
		return 0
	return _enemies_root.get_child_count()

func _count_combat_rooms() -> int:
	var cnt := 0
	for g in rooms.keys():
		if rooms[g]["kind"] != RoomKind.ENTRANCE:
			cnt += 1
	return cnt
