class_name GradualScene
extends RefCounted
## Loads a big scene piece by piece, some in each frame: meanwhile the game goes on, and the
## others keep receiving that this player is alive.
##
## Not in another thread: with ResourceLoader.load_threaded_request, in Godot 4.7.2, one of each
## twenty loads of the match never ended (#52).

enum Status { IDLE, LOADING, READY, FAILED }

## Time for the pieces of one frame. A piece that needs more takes a whole frame.
const BUDGET_MS: int = 30

## Only with READY.
var scene: PackedScene

var _path: String = ""
## Pieces that wait, the last one first. Each one goes after the ones that it needs.
var _pending: PackedStringArray = []
## The ones whose own pieces are already in the list.
var _opened: Dictionary[String, bool] = {}
## Without this, the engine would forget each piece before the scene asks for it.
var _pieces: Array[Resource] = []


## `hidden` are pieces that it needs and that nobody would find: the engine does not say what a
## script preloads or uses. They go before it.
func start(path: String, hidden: PackedStringArray = []) -> void:
	cancel()
	_path = path
	_pending = [path]
	_pending.append_array(hidden)


## What was loaded is forgotten.
func cancel() -> void:
	_path = ""
	_pending.clear()
	_opened.clear()
	_pieces.clear()


## In each frame. READY and FAILED are given only once.
func advance() -> Status:
	scene = null
	if _path.is_empty():
		return Status.IDLE
	var end: int = Time.get_ticks_msec() + BUDGET_MS
	while not _pending.is_empty():
		_take_one()
		if Time.get_ticks_msec() >= end:
			break
	if not _pending.is_empty():
		return Status.LOADING
	# The scene itself is the last piece.
	scene = _pieces[-1] as PackedScene
	cancel()
	return Status.FAILED if scene == null else Status.READY


func _take_one() -> void:
	var path: String = _pending[-1]
	if not _opened.has(path):
		_opened[path] = true
		for dependency: String in ResourceLoader.get_dependencies(path):
			var piece: String = _path_of(dependency)
			if not _opened.has(piece) and ResourceLoader.exists(piece):
				_pending.append(piece)
		return
	_pending.remove_at(_pending.size() - 1)
	_pieces.append(ResourceLoader.load(path))


## The engine gives a path, or "uid::type::path".
func _path_of(dependency: String) -> String:
	return dependency.get_slice("::", dependency.get_slice_count("::") - 1)
