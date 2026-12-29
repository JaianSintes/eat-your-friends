class_name TestInteractionPrompt
extends GdUnitTestSuite

const PROMPT: PackedScene = preload("res://ui/hud/interaction_prompt.tscn")

var _prompt: InteractionPrompt
var _interactor: Interactor
var _object: Interactable
var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	_prompt = auto_free(PROMPT.instantiate())
	_interactor = auto_free(Interactor.new())
	_object = auto_free(Interactable.new())
	_object.prompt = "INTERACT_TEST_BELL"
	add_child(_prompt)
	_prompt.watch(_interactor)


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func test_it_is_hidden_without_an_object() -> void:
	await await_idle_frame()
	assert_bool(_prompt.visible).is_false()


func test_it_says_the_key_in_both_languages() -> void:
	_interactor.target = _object
	assert_str(await _text_in("en")).is_equal("[E] Ring the test bell")
	assert_str(await _text_in("es")).is_equal("[E] Tocar el timbre de prueba")
	assert_bool(_prompt.visible).is_true()


func test_an_object_is_called_by_its_name() -> void:
	_object.prompt = "INTERACT_TAKE"
	_object.prompt_detail = ItemData.name_key_of(&"salt")
	_interactor.target = _object
	assert_str(await _text_in("en")).is_equal("[E] Take: Salt")
	assert_str(await _text_in("es")).is_equal("[E] Coger: Sal")


## While it hides, the key takes it out, and it points at nothing.
func test_a_note_needs_no_object() -> void:
	_interactor.note = Captivity.LEAVE_PROMPT
	assert_str(await _text_in("en")).is_equal("[E] Come out")
	assert_str(await _text_in("es")).is_equal("[E] Salir")
	assert_bool(_prompt.visible).is_true()
	_interactor.note = ""
	await await_idle_frame()
	assert_bool(_prompt.visible).is_false()


## It uses them with the key of its hands, that can be another one.
func test_the_chef_has_its_own_key() -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = KEY_R
	var usual: Array[InputEvent] = InputMap.action_get_events("grab")
	InputMap.action_erase_events("grab")
	InputMap.action_add_event("grab", event)
	_interactor.target = _object
	var texts: Array[String] = [await _text_in("en")]
	_interactor.is_of_the_chef = true
	texts.append(await _text_in("en"))
	InputMap.action_erase_events("grab")
	for old: InputEvent in usual:
		InputMap.action_add_event("grab", old)
	assert_array(texts).is_equal(["[E] Ring the test bell", "[R] Ring the test bell"])


## Wider than its box, it grows to both sides.
func test_a_long_text_stays_in_the_middle() -> void:
	_object.prompt = "INTERACT_LIFT_MECHANISM"
	_object.hold_time = 1.0
	_interactor.target = _object
	for locale: String in GameConfig.LANGUAGES:
		await _text_in(locale)
		await await_idle_frame()
		var middle: float = _prompt.get_viewport_rect().size.x * 0.5
		assert_float(_prompt.get_global_rect().get_center().x).is_equal_approx(middle, 1.0)
	assert_float(_prompt.size.x).is_greater(600.0)


func test_the_bar_is_only_for_what_is_held() -> void:
	_interactor.target = _object
	await await_idle_frame()
	var bar: ProgressBar = _prompt.get_node("Progress")
	assert_bool(bar.visible).is_false()
	_object.hold_time = 1.0
	assert_str(await _text_in("en")).is_equal("Hold [E]: Ring the test bell")
	assert_bool(bar.visible).is_true()


func _text_in(locale: String) -> String:
	TranslationServer.set_locale(locale)
	await await_idle_frame()
	await await_idle_frame()
	var label: Label = _prompt.get_node("Text")
	return label.text
