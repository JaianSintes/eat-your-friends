class_name TestSmellLabel
extends GdUnitTestSuite
## The chef sees when it can smell.

const LABEL: PackedScene = preload("res://ui/hud/smell_label.tscn")
const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const CHEF_ID: int = 1
const CARROT_ID: int = 2

var _services: MatchServices
var _label: SmellLabel


func before_test() -> void:
	_services = auto_free(MatchServices.new())
	add_child(_services)
	_services.start(func() -> PackedInt32Array: return PackedInt32Array([CHEF_ID]))
	_label = auto_free(LABEL.instantiate())
	add_child(_label)
	var bodies: Dictionary[int, PlayerBase] = {}
	for id: int in [CHEF_ID, CARROT_ID]:
		bodies[id] = auto_free((CHEF if id == CHEF_ID else PLAYER).instantiate())
		add_child(bodies[id])
		bodies[id].set_physics_process(false)
		bodies[id].player_id = id
	var find_player: Callable = func(id: int) -> PlayerBase: return bodies.get(id)
	var cast: Dictionary[int, StringName] = {
		CHEF_ID: GameConfig.CHEF, CARROT_ID: &"carrot", 3: &"potato"
	}
	_services.capture.begin(find_player, cast)
	_services.smell.begin(find_player, cast)


func after_test() -> void:
	TranslationServer.set_locale("en")


func test_it_says_the_key_and_then_the_wait() -> void:
	assert_bool(_label.visible).is_false()
	_label.watch(_services.smell, _services.capture)
	assert_str(_text_in("en")).is_equal("[Q] Smell")
	assert_str(_text_in("es")).is_equal("[Q] Olfato")
	_services.smell.notify_smell_started()
	assert_str(_text_in("en")).is_equal("Smelling…")
	assert_str(_text_in("es")).is_equal("Oliendo…")
	_services.smell.notify_smell_ended()
	_services.smell.cooldown_left = 11.2
	assert_str(_text_in("es")).is_equal("Olfato: 12 s")


func test_it_says_that_there_is_no_trail() -> void:
	_label.watch(_services.smell, _services.capture)
	_services.smell.cooldown_left = 30.0
	EventBus.smell_revealed.emit(PackedInt32Array([CARROT_ID]))
	assert_str(_text_in("en")).is_equal("Smell: 30 s")
	EventBus.smell_revealed.emit(PackedInt32Array())
	assert_str(_text_in("en")).is_equal("No trail around here")
	assert_str(_text_in("es")).is_equal("No hay ningún rastro cerca")
	_label._process(GameConfig.balance.smell_reveal_duration)
	assert_str(_text_in("en")).is_equal("Smell: 30 s")


func test_it_is_hidden_with_somebody_in_its_arms_and_at_the_end() -> void:
	_label.watch(_services.smell, _services.capture)
	_label._process(0.0)
	assert_bool(_label.visible).is_true()
	_services.capture.rules.grab(CARROT_ID)
	_label._process(0.0)
	assert_bool(_label.visible).is_false()
	_label.stop()
	assert_bool(_label.is_processing()).is_false()


func _text_in(locale: String) -> String:
	TranslationServer.set_locale(locale)
	_label._process(0.0)
	return _label.text
