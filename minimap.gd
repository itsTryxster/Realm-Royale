extends Control
class_name DungeonMinimap

## Draws a compact top-right minimap of discovered rooms, corridors, and current location.

var rooms: Dictionary = {}
var corridors: Array[Dictionary] = []
var current_grid: Vector2i = Vector2i.ZERO

func setup(info: Dictionary) -> void:
	rooms = info.get("rooms", {})
	corridors = info.get("corridors", [])
	current_grid = Vector2i.ZERO
	queue_redraw()

func set_current_room(grid_pos: Vector2i) -> void:
	current_grid = grid_pos
	queue_redraw()

func refresh() -> void:
	queue_redraw()

func _draw() -> void:
	if rooms.is_empty():
		return

	var min_g := Vector2i(999, 999)
	var max_g := Vector2i(-999, -999)
	for g in rooms.keys():
		min_g.x = min(min_g.x, g.x)
		min_g.y = min(min_g.y, g.y)
		max_g.x = max(max_g.x, g.x)
		max_g.y = max(max_g.y, g.y)

	var span_x: float = max(1, max_g.x - min_g.x + 1)
	var span_y: float = max(1, max_g.y - min_g.y + 1)
	var pad := 14.0
	var avail_w := size.x - pad * 2.0
	var avail_h := size.y - pad * 2.0
	var step := minf(avail_w / span_x, avail_h / span_y)
	step = clampf(step, 18.0, 34.0)

	var total_w := span_x * step
	var total_h := span_y * step
	var origin := Vector2((size.x - total_w) * 0.5, (size.y - total_h) * 0.5)

	var room_w := step * 0.66
	var room_h := step * 0.52

	# Track rooms adjacent to visited rooms so unvisited neighbors show faintly
	var neighbor_visible: Dictionary = {}
	for corr in corridors:
		var a: Vector2i = corr["a"]
		var b: Vector2i = corr["b"]
		if rooms.has(a) and rooms[a]["visited"]:
			neighbor_visible[b] = true
		if rooms.has(b) and rooms[b]["visited"]:
			neighbor_visible[a] = true

	# Draw corridors
	for corr in corridors:
		var a: Vector2i = corr["a"]
		var b: Vector2i = corr["b"]
		if not rooms.has(a) or not rooms.has(b):
			continue
		var show_corr: bool = rooms[a]["visited"] or rooms[b]["visited"]
		if not show_corr:
			continue
		var pa := _grid_center(a, min_g, origin, step)
		var pb := _grid_center(b, min_g, origin, step)
		draw_line(pa, pb, Color(0.45, 0.50, 0.62, 0.75), 3.0)

	# Draw rooms
	for g in rooms.keys():
		var r: Dictionary = rooms[g]
		var visited: bool = r["visited"]
		if not visited and not neighbor_visible.has(g):
			continue

		var center := _grid_center(g, min_g, origin, step)
		var rect := Rect2(center - Vector2(room_w, room_h) * 0.5, Vector2(room_w, room_h))

		var fill_col := Color(0.16, 0.19, 0.26, 0.72)
		var border_col := Color(0.42, 0.46, 0.58, 0.85)
		var kind: int = r["kind"]

		if not visited:
			fill_col = Color(0.11, 0.13, 0.18, 0.48)
			border_col = Color(0.32, 0.36, 0.45, 0.55)
		elif kind == DungeonGenerator.RoomKind.ENTRANCE:
			fill_col = Color(0.22, 0.34, 0.52, 0.90)
		elif kind == DungeonGenerator.RoomKind.BOSS:
			fill_col = Color(0.54, 0.17, 0.19, 0.92) if not r["cleared"] else Color(0.26, 0.48, 0.30, 0.92)
			border_col = Color(0.95, 0.75, 0.25, 0.95)
		elif r["cleared"]:
			fill_col = Color(0.22, 0.44, 0.32, 0.90)
		else:
			fill_col = Color(0.55, 0.34, 0.18, 0.90)

		draw_rect(rect, fill_col, true)
		draw_rect(rect, border_col, false, 1.5)

		# Small marker for Boss or Vault
		if kind == DungeonGenerator.RoomKind.BOSS:
			draw_circle(center, 3.0, Color(0.98, 0.80, 0.28, 0.95))
		elif kind == DungeonGenerator.RoomKind.VAULT and visited:
			draw_circle(center, 2.5, Color(0.95, 0.78, 0.35, 0.85))

		# Highlight current player room
		if g == current_grid:
			draw_rect(rect.grow(2.0), Color(1.0, 0.94, 0.65, 0.98), false, 2.0)

func _grid_center(g: Vector2i, min_g: Vector2i, origin: Vector2, step: float) -> Vector2:
	return origin + Vector2((g.x - min_g.x + 0.5) * step, (g.y - min_g.y + 0.5) * step)
