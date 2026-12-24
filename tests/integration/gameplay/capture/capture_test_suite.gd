class_name CaptureTestSuite
extends SessionTestSuite
## A match with a chef, an ingredient, the host and a station, and what everybody hears.

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")

## Events heard by all the machines of this process.
var _grabs: Array[Array] = []
var _eliminations: Array[Array] = []
var _marinades: Array[Array] = []
var _bodies: Dictionary[int, PlayerBase] = {}
var _posts: Array[StationPost] = []
var _now: float = 0.0


func before_test() -> void:
	super()
	_grabs.clear()
	_eliminations.clear()
	_marinades.clear()
	_bodies.clear()
	_posts.clear()
	_now = 0.0
	EventBus.ingredient_grabbed.connect(_note_grab)
	EventBus.ingredient_eliminated.connect(_note_elimination)
	EventBus.marinating_started.connect(_note_marinade)


func after_test() -> void:
	EventBus.ingredient_grabbed.disconnect(_note_grab)
	EventBus.ingredient_eliminated.disconnect(_note_elimination)
	EventBus.marinating_started.disconnect(_note_marinade)
	super()


## The host and two clients. The chef looks at the last of the others, and the first one is a
## bit to its side.
func _create_match(chef_index: int) -> Array[Node]:
	var sessions: Array[Node] = await _create_sessions(3)
	var cast: Dictionary[int, StringName] = {}
	var places: Array[Vector3] = [Vector3(0.0, 0.0, -1.0), Vector3(0.7, 0.0, -1.0)]
	for index: int in [2, 1, 0]:
		var id: int = _id(sessions[index])
		var is_chef: bool = index == chef_index
		var body: PlayerBase = (CHEF if is_chef else PLAYER).instantiate()
		cast[id] = GameConfig.CHEF if is_chef else (&"potato" if index == 2 else &"carrot")
		sessions[0].add_child(body)
		body.set_process(false)
		body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		# Without a link: here only its place matters.
		body.sync.set("_body", body)
		body.player_id = id
		if is_chef:
			body.input = FixedInput.new()
			body.add_child(body.input)
		else:
			body.position = places.pop_front()
		_bodies[id] = body
	for session: Node in sessions:
		var find_player: Callable = func(id: int) -> PlayerBase: return _bodies.get(id)
		_service(session).begin(find_player, cast)
		_service(session).clock = func() -> float: return _now
	_add_station()
	for _step: int in 2:
		await get_tree().physics_frame
	return sessions


## Far from the others, with the posts as close to each other as in the kitchen.
func _add_station() -> void:
	for ingredient: StringName in GameConfig.CHARACTERS.slice(1):
		var post: StationPost = auto_free(StationPost.new())
		post.ingredient = ingredient
		post.seat = Vector3(0.0, 0.95, -1.15)
		post.position = Vector3(1.9 * _posts.size(), 0.0, -30.0)
		post.add_to_group(StationPost.GROUP)
		add_child(post)
		_posts.append(post)


## Where the chef stands to place it.
func _in_front_of(ingredient: StringName) -> Vector3:
	return _posts[GameConfig.CHARACTERS.find(ingredient) - 1].position


## The key: that machine chooses the target.
func _press(session: Node) -> void:
	_service(session).press(_bodies[_id(session)] as Chef)


## A request with any target, as a modified client could send.
func _ask(session: Node, target_id: int) -> void:
	_service(session).request_grab.rpc_id(SessionLink.HOST_ID, target_id, 0.0)


func _ask_to_place(session: Node, yaw: float = 0.0) -> void:
	_service(session).request_place.rpc_id(SessionLink.HOST_ID, yaw)


## Enough for a message to arrive and its answer to come back.
func _wait_for_the_host() -> void:
	for _step: int in 6:
		await get_tree().physics_frame


func _three_times(event: Array) -> Array:
	return [event, event, event]


func _service(session: Node) -> CaptureLink:
	return session.get("capture")


func _id(session: Node) -> int:
	return session.multiplayer.get_unique_id()


func _note_grab(player_id: int, captures: int) -> void:
	_grabs.append([player_id, captures])


func _note_marinade(player_id: int, post_index: int, duration: float) -> void:
	_marinades.append([player_id, post_index, duration])


func _note_elimination(player_id: int, reason: StringName) -> void:
	_eliminations.append([player_id, reason])


class Lines:
	extends Logger
	var text: String = ""

	func _log_message(message: String, _error: bool) -> void:
		text += message
