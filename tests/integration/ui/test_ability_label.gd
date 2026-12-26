class_name TestAbilityLabel
extends GdUnitTestSuite
## The key of the ability, and how long is left to use it again.

const LABEL: PackedScene = preload("res://ui/hud/ability_label.tscn")
const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const PLAYER_ID: int = 7

var _label: AbilityLabel
var _link: AbilityLink
var _player: PlayerBase
var _locale: String


## The engine needs a moment to let go of a sound, and these can be the last tests.
func after() -> void:
	AudioManager.stop_sounds()
	await get_tree().create_timer(0.1).timeout


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	_player = auto_free(PLAYER.instantiate())
	add_child(_player)
	_player.set_physics_process(false)
	_player.player_id = PLAYER_ID
	_link = auto_free(AbilityLink.new())
	add_child(_link)
	_label = auto_free(LABEL.instantiate())
	add_child(_label)
	_label.watch(_player, _link)
	_begin(&"carrot")


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func test_it_says_the_key_or_the_seconds_left() -> void:
	assert_str(_text_in("en")).is_equal("[Q] Vision")
	assert_str(_text_in("es")).is_equal("[Q] Visión")
	_link.cooldowns.start(PLAYER_ID, 14.2)
	assert_str(_text_in("en")).is_equal("Vision: 15 s")
	_link.cooldowns.advance(14.2)
	assert_str(_text_in("en")).is_equal("[Q] Vision")


## The one that lasts says what is chosen, and then how to stop it.
func test_the_camouflage_says_the_disguise() -> void:
	_begin(&"mushroom")
	await get_tree().process_frame
	_link.find_ability(PLAYER_ID).pick(1)
	assert_str(_text_in("en")).is_equal("[Q] Camouflage: Box")
	assert_str(_text_in("es")).is_equal("[Q] Camuflaje: Caja")
	_link.find_ability(PLAYER_ID).is_active = true
	assert_str(_text_in("es")).is_equal("[Q] Quitarte el disfraz")


func test_it_is_hidden_when_there_is_nothing_to_use() -> void:
	_label._process(0.0)
	assert_bool(_label.visible).is_true()
	_player.captivity.be_out(Captivity.ESCAPED)
	_label._process(0.0)
	assert_bool(_label.visible).is_false()
	_begin(GameConfig.CHEF)
	_player.captivity.be_released(Vector3.ZERO)
	_label._process(0.0)
	assert_bool(_label.visible).is_false()


func test_a_warning_sounds_when_there_is_nothing_to_use_it_on() -> void:
	AudioManager.stop_sounds()
	_link.failed.emit()
	assert_array(AudioManager.playing()).has_size(1)
	AudioManager.stop_sounds()


func _begin(character: StringName) -> void:
	var cast: Dictionary[int, StringName] = {PLAYER_ID: character}
	_link.begin(func(_id: int) -> PlayerBase: return _player, cast)


func _text_in(locale: String) -> String:
	TranslationServer.set_locale(locale)
	_label._process(0.0)
	return (_label.get_node("Text") as Label).text
