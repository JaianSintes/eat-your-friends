class_name Chef
extends PlayerBase
## The chef (GDD §5.1): bigger, always at the same speed, and without jump, sprint or
## flashlight, because its data has none. It goes up low steps on its own.

## The local player wants to grab, to place who it carries, or to eat. Without anybody to grab or
## to eat, the same key takes the object in front, and that goes like any other one.
signal grab_pressed
## The local player wants to smell.
signal smell_pressed
## The local player wants to choose its Disguise.
signal disguise_pressed

const NOBODY: int = 0
## Metres past the edge of a step where its top is looked for.
const LEDGE_DEPTH: float = 0.05
## Lower than this, the round base of the body goes up without help.
const LOWEST_STEP: float = 0.02

## From 0, as in `chef_speed_by_phase`.
var hunger_phase: int = 0
## Null out of a match.
var smell: Smell
## What its dishes have given it.
var perks: ChefPerks = ChefPerks.new()
## Gives who it would grab or eat now, or NOBODY.
var find_prey: Callable = func() -> int: return NOBODY

## The ingredient that it pretends to be with its Disguise, or null (GDD §5.6).
var _mask: CharacterData
var _own_data: CharacterData
## The press of the key that it is holding is to grab or to eat.
var _is_grabbing: bool = false

@onready var silhouettes: Silhouettes = $Silhouettes
@onready var scents: ScentClouds = $ScentClouds
@onready var meal: Meal = $Visual/Meal
@onready var dizziness: Dizziness = $Visual/Dizziness


func _ready() -> void:
	super()
	interactor.is_of_the_chef = true
	_own_data = data
	_show_mask()


func _physics_process(delta: float) -> void:
	super(delta)
	interactor.is_key_taken = is_local and _is_key_taken()
	if is_busy():
		return
	if intent.wants_grab and (_is_grabbing or interactor.target == null):
		grab_pressed.emit()
	if intent.wants_smell and not is_masked():
		smell_pressed.emit()
	if intent.wants_disguise:
		disguise_pressed.emit()


## Whether that player looks like the chef: not while its Disguise lasts.
static func is_seen_as(player: PlayerBase) -> bool:
	return player is Chef and not (player as Chef).is_masked()


## It looks like an ingredient, and moves like it.
func is_masked() -> bool:
	return _mask != null


## In every machine. It looks like that player does now.
func put_mask_on(imitated: PlayerBase) -> void:
	_mask = imitated.data
	_become(_mask, imitated.visual.worn)


## In every machine. It is the chef again, standing there.
func take_mask_off(place: Vector3) -> void:
	_mask = null
	knockdown.stop()
	set_lit(false)
	_become(_own_data, _own_data.model)
	teleport(place)
	sync.restart(place)


func walk_speed() -> float:
	if is_masked():
		return super()
	var balance: BalanceConfig = GameConfig.balance
	var factor: float = balance.rush_chili_speed_factor if perks.has(ChefPerks.FASTER) else 1.0
	return balance.chef_speed_by_phase[hunger_phase] * factor


func top_speed() -> float:
	return super() if is_masked() else walk_speed()


## Metres that its hands reach, to catch somebody.
func grab_range() -> float:
	var balance: BalanceConfig = GameConfig.balance
	var has_long_arms: bool = perks.has(ChefPerks.LONG_ARMS)
	return balance.long_spaghetti_grab_range if has_long_arms else balance.grab_range


## Not with somebody in its arms.
func can_use_objects() -> bool:
	return super() and not visual.moves.is_loaded and not is_busy()


## It eats, or it is stunned: it can only look around and speak.
func is_busy() -> bool:
	return meal.is_active or dizziness.is_active


## In every machine. It stands still until it ends.
func eat(prey: CharacterData, duration: float) -> void:
	meal.start(prey, duration)
	_start_eating()


## The same with one of its own dishes.
func eat_dish(dish: Node3D, duration: float) -> void:
	meal.start_with(dish, duration)
	_start_eating()


## In every machine. It leaves what it was doing, also a meal.
func be_stunned(duration: float) -> void:
	meal.stop()
	visual.moves.forget_once()
	dizziness.start(self, duration)
	enter_state(&"Stunned")


func _become(character: CharacterData, model: PackedScene) -> void:
	set_crouched(false)
	data = character
	visual.start(data, model)
	_fit_to_data()
	_show_mask()
	_leaps.start(self)
	enter_state(&"Idle")


## The others go through it as through any ingredient.
func _show_mask() -> void:
	collision_layer = CollisionLayers.INGREDIENTS if is_masked() else CollisionLayers.CHEF
	solid_characters = CollisionLayers.CHEF if is_masked() else CollisionLayers.INGREDIENTS


func _start_eating() -> void:
	# If it has just grabbed it, its hands do not wait: they go with the bites.
	visual.moves.forget_once()
	enter_state(&"Eating")


## To grab or to eat, and not to use what it points at.
func _is_key_taken() -> bool:
	if intent.holds_grab:
		return _is_grabbing
	return find_prey.call() != NOBODY


func _holds_use_key() -> bool:
	if intent.wants_grab:
		_is_grabbing = find_prey.call() != NOBODY
	return intent.holds_grab and not _is_grabbing


## Against a step it goes up the height of that step, and then moves as always.
func _before_moving(motion: Vector3) -> void:
	var hit: KinematicCollision3D = KinematicCollision3D.new()
	if not is_on_floor() or not test_move(global_transform, motion, hit):
		return
	var height: float = _step_ahead(hit)
	if height < LOWEST_STEP:
		return
	var up: Vector3 = Vector3.UP * height
	if test_move(global_transform, up) or test_move(global_transform.translated(up), motion):
		return
	global_position += up
	# The camera goes up little by little, as when standing up.
	_head.position.y -= height
	view.drop += height


## Height of the step that it has touched, or 0 if it is not a step.
func _step_ahead(hit: KinematicCollision3D) -> float:
	var inwards: Vector3 = Vector3(-hit.get_normal().x, 0.0, -hit.get_normal().z).normalized()
	var ledge: Vector3 = hit.get_position() + inwards * LEDGE_DEPTH
	ledge.y = global_position.y
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		ledge + Vector3.UP * (data.step_height + safe_margin), ledge, CollisionLayers.WORLD
	)
	var top: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if top.is_empty():
		return 0.0
	var normal: Vector3 = top["normal"]
	var place: Vector3 = top["position"]
	return place.y - global_position.y if normal.angle_to(Vector3.UP) < floor_max_angle else 0.0
