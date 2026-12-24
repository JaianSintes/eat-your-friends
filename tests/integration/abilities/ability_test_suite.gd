class_name AbilityTestSuite
extends TaskTestSuite
## A match with tasks where each player has the ability of its ingredient. The last one is always
## the one that the test looks at.

const DOOR: PackedScene = preload("res://gameplay/exit/exit_door.tscn")
const POST: PackedScene = preload("res://gameplay/capture/station_post.tscn")
## Without a machine: one can marinate, and the other one is the chef.
const POTATO: int = 99
const CHEF: int = 98
const POST_PLACE: Vector3 = Vector3(0.0, 0.0, 6.0)
## Nearer than the others: closed, it does not count.
const DOOR_PLACE: Vector3 = Vector3(0.0, 0.0, 4.0)

## In all the machines, as [player, ability].
var _activated: Array[Array] = []
var _ended: Array[Array] = []


func before_test() -> void:
	super()
	_activated.clear()
	_ended.clear()
	EventBus.ability_activated.connect(_note_activated)
	EventBus.ability_ended.connect(_note_ended)


func after_test() -> void:
	EventBus.ability_activated.disconnect(_note_activated)
	EventBus.ability_ended.disconnect(_note_ended)
	super()


## The host and a client: one of them has that character. At first nobody marinates, and the exit
## is closed.
func _create_ability_match(
	character: StringName, places: Dictionary[StringName, Array], user: int = 1
) -> Array[Node]:
	var sessions: Array[Node] = await _create_match(2, places)
	var cast: Dictionary[int, StringName] = {_id(sessions[1 - user]): &"mushroom"}
	cast[_id(sessions[user])] = character
	cast[POTATO] = &"potato"
	cast[CHEF] = GameConfig.CHEF
	for id: int in [POTATO, CHEF]:
		_bodies[id] = PLAYER.instantiate()
		sessions[0].add_child(_bodies[id])
		_bodies[id].set_physics_process(false)
		_bodies[id].player_id = id
	var post: StationPost = auto_free(POST.instantiate())
	post.ingredient = &"potato"
	post.position = POST_PLACE
	add_child(post)
	for session: Node in sessions:
		var door: ExitDoor = DOOR.instantiate()
		door.position = DOOR_PLACE
		_levels[session].add_child(door)
		var services: MatchServices = _services(session)
		var find_player: Callable = func(id: int) -> PlayerBase: return _bodies.get(id)
		services.capture.begin(find_player, cast)
		services.exit.begin(_levels[session], find_player)
		services.abilities.begin(find_player, cast)
		# The tests pass the time.
		services.abilities.set_physics_process(false)
	return sessions


func _use(session: Node) -> void:
	_abilities(session).press()
	await _wait_for_the_host()


func _pass_time(sessions: Array[Node], seconds: float) -> void:
	for session: Node in sessions:
		_abilities(session)._physics_process(seconds)


func _abilities(session: Node) -> AbilityLink:
	return _services(session).abilities


func _services(session: Node) -> MatchServices:
	return session.get("services")


func _note_activated(player_id: int, ability: StringName) -> void:
	_activated.append([player_id, ability])


func _note_ended(player_id: int, ability: StringName) -> void:
	_ended.append([player_id, ability])
