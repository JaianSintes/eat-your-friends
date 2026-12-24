class_name Camouflage
extends Ability
## Camouflage of the mushroom (GDD §4.3): it stands still and everybody sees an object of the
## kitchen, until it moves or presses the key again.
##
## Its body does not change: the chef grabs it like anybody, and its voice comes from there.

const DISGUISES: PackedScene = preload("res://abilities/camouflage/disguises.tscn")
const TEXTS: Array[String] = ["DISGUISE_ROCK", "DISGUISE_CRATE", "DISGUISE_POT", "DISGUISE_BIN"]
## Metres. Who is further from the place where it stood has moved, whatever its machine says.
const FURTHEST: float = 0.5

var _disguises: Node3D
## Only for who uses it. The keys to walk that were held when it began do not count.
var _has_let_go: bool = false
## Only on the host: where it stands, once its last steps have arrived.
var _place: Vector3
var _until_place: float = 0.0


func _ready() -> void:
	set_physics_process(false)
	_disguises = DISGUISES.instantiate()
	_disguises.hide()
	body.add_child.call_deferred(_disguises)


func lasts() -> bool:
	return true


func option_text() -> String:
	return TEXTS[option]


func pick(new_option: int) -> void:
	if new_option >= 0 and new_option < TEXTS.size():
		option = new_option


## Only on the floor.
func choose(new_option: int) -> int:
	var is_possible: bool = new_option >= 0 and new_option < TEXTS.size()
	return (
		new_option if is_possible and body.probe.is_held_at(body.sync.latest_place()) else NOTHING
	)


func start(choice: int) -> bool:
	if choice < 0 or choice >= TEXTS.size():
		return false
	for index: int in _disguises.get_child_count():
		(_disguises.get_child(index) as Node3D).visible = index == choice
	_set_disguised(true)
	_until_place = MovementSync.LONGEST_TRIP
	_has_let_go = false
	if body.is_local:
		body.set_lit(false)
		body.enter_state(&"UsingAbility")
	set_physics_process(true)
	return true


func finish() -> void:
	set_physics_process(false)
	_set_disguised(false)
	super()


func leave() -> void:
	if is_active:
		link.stop()


func move(delta: float) -> bool:
	body.glide(Vector3.ZERO, delta)
	var is_walking: bool = not body.intent.direction.is_zero_approx()
	if not is_walking:
		_has_let_go = true
	# The jump is not a key that is held: it always comes from now.
	return is_active and not (body.intent.wants_jump or is_walking and _has_let_go)


func _physics_process(delta: float) -> void:
	if not link.multiplayer.is_server():
		return
	if _until_place > 0.0:
		_until_place -= delta
		_place = body.sync.latest_place()
	elif body.sync.latest_place().distance_to(_place) > FURTHEST:
		link.tell_ended(body.player_id)


func _set_disguised(is_disguised: bool) -> void:
	body.is_disguised = is_disguised
	_disguises.visible = is_disguised
	# Its `visible` says other things: whose body it is, and who watches.
	body.visual.layers = 0 if is_disguised else 1
