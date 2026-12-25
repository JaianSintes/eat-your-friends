class_name BackgroundScene
extends RefCounted
## Loads one scene in another thread: meanwhile the game goes on, and the others keep receiving
## that this player is alive.

enum Status { IDLE, LOADING, READY, FAILED }

## Only with READY.
var scene: PackedScene

var _path: String = ""
var _is_wanted: bool = false


## If it is still loading from before, it goes on with the same load.
func start(path: String) -> Error:
	_is_wanted = true
	if not _path.is_empty():
		return OK
	var error: Error = ResourceLoader.load_threaded_request(path, "PackedScene")
	if error == OK:
		_path = path
	return error


## A load cannot be stopped: it goes on, and what it gives is ignored.
func cancel() -> void:
	_is_wanted = false


## In each frame. READY and FAILED are given only once.
func advance() -> Status:
	scene = null
	if _path.is_empty():
		return Status.IDLE
	var progress: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(_path)
	if progress == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return Status.LOADING
	# Without asking for it, the engine keeps it for ever.
	scene = ResourceLoader.load_threaded_get(_path) as PackedScene
	_path = ""
	if not _is_wanted:
		scene = null
		return Status.IDLE
	return Status.FAILED if scene == null else Status.READY
