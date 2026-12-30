class_name Item
extends Node3D
## One of the objects of the match (GDD §7.4): in its place, in the slot of a player, in the air
## or gone. ItemLink says which, and every machine shows it with the bodies that it sees.

## Somebody has taken it. Every machine sees it.
signal taken(player_id: int)
## It has reached the floor. Every machine sees it on its own.
signal landed
## It has touched something in the air. Only the one of the host counts.
signal struck(place: Vector3, normal: Vector3, player_id: int)

enum Status { PLACED, CARRIED, FLYING, GONE }

const SCENE: String = "res://gameplay/items/item.tscn"
const NOBODY: int = 0
const ID: String = "item_%d"
## From the eyes of who carries it: a bit to the right and down, so that it sees it too.
const IN_HAND: Vector3 = Vector3(0.28, -0.25, -0.55)
## The same for the others: nearer the body, or the arm would be too long.
const IN_HAND_OF_OTHERS: Vector3 = Vector3(0.3, -0.42, -0.32)
const IN_HAND_OF_THE_CHEF: Vector3 = Vector3(0.62, -0.62, -0.62)
const IN_HAND_AS_THE_CHEF: Vector3 = Vector3(0.38, -0.42, -0.62)

var status: Status = Status.PLACED
var id: StringName
var data: ItemData
## Where the match put it.
var origin: Transform3D
## Who carries it, or who has thrown it. Null if nobody.
var carrier: PlayerBase
## Who has thrown it the last time, or nobody.
var thrower_id: int = NOBODY

var _place: Vector3
var _is_falling: bool = false
var _fall_speed: float = 0.0
var _flight: Flight
var _has_struck: bool = false
var _is_in_hand: bool = false

@onready var interactable: Interactable = $Interactable
@onready var _look: ItemLook = $Look


static func create(number: int, spot: ItemSpot) -> Item:
	var scene: PackedScene = load(SCENE)
	var item: Item = scene.instantiate()
	item.name = "Item%d" % number
	item.id = spot.item
	item.data = GameConfig.items[spot.item]
	item.origin = spot.place
	(item.get_node("Interactable") as Interactable).id = StringName(ID % number)
	return item


func _ready() -> void:
	# After the players have moved in this frame.
	process_priority = 1
	global_transform = origin
	_place = origin.origin
	_look.start(data)
	interactable.roles = (
		(Interactable.INGREDIENT if data.is_for_ingredients else 0)
		| (Interactable.CHEF if data.is_for_chef else 0)
	)
	interactable.prompt_detail = ItemData.name_key_of(id)
	interactable.used.connect(taken.emit)


func _process(delta: float) -> void:
	match status:
		Status.PLACED:
			_fall(delta)
		Status.CARRIED:
			_show_in_hand()
		Status.FLYING:
			_show_in_the_air()


func _physics_process(delta: float) -> void:
	if status != Status.FLYING or _has_struck:
		return
	var but: RID = carrier.get_rid() if is_instance_valid(carrier) else RID()
	if _flight.advance(get_world_3d().direct_space_state, delta, but):
		# It stays there until the host says where it falls.
		_has_struck = true
		thrower_id = carrier.player_id if is_instance_valid(carrier) else NOBODY
		var victim_id: int = NOBODY if _flight.victim == null else _flight.victim.player_id
		struck.emit(_flight.stop, _flight.normal, victim_id)


## It falls to that place from where it is seen now.
func rest_at(floor_place: Vector3) -> void:
	_change_to(Status.PLACED)
	carrier = null
	_place = floor_place
	_is_falling = true
	_fall_speed = 0.0
	var height: float = maxf(global_position.y - floor_place.y, 0.0)
	global_transform = Transform3D(origin.basis, floor_place + Vector3.UP * height)


## From now on, that is its origin. It does not fall: it was not there.
func appear_at(place: Vector3) -> void:
	_change_to(Status.PLACED)
	carrier = null
	_place = place
	_is_falling = false
	origin.origin = place
	global_transform = origin


## Where it is, or where it is falling to.
func resting_place() -> Vector3:
	return _place


func be_carried(body: PlayerBase, is_in_hand: bool) -> void:
	if status != Status.CARRIED or carrier != body:
		_change_to(Status.CARRIED)
		carrier = body
	if not is_in_hand:
		_leave_the_hand()
	elif not _is_in_hand and is_instance_valid(body):
		body.view.moved.connect(_show_in_hand)
	_is_in_hand = is_in_hand
	_show_in_hand()


## Out of that place, at that speed. It does not touch who throws it.
func fly(from: Vector3, velocity: Vector3) -> void:
	_change_to(Status.FLYING)
	_flight = Flight.new(from, velocity, GameConfig.balance.item_gravity)
	_has_struck = false
	global_transform = Transform3D(origin.basis, from)


## Used up.
func be_gone() -> void:
	_change_to(Status.GONE)
	carrier = null


func _change_to(new_status: Status) -> void:
	_leave_the_hand()
	status = new_status
	visible = status != Status.GONE
	# In the hand it would be in front of everything else.
	var is_placed: bool = status == Status.PLACED
	interactable.collision_layer = CollisionLayers.INTERACTABLES if is_placed else 0


func _leave_the_hand() -> void:
	_is_in_hand = false
	_look.set_in_front(false)
	if is_instance_valid(carrier) and carrier.view.moved.is_connected(_show_in_hand):
		carrier.view.moved.disconnect(_show_in_hand)
		carrier.visual.let_go()


func _fall(delta: float) -> void:
	if not _is_falling:
		return
	_fall_speed += GameConfig.balance.item_gravity * delta
	global_position.y = maxf(global_position.y - _fall_speed * delta, _place.y)
	if global_position.y <= _place.y:
		_is_falling = false
		landed.emit()


func _find_hand(is_own: bool) -> Vector3:
	if Chef.is_seen_as(carrier):
		return IN_HAND_AS_THE_CHEF if is_own else IN_HAND_OF_THE_CHEF
	return IN_HAND if is_own else IN_HAND_OF_OTHERS


## An ingredient cannot carry it, and the chef looks like one: it is neither seen nor used.
func would_unmask(body: PlayerBase) -> bool:
	return body is Chef and (body as Chef).is_masked() and not data.is_for_ingredients


## Not with its hands full of something else, inside some closed furniture or if it is invisible.
func _is_seen_with(body: PlayerBase) -> bool:
	var is_hidden: bool = body.captivity.is_sheltered or body.is_invisible or would_unmask(body)
	return body.can_use_objects() and not is_hidden


## Between the last two steps, as the engine shows the bodies.
func _show_in_the_air() -> void:
	if _has_struck:
		global_position = _flight.stop
		return
	var step: float = get_physics_process_delta_time()
	var late: float = (1.0 - Engine.get_physics_interpolation_fraction()) * step
	global_position = _flight.place_at(maxf(_flight.elapsed - late, 0.0))


## As big as the arms that hold it, that are the ones of a small body.
func _show_in_hand() -> void:
	visible = _is_in_hand and is_instance_valid(carrier) and _is_seen_with(carrier)
	if not visible:
		if is_instance_valid(carrier) and _is_in_hand:
			carrier.visual.let_go()
		return
	var is_own: bool = carrier.view.is_active()
	var size: float = carrier.data.model_scale
	var held: Transform3D = carrier.eyes()
	held *= Transform3D(Basis.from_scale(Vector3.ONE * size), _find_hand(is_own) * size)
	var shown: Transform3D = carrier.global_transform
	if carrier.is_physics_interpolated():
		shown = carrier.get_global_transform_interpolated()
	global_transform = shown * held
	carrier.visual.hold(held.origin)
	_look.set_in_front(is_own)
