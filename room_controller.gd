extends Area2D
class_name RoomController

## Locks room exit barriers and aggros enemies in `enemy_group` when the Player enters.
## Unlocks the barriers once all enemies in `enemy_group` are defeated.

@export var enemy_group: StringName = &""
@export var barriers_node: NodePath

var is_active: bool = false
var is_cleared: bool = false
var _barriers_root: Node = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if not barriers_node.is_empty():
		_barriers_root = get_node_or_null(barriers_node)
	_set_barriers_locked(false)

func _on_body_entered(body: Node2D) -> void:
	if is_active or is_cleared:
		return
	if not (body is Player):
		return

	var enemies := _get_living_enemies()
	if enemies.is_empty():
		is_cleared = true
		return

	is_active = true
	_set_barriers_locked(true)

	for enemy in enemies:
		if not enemy.defeated.is_connected(_on_enemy_defeated):
			enemy.defeated.connect(_on_enemy_defeated)
		enemy.set_aggro(body)

func _on_enemy_defeated(_enemy: Enemy) -> void:
	if is_cleared:
		return
	if _get_living_enemies().is_empty():
		is_cleared = true
		is_active = false
		_set_barriers_locked(false)

func _get_living_enemies() -> Array[Enemy]:
	var result: Array[Enemy] = []
	if enemy_group == &"":
		return result
	for node in get_tree().get_nodes_in_group(enemy_group):
		if node is Enemy and is_instance_valid(node) and not node.is_dead:
			result.append(node)
	return result

func _set_barriers_locked(locked: bool) -> void:
	if not _barriers_root:
		return
	for child in _barriers_root.get_children():
		if child is StaticBody2D:
			child.visible = locked
			for sub in child.get_children():
				if sub is CollisionShape2D:
					sub.set_deferred("disabled", not locked)
