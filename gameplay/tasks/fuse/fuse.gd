class_name Fuse
extends TaskObject
## The fuse (GDD §7.1 and §7.2): an ingredient takes it from the floor and carries it to its
## panel. If something happens to who carries it, it falls there, and another one can take it.
##
## Every machine shows it in the hands of the body that it sees, like Captivity does. In disguise
## those hands are not seen, and neither is the fuse.

signal taken(player_id: int)
## It has to go to that place: who carried it, or NOBODY if it goes back to its origin. Every
## machine sees it, and only the one of the host counts.
signal fell(player_id: int, place: Vector3)

const NOBODY: int = 0
## The one of the kitchen, but always in front: a wall does not cover what is in the own hand.
const IN_OWN_HAND: Material = preload("res://gameplay/tasks/fuse/fuse_in_hand_material.tres")
## Group of the areas where it cannot stay: getting there needs another task.
const FORBIDDEN: StringName = &"no_items"
## From the eyes of who carries it: a bit to the right and down, so that it sees it too.
const IN_HAND: Vector3 = Vector3(0.28, -0.25, -0.55)
## The same for the others: nearer the body, or the arm would be too long.
const IN_HAND_OF_OTHERS: Vector3 = Vector3(0.3, -0.42, -0.32)
## Metres that it can fall. Under that there is no level.
const HIGHEST_FALL: float = 10.0
## A body on the floor touches it, and walls are never exact.
const SKIN: float = 0.05
## Metres and number of the sides from which somebody can take it, if nobody fits on top of it.
const BESIDE: float = 0.7
const SIDES: int = 8

## Who carries it, or NOBODY.
var carrier_id: int = NOBODY:
	set(value):
		_show_in_hand(carrier_id, false)
		carrier_id = value
		_show_in_hand(carrier_id, true)

var _origin: Transform3D
## Last place of the feet of who carries it.
var _feet: Vector3
## Seconds until it goes back, if nobody can reach it.
var _until_return: float = INF

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	# After the players have moved in this frame.
	process_priority = 1
	_interactable.can_use = func(_id: int) -> bool: return carrier_id == NOBODY
	_interactable.used.connect(_on_used)
	EventBus.ingredient_grabbed.connect(_on_lost.unbind(1))
	EventBus.ingredient_eliminated.connect(_on_lost.unbind(1))
	EventBus.ingredient_escaped.connect(_on_lost)
	EventBus.ingredient_knocked_down.connect(_on_lost)
	EventBus.player_left.connect(_on_lost)


func _process(_delta: float) -> void:
	var body: PlayerBase = find_player.call(carrier_id) if carrier_id != NOBODY else null
	if body == null or body.captivity.is_active():
		return
	_feet = body.global_position
	visible = not body.is_disguised
	_follow(body)


func _physics_process(delta: float) -> void:
	if carrier_id != NOBODY or is_completed:
		return
	_until_return -= delta
	if _until_return <= 0.0:
		_until_return = INF
		fell.emit(NOBODY, _origin.origin)


## Where it has been drawn.
func start() -> void:
	_origin = global_transform


## The host says that it is on the floor, in that place.
func put(place: Vector3) -> void:
	carrier_id = NOBODY
	show()
	global_transform = Transform3D(_origin.basis, place)
	_interactable.collision_layer = CollisionLayers.INTERACTABLES
	var is_lost: bool = not place.is_equal_approx(_origin.origin) and not _can_be_reached(place)
	_until_return = GameConfig.balance.item_respawn_delay if is_lost else INF


## It stays in its panel.
func complete() -> void:
	# Its panel already sounds.
	is_completed = true
	carrier_id = NOBODY
	hide()
	_interactable.collision_layer = 0


func _on_used(player_id: int) -> void:
	_feet = global_position
	carrier_id = player_id
	# In the hand it would be in front of everything else.
	_interactable.collision_layer = 0
	taken.emit(player_id)


func _on_lost(player_id: int) -> void:
	if player_id != NOBODY and player_id == carrier_id:
		fell.emit(player_id, _find_landing(_feet))


func _show_in_hand(player_id: int, is_there: bool) -> void:
	var body: PlayerBase = find_player.call(player_id) if player_id != NOBODY else null
	if body == null:
		return
	if is_there:
		_follow(body)
		body.view.moved.connect(_follow.bind(body))
		return
	if body.view.moved.is_connected(_follow):
		body.view.moved.disconnect(_follow)
	body.visual.let_go()
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = null


## In the hand of who carries it. It is as big as its arms, that are the ones of a small body.
func _follow(body: PlayerBase) -> void:
	var is_own: bool = body.view.is_active()
	var size: float = body.data.model_scale
	var place: Vector3 = (IN_HAND if is_own else IN_HAND_OF_OTHERS) * size
	var held: Transform3D = body.eyes() * Transform3D(Basis.from_scale(Vector3.ONE * size), place)
	var shown: Transform3D = body.global_transform
	if body.is_physics_interpolated():
		shown = body.get_global_transform_interpolated()
	global_transform = shown * held
	body.visual.hold(held.origin)
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = IN_OWN_HAND if is_own else null


## The floor or the furniture under that place. Without any, the same place.
func _find_landing(place: Vector3) -> Vector3:
	var from: Vector3 = place + Vector3.UP * SKIN
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, from + Vector3.DOWN * HIGHEST_FALL, CollisionLayers.WORLD
	)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return place if hit.is_empty() else hit["position"]


## An ingredient can be there, or next to it with nothing in between, as beside a counter.
func _can_be_reached(place: Vector3) -> bool:
	if _is_forbidden(place):
		return false
	if _can_stand_at(place):
		return true
	var eyes: float = GameConfig.characters[GameConfig.INGREDIENT].camera_height_crouched
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for index: int in SIDES:
		var side: Vector3 = place + Vector3.BACK.rotated(Vector3.UP, TAU * index / SIDES) * BESIDE
		var line: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			side + Vector3.UP * eyes, place + _interactable.position, CollisionLayers.WORLD
		)
		if _can_stand_at(side) and space.intersect_ray(line).is_empty():
			return true
	return false


## There is something under it, an ingredient fits there, and it is not a closed place.
func _can_stand_at(place: Vector3) -> bool:
	var data: CharacterData = GameConfig.characters[GameConfig.INGREDIENT]
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = data.body_radius - SKIN
	body.height = data.body_height_crouched - SKIN
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.transform.origin = place + Vector3.UP * (body.height * 0.5 + SKIN)
	query.collision_mask = CollisionLayers.WORLD
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var ground: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		place + Vector3.UP * SKIN, place + Vector3.DOWN * SKIN, CollisionLayers.WORLD
	)
	return (
		space.intersect_shape(query, 1).is_empty()
		and not space.intersect_ray(ground).is_empty()
		and not _is_forbidden(place)
	)


func _is_forbidden(place: Vector3) -> bool:
	var query: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
	query.position = place + Vector3.UP * SKIN
	query.collision_mask = CollisionLayers.TRIGGERS
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_point(query):
		var area: Area3D = hit["collider"]
		if area.is_in_group(FORBIDDEN):
			return true
	return false
