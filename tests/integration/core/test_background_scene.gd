class_name TestBackgroundScene
extends GdUnitTestSuite
## Loading a scene does not stop the game (TECH_SPEC §7.5).

const SLOW: String = "res://slow_scene.tscn"
const SECONDS: float = 0.5
const MOST_FRAMES: int = 600

var _loader: SlowLoader
var _background: BackgroundScene


func before_test() -> void:
	_background = BackgroundScene.new()
	_loader = SlowLoader.new()
	ResourceLoader.add_resource_format_loader(_loader, true)


func after_test() -> void:
	# The engine does not let go of a load that nobody asks for.
	await _finish()
	ResourceLoader.remove_resource_format_loader(_loader)


## The frames go on while it loads.
func test_the_game_goes_on_while_it_loads() -> void:
	assert_int(_background.start(SLOW)).is_equal(OK)
	var start: int = Time.get_ticks_msec()
	var frames: int = 0
	while _background.advance() == BackgroundScene.Status.LOADING:
		frames += 1
		await get_tree().process_frame
	assert_float((Time.get_ticks_msec() - start) / 1000.0).is_greater(SECONDS * 0.8)
	assert_int(frames).is_greater(10)
	assert_object(_background.scene).is_not_null()
	# It is given only once.
	assert_int(_background.advance()).is_equal(BackgroundScene.Status.IDLE)
	assert_object(_background.scene).is_null()


func test_what_is_not_wanted_any_more_is_not_given() -> void:
	_background.start(SLOW)
	_background.cancel()
	assert_int(_background.advance()).is_equal(BackgroundScene.Status.LOADING)
	assert_int(await _finish()).is_equal(BackgroundScene.Status.IDLE)
	assert_object(_background.scene).is_null()


## Out of a session and into another one while the match still loads.
func test_it_can_be_wanted_again() -> void:
	_background.start(SLOW)
	_background.cancel()
	assert_int(_background.start(SLOW)).is_equal(OK)
	assert_int(await _finish()).is_equal(BackgroundScene.Status.READY)
	assert_int(_loader.loads).is_equal(1)


func test_a_scene_that_does_not_open_is_reported() -> void:
	_loader.is_broken = true
	_background.start(SLOW)
	assert_int(await _finish()).is_equal(BackgroundScene.Status.FAILED)


func _finish() -> BackgroundScene.Status:
	for _frame: int in MOST_FRAMES:
		var status: BackgroundScene.Status = _background.advance()
		if status != BackgroundScene.Status.LOADING:
			return status
		await get_tree().process_frame
	return BackgroundScene.Status.LOADING


## A scene that takes long to load.
class SlowLoader:
	extends ResourceFormatLoader

	var loads: int = 0
	var is_broken: bool = false

	func _get_recognized_extensions() -> PackedStringArray:
		return ["tscn"]

	func _recognize_path(path: String, _type: StringName) -> bool:
		return path == SLOW

	func _handles_type(type: StringName) -> bool:
		return type == &"PackedScene"

	func _get_resource_type(path: String) -> String:
		return "PackedScene" if path == SLOW else ""

	func _exists(path: String) -> bool:
		return path == SLOW

	func _load(_path: String, _original: String, _threads: bool, _cache: int) -> Variant:
		loads += 1
		OS.delay_msec(int(SECONDS * 1000.0))
		if is_broken:
			# Without a scene inside.
			return Resource.new()
		var node: Node = Node.new()
		var scene: PackedScene = PackedScene.new()
		scene.pack(node)
		node.free()
		return scene
