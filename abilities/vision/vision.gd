class_name Vision
extends Ability
## Vision of the carrot (GDD §4.3): for a while it sees, through the walls, the nearest thing of
## interest. The host chooses it, and only the carrot sees it.

var _highlight: Highlight = Highlight.new()
var _left: float = 0.0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		finish()


func finish() -> void:
	_highlight.clear()
	set_process(false)
	super()


## Index in `targets`. An unfinished task goes before who marinates, and that before the exit
## (B3-D34), however near they are.
func choose(_option: int) -> int:
	var place: Vector3 = body.sync.latest_place()
	for group: Array[Node3D] in [_pending_tasks(), _busy_posts(), _open_exit()]:
		var nearest: Node3D = _find_nearest(place, group)
		if nearest != null:
			return targets().find(nearest)
	return NOTHING


func start(choice: int) -> bool:
	var all: Array[Node3D] = targets()
	if choice < 0 or choice >= all.size():
		return false
	if is_own():
		_highlight.show_on(_shown_for(all[choice]))
	_left = data.highlight_duration
	body.visual.do_once(LookMoves.LOOK_FAR)
	set_process(true)
	return true


## Everything that it could show at some moment, in the same order in every machine.
func targets() -> Array[Node3D]:
	var all: Array[Node3D] = []
	all.append_array(link.tasks.objects())
	all.append_array(StationPost.find_all(get_tree()))
	if link.exit.door != null:
		all.append(link.exit.door)
	return all


func _pending_tasks() -> Array[Node3D]:
	var pending: Array[Node3D] = []
	for object: TaskObject in link.tasks.objects():
		var fuse: Fuse = object as Fuse
		var is_carried: bool = fuse != null and fuse.carrier_id != Fuse.NOBODY
		if not object.is_completed and not is_carried:
			pending.append(object)
	return pending


func _busy_posts() -> Array[Node3D]:
	var busy: Array[Node3D] = []
	for post: StationPost in StationPost.find_all(get_tree()):
		if link.capture.find_marinating(post.ingredient) != CaptureLink.NOBODY:
			busy.append(post)
	return busy


func _open_exit() -> Array[Node3D]:
	var doors: Array[Node3D] = []
	if link.exit.door != null and link.exit.door.is_open:
		doors.append(link.exit.door)
	return doors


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
	return link.find_player.call(link.capture.find_marinating(post.ingredient))
