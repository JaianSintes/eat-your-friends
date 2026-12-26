class_name FreightLift
extends TaskObject
## The freight lift (GDD §7.2): while somebody holds the lever, another one goes in and holds
## the mechanism. From inside there is always a way out: the hatch opens when somebody comes
## close to it.
##
## Every machine opens its own hatch, with the lever that the host says and the bodies that it
## sees. It is made of bars: as with the furniture, the chef reaches through it.

## Metres per second. It is only seen: the way is free at once.
const HATCH_SPEED: float = 8.0
const HATCH_HEIGHT: float = 2.3
## Z of the side of the hatch that looks inside.
const THRESHOLD: float = 0.95
## Z of its other side, and half of its width.
const OUTER_SIDE: float = 1.05
const HALF_WIDTH: float = 0.8

var is_open: bool = false

@onready var _interactable: Interactable = $Interactable
@onready var _hatch: StaticBody3D = $Hatch
@onready var _gate: Gate = $Hatch/Gate
@onready var _bars: Node3D = $Bars
@onready var _way_out: Area3D = $WayOut
@onready var _doorway: Area3D = $Doorway


func _ready() -> void:
	_interactable.hold_time = GameConfig.balance.freight_lift_inner_hold
	_interactable.can_use = _can_work
	_gate.is_free_for = _is_coming_out
	_interactable.used.connect(
		func(player_id: int) -> void: _finish(PackedInt32Array([_holder(), player_id]))
	)


func _physics_process(_delta: float) -> void:
	var was_open: bool = is_open
	is_open = (
		is_completed
		or _holder() != LiftLever.NOBODY
		or _way_out.has_overlapping_bodies()
		# It does not close on top of anybody.
		or (is_open and _doorway.has_overlapping_bodies())
	)
	_hatch.collision_layer = 0 if is_open else CollisionLayers.WORLD_PROPS
	if is_open and not was_open:
		_gate.open()
	elif was_open and not is_open:
		_gate.close()
	if is_open != was_open:
		_play(SoundLibrary.HATCH)


func _process(delta: float) -> void:
	var height: float = HATCH_HEIGHT if is_open else 0.0
	_bars.position.y = move_toward(_bars.position.y, height, HATCH_SPEED * delta)


## Only from inside, and while another one holds the lever. The host knows the others a bit
## late: who presses the key right after going in is inside, although it does not see it yet.
func _can_work(player_id: int) -> bool:
	if is_completed or _holder() == LiftLever.NOBODY:
		return false
	var player: PlayerBase = find_player.call(player_id)
	if player == null:
		return false
	var lateness: float = 0.0 if player.is_local else 1.0 / MovementSync.SENDS_PER_SECOND
	var margin: float = player.allowed_speed(false) * lateness
	return to_local(player.sync.latest_place()).z < THRESHOLD + margin


## Its last message was already inside or in the doorway. Its own hatch has opened for it, and
## the host does not see that yet: it shows the others a bit late.
func _is_coming_out(player: PlayerBase) -> bool:
	var place: Vector3 = to_local(player.sync.latest_place())
	var edge: float = OUTER_SIDE + player.data.body_radius * BodyProbe.SUPPORT_WIDTH
	return absf(place.x) < HALF_WIDTH and place.z < edge


func _holder() -> int:
	for object: TaskObject in others:
		var lever: LiftLever = object as LiftLever
		if lever != null:
			return lever.holder()
	return LiftLever.NOBODY
