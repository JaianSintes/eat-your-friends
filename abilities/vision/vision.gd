class_name Vision
extends Ability
## Vision of the carrot (GDD §4.3): for a while it sees, through the walls, the nearest thing of
## interest. The host chooses it, and only the carrot sees it.

const ROUTE_OBJECTS: Array[StringName] = [HatchLink.KEY, PowerLink.KEY, HatchLink.MAP]

var _highlight: Highlight = Highlight.new()
var _left: float = 0.0
## The trapdoor that it shows, or null: nobody else sees that one, so it has to appear first.
var _hatch: Hatch


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		finish()


func finish() -> void:
	_highlight.clear()
	if is_instance_valid(_hatch):
		_hatch.is_spotted = false
	_hatch = null
	set_process(false)
	super()


## Index in `targets`. Each group goes before the next one, however near they are (B3-D34).
func choose(_option: int) -> int:
	var place: Vector3 = body.sync.latest_place()
	var groups: Array[Array] = [
		_open_shortcuts(),
		_pending_tasks(),
		_busy_posts(),
		_open_exit(),
		_route_objects(),
		_veteran(),
	]
	for group: Array[Node3D] in groups:
		var nearest: Node3D = _find_nearest(place, group)
		if nearest != null:
			return targets().find(nearest)
	return NOTHING


func start(choice: int) -> bool:
	var all: Array[Node3D] = targets()
	if choice < 0 or choice >= all.size():
		return false
	if is_own():
		_hatch = all[choice] as Hatch
		if _hatch == null:
			_highlight.show_on(_shown_for(all[choice]))
		else:
			_hatch.is_spotted = true
	_left = data.highlight_duration
	body.visual.do_once(LookMoves.LOOK_FAR)
	set_process(true)
	return true


## Everything that it could show at some moment, in the same order in every machine.
func targets() -> Array[Node3D]:
	var all: Array[Node3D] = []
	all.append_array(link.tasks.objects())
	all.append_array(link.items.board.items())
	all.append_array(StationPost.find_all(get_tree()))
	for place: Node3D in [
		link.exit.door, link.exit.emergency, link.hatch.hatch, link.missions.find_veteran()
	]:
		if place != null:
			all.append(place)
	return all


func _pending_tasks() -> Array[Node3D]:
	var pending: Array[Node3D] = []
	for object: TaskObject in link.tasks.objects():
		if not object.is_completed:
			pending.append(object)
	pending.append_array(link.items.board.placed(TaskBoard.FUSE))
	return pending


func _busy_posts() -> Array[Node3D]:
	var busy: Array[Node3D] = []
	for post: StationPost in StationPost.find_all(get_tree()):
		if link.capture.find_in_post(post.ingredient) != CaptureLink.NOBODY:
			busy.append(post)
	return busy


## The other ways out. They are open for a while, and there is nearly always some task near.
func _open_shortcuts() -> Array[Node3D]:
	var open: Array[Node3D] = []
	if link.exit.emergency != null and link.exit.emergency.is_open:
		open.append(link.exit.emergency)
	if link.hatch.hatch != null and link.hatch.hatch.is_open:
		open.append(link.hatch.hatch)
	return open


func _open_exit() -> Array[Node3D]:
	var open: Array[Node3D] = []
	if link.exit.door != null and link.exit.door.is_open:
		open.append(link.exit.door)
	return open


## The keys of the other ways out and of the light, and the map, if nobody carries them.
func _route_objects() -> Array[Node3D]:
	var found: Array[Node3D] = []
	for id: StringName in ROUTE_OBJECTS:
		found.append_array(link.items.board.placed(id))
	return found


## Not while it hides from the chef.
func _veteran() -> Array[Node3D]:
	var veteran: Veteran = link.missions.find_veteran()
	var found: Array[Node3D] = []
	if veteran != null and not veteran.is_hidden:
		found.append(veteran)
	return found


func _find_nearest(place: Vector3, group: Array[Node3D]) -> Node3D:
	var nearest: Node3D = null
	var shortest: float = data.radius
	for target: Node3D in group:
		var distance: float = place.distance_to(target.global_position)
		if distance <= shortest:
			nearest = target
			shortest = distance
	return nearest


## A post is only a mark on the floor: what is seen is who marinates there.
func _shown_for(target: Node3D) -> Node3D:
	var post: StationPost = target as StationPost
	if post == null:
		return target
	return link.find_player.call(link.capture.find_in_post(post.ingredient))
