class_name LevelZone
extends Area3D
## Volume that gives its name to a zone of the level (TECH_SPEC §5.4). Its shapes are boxes
## that are not turned.

const GROUP: StringName = &"zone"

## Identifier of the zone in GDD §8.1.
@export var id: StringName


func has_point(point: Vector3) -> bool:
	return boxes().any(func(box: AABB) -> bool: return box.has_point(point))


## In the coordinates of the level.
func boxes() -> Array[AABB]:
	var found: Array[AABB] = []
	for child: Node in get_children():
		var collision: CollisionShape3D = child as CollisionShape3D
		if collision != null:
			var size: Vector3 = (collision.shape as BoxShape3D).size
			found.append(AABB(collision.global_position - size * 0.5, size))
	return found
