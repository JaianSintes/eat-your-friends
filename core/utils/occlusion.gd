class_name Occlusion
extends RefCounted
## What a wall does to a positional sound (TECH_SPEC §8.2): other radii, and a filter that
## muffles it. Furniture does nothing. The one of the player that hears changes little by little.

## Seconds between two looks at the walls, and for the whole change.
const CHECK_TIME: float = 0.1
const FADE_TIME: float = 0.15
const MUFFLED_HZ: float = 1500.0
## Higher than what anybody hears: like no filter.
const OPEN_HZ: float = 20500.0

## From 0, in sight, to 1, behind a wall.
var amount: float = 0.0

var _target: float = 0.0
var _until_check: float = 0.0
var _has_checked: bool = false


## A gate that is open lets everything through, also if the line meets what is left of it.
static func is_behind_a_wall(world: World3D, from: Vector3, to: Vector3) -> bool:
	var line: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, to, CollisionLayers.WORLD_WALLS
	)
	var open_gates: Array[RID] = []
	var hit: Dictionary = world.direct_space_state.intersect_ray(line)
	while not hit.is_empty():
		var body: Node = hit["collider"]
		var gate: Gate = Gate.of(body)
		if gate == null or not gate.is_open:
			return true
		var id: RID = hit["rid"]
		open_gates.append(id)
		line.exclude = open_gates
		hit = world.direct_space_state.intersect_ray(line)
	return false


## In every frame. The first time it does not fade: nothing has sounded yet.
func advance(delta: float, world: World3D, from: Vector3, to: Vector3) -> void:
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = CHECK_TIME
		_target = 1.0 if is_behind_a_wall(world, from, to) else 0.0
	amount = move_toward(amount, _target, delta / FADE_TIME) if _has_checked else _target
	_has_checked = true


## Between the volume that it would have in sight and the one behind the wall.
func volume_db(open_db: float, muffled_db: float) -> float:
	if amount <= 0.0 or amount >= 1.0:
		return muffled_db if amount >= 1.0 else open_db
	return linear_to_db(lerpf(db_to_linear(open_db), db_to_linear(muffled_db), amount))


## The ear hears the steps of a frequency as proportions.
func cutoff_hz() -> float:
	return OPEN_HZ * pow(MUFFLED_HZ / OPEN_HZ, amount)
