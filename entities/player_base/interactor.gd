class_name Interactor
extends Node
## What the local player points at, and whether the key is being held on it. It only asks: the
## progress starts when the host says that this player is using the object.

## The number is different in each press: the answer of the host brings it back.
signal pressed(object: Interactable, point: Vector3, press: int)
signal released

var player_id: int = 0
var is_of_the_chef: bool = false
## Without it nothing can be used.
var is_active: bool = true
## It holds the key on an object, as the host says. The others are seen like that too.
var is_using: bool = false
## The key does something else now: the chef has somebody within reach.
var is_key_taken: bool = false
## What can be used now, or null.
var target: Interactable
## Key of the text of what the key does without pointing at anything, or empty.
var note: String = ""

var _point: Vector3
## The camera when the key was pressed, seen from where its player looked then.
var _view: Transform3D = Transform3D.IDENTITY
var _was_pressed: bool = false
var _held: Interactable
var _press: int = 0
var _is_accepted: bool = false
var _elapsed: float = 0.0
## The last press that the host had accepted when it was let go, and the seconds done then.
var _press_then: int = 0
var _done_then: float = 0.0


## In each physics step, after moving. `eye` is where the rules say that its player looks from and
## to, and `camera`, what is seen. To use something moves the body, and the view with it: that
## does not let go what is held, only the mouse and the feet do.
func update(delta: float, is_pressed: bool, eye: Transform3D, camera: Transform3D) -> void:
	var seen: Transform3D = camera if _held == null else eye * _view
	target = _find_target(eye.origin, seen) if is_active else null
	if _held != null:
		_hold(delta, is_pressed)
	if is_pressed and not _was_pressed and target != null:
		_held = target if target.hold_time > 0.0 else null
		_is_accepted = false
		_elapsed = 0.0
		_view = eye.affine_inverse() * seen
		_press += 1
		pressed.emit(target, _point, _press)
	# A key that was already down when it gets its hands back is not a new press: the one that takes
	# it out of some furniture would take it in again.
	_was_pressed = is_pressed or not is_active


## From 0 to 1. What others had already done counts too.
func progress() -> float:
	var is_holding: bool = is_instance_valid(_held)
	if is_holding and _is_accepted:
		return clampf((_held.done + _elapsed) / _held.hold_time, 0.0, 1.0)
	var object: Interactable = _held if is_holding else target
	if not is_instance_valid(object) or not object.keeps_progress:
		return 0.0
	# The host has not said yet that this press has ended, so `done` is still the one from before.
	var is_old: bool = object.is_held_with(player_id, _press_then)
	return clampf((_done_then if is_old else object.done) / object.hold_time, 0.0, 1.0)


func _hold(delta: float, is_pressed: bool) -> void:
	if not is_pressed or target != _held:
		# Without an answer there is nothing new to keep: what was let go before may still count.
		if _is_accepted:
			_press_then = _press
			_done_then = _held.done + _elapsed
		_held = null
		released.emit()
	elif _held.is_held_with(player_id, _press):
		_is_accepted = true
		_elapsed += delta
	elif _is_accepted:
		# The host has finished it: the key has to be pressed again.
		_held = null


## The first thing in the middle of the view, if it is an object that can be used: what is behind
## a wall or a piece of furniture is not. The camera is not where the host measures from, so it
## has to be right from there too.
func _find_target(eye: Vector3, camera: Transform3D) -> Interactable:
	var reach: float = GameConfig.balance.interact_ray_length
	var farthest: float = reach + camera.origin.distance_to(eye)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		camera.origin,
		camera.origin - camera.basis.z * farthest,
		CollisionLayers.WORLD | CollisionLayers.INTERACTABLES
	)
	query.collide_with_areas = true
	query.hit_from_inside = true
	var body: Node3D = get_parent()
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var hit: Dictionary = space.intersect_ray(query)
	# What it cannot use now is not in the way: with its slots full, an object on the floor.
	var object: Interactable = _object_of(hit)
	while object != null and not _can_use(object):
		query.exclude += [object.get_rid()]
		hit = space.intersect_ray(query)
		object = _object_of(hit)
	if object == null:
		return null
	_point = hit["position"]
	if _point.distance_to(eye) > reach:
		return null
	var line: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		eye, _point, CollisionLayers.WORLD_WALLS
	)
	return object if space.intersect_ray(line).is_empty() else null


func _can_use(object: Interactable) -> bool:
	var is_for: bool = InteractionRules.is_for(object, get_parent() as PlayerBase)
	return is_for and object.is_available_to(player_id)


## Or null.
func _object_of(hit: Dictionary) -> Interactable:
	var collider: Object = hit.get("collider")
	return collider as Interactable
