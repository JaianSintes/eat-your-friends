class_name Camouflage
extends Ability
## Camouflage of the mushroom (GDD §4.3): it stands still and everybody sees an object of the
## kitchen, until it moves or presses the key again.
##
## Its body does not change: the chef grabs it like anybody, and its voice comes from there.

const DISGUISES: PackedScene = preload("res://abilities/camouflage/disguises.tscn")
## Seconds between two hops of who is getting ready, as long as its animation.
const HOP: float = 0.47
const TEXTS: Array[String] = ["DISGUISE_ROCK", "DISGUISE_CRATE", "DISGUISE_POT", "DISGUISE_BIN"]

var _disguises: Node3D
var _until_hop: float = 0.0
var _stillness: Stillness = Stillness.new()


func _ready() -> void:
	set_physics_process(false)
	set_process(false)
	_disguises = DISGUISES.instantiate()
	_disguises.hide()
	body.add_child.call_deferred(_disguises)


## The chef has it only while its Disguise lasts.
func _exit_tree() -> void:
	_disguises.queue_free()


func lasts() -> bool:
	return true


func option_text() -> String:
	return TEXTS[option]


func options() -> Array[String]:
	return TEXTS


func hold_time() -> float:
	return data.disguise_hold_time


func can_prepare() -> bool:
	return super() and body.is_on_floor()


func prepare(value: bool) -> void:
	super(value)
	_until_hop = 0.0
	set_process(value)
	if value and body.is_local:
		_stillness.start()
		body.enter_state(&"UsingAbility")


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
	prepare(false)
	_set_disguised(true)
	_stillness.start()
	if body.is_local:
		body.set_lit(false)
		body.enter_state(&"UsingAbility")
	set_physics_process(true)
	return true


func finish() -> void:
	set_physics_process(false)
	prepare(false)
	_set_disguised(false)
	# It can end without having begun, and who is grabbed shows that.
	if is_active and not body.captivity.is_active():
		body.visual.do_once(LookMoves.PLANT)
	super()


func leave() -> void:
	if is_active:
		link.stop()
	elif is_preparing:
		link.hold(false)


## Letting the key go only matters until it is disguised.
func move(delta: float) -> bool:
	body.glide(Vector3.ZERO, delta)
	var goes_on: bool = is_active or (is_preparing and body.intent.holds_ability)
	return goes_on and not _stillness.is_broken_by(body.intent)


func _process(delta: float) -> void:
	_until_hop -= delta
	if _until_hop <= 0.0:
		_until_hop = HOP
		body.visual.do_once(LookMoves.PLANT)


func _physics_process(delta: float) -> void:
	if not link.multiplayer.is_server():
		return
	if _stillness.has_left(body.sync.latest_place(), delta):
		link.tell_ended(body.player_id)


func _set_disguised(is_disguised: bool) -> void:
	body.is_disguised = is_disguised
	_disguises.visible = is_disguised
	body.visual.set_shown(not is_disguised and not body.is_invisible)
