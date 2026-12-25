class_name TestGradualScene
extends GdUnitTestSuite
## Loading a big scene does not stop the game (TECH_SPEC §7.5).

const MATCH: String = "res://gameplay/match/match.tscn"
const SLOW: String = "res://scene.slow"
const PIECE_MS: int = 100
const MOST_FRAMES: int = 600

var _loader: SlowLoader
var _gradual: GradualScene


func before_test() -> void:
	_gradual = GradualScene.new()
	_loader = SlowLoader.new()
	ResourceLoader.add_resource_format_loader(_loader, true)


func after_test() -> void:
	ResourceLoader.remove_resource_format_loader(_loader)


## No frame waits for more than one piece, and each one goes after what it needs.
func test_the_game_goes_on_between_the_pieces() -> void:
	_gradual.start(SLOW)
	var frames: int = 0
	while _gradual.advance() == GradualScene.Status.LOADING:
		assert_int(_loader.loaded.size()).is_less_equal(frames + 1)
		frames += 1
		await get_tree().process_frame
	assert_int(frames).is_equal(2)
	assert_array(_loader.loaded).is_equal(["res://c.slow", "res://b.slow", SLOW])
	assert_object(_gradual.scene).is_not_null()
	# It is given only once.
	assert_int(_gradual.advance()).is_equal(GradualScene.Status.IDLE)
	assert_object(_gradual.scene).is_null()


func test_what_is_not_wanted_any_more_is_not_given() -> void:
	_gradual.start(SLOW)
	assert_int(_gradual.advance()).is_equal(GradualScene.Status.LOADING)
	_gradual.cancel()
	assert_int(await _finish()).is_equal(GradualScene.Status.IDLE)
	assert_array(_loader.loaded).has_size(1)
	_gradual.start(SLOW)
	assert_int(await _finish()).is_equal(GradualScene.Status.READY)


func test_a_scene_that_does_not_open_is_reported() -> void:
	_loader.is_broken = true
	_gradual.start(SLOW)
	assert_int(await _finish()).is_equal(GradualScene.Status.FAILED)


## Its pieces are found: it does not load all at once.
func test_the_match_has_many_pieces() -> void:
	_gradual.start(MATCH)
	_gradual._take_one()
	var pending: PackedStringArray = _gradual.get("_pending")
	assert_int(pending.size()).is_greater(10)
	assert_int(await _finish()).is_equal(GradualScene.Status.READY)
	assert_int(_gradual.scene.get_state().get_node_count()).is_greater(10)


func _finish() -> GradualScene.Status:
	for _frame: int in MOST_FRAMES:
		var status: GradualScene.Status = _gradual.advance()
		if status != GradualScene.Status.LOADING:
			return status
		await get_tree().process_frame
	return GradualScene.Status.LOADING


## A scene that needs another two, one inside the other, and each one takes long to load.
class SlowLoader:
	extends ResourceFormatLoader

	const NEEDS: Dictionary[String, String] = {
		SLOW: "uid://b::PackedScene::res://b.slow",
		"res://b.slow": "res://c.slow",
		"res://c.slow": "",
	}

	var loaded: Array[String] = []
	var is_broken: bool = false

	func _get_recognized_extensions() -> PackedStringArray:
		return ["slow"]

	func _recognize_path(path: String, _type: StringName) -> bool:
		return NEEDS.has(path)

	func _handles_type(type: StringName) -> bool:
		return type == &"PackedScene"

	func _get_resource_type(path: String) -> String:
		return "PackedScene" if NEEDS.has(path) else ""

	func _exists(path: String) -> bool:
		return NEEDS.has(path)

	func _get_dependencies(path: String, _add_types: bool) -> PackedStringArray:
		var needed: String = NEEDS.get(path, "")
		return needed.split(",", false)

	func _load(path: String, _original: String, _threads: bool, _cache: int) -> Variant:
		loaded.append(path)
		OS.delay_msec(PIECE_MS)
		if is_broken:
			# Without a scene inside.
			return Resource.new()
		var node: Node = Node.new()
		var scene: PackedScene = PackedScene.new()
		scene.pack(node)
		node.free()
		return scene
