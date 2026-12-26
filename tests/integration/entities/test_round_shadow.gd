class_name TestRoundShadow
extends GdUnitTestSuite
## The simple shadow of the characters (TECH_SPEC §11.2).

const PLAYER: PackedScene = preload("res://entities/player_base/player_base.tscn")
const MUSHROOM: CharacterData = preload("res://data/characters/mushroom.tres")

var _look: CharacterLook


func before_test() -> void:
	_look = auto_free(CharacterLook.new())
	add_child(_look)
	_look.start(MUSHROOM)


func after_test() -> void:
	GameConfig.use_quality(&"high")


func test_it_goes_from_the_feet_to_what_is_under_them() -> void:
	var shadow: RoundShadow = _shadow()
	var top: float = shadow.position.y + shadow.size.y * 0.5
	assert_float(top).is_between(0.05, 0.3)
	# In the highest point of a jump it still reaches the floor.
	assert_float(top - shadow.size.y).is_less(-MUSHROOM.jump_height)
	assert_float(shadow.size.x).is_greater(MUSHROOM.body_radius * 2.0)


func test_it_does_not_fall_on_characters() -> void:
	for mesh: MeshInstance3D in _look.meshes():
		assert_int(mesh.layers & _shadow().cull_mask).is_equal(0)
	_look.set_cooked()
	for mesh: MeshInstance3D in _look.meshes():
		assert_int(mesh.layers & _shadow().cull_mask).is_equal(0)


## The disguise has its own.
func test_who_is_not_seen_has_none() -> void:
	_look.set_shown(false)
	assert_bool(_shadow().visible).is_false()
	_look.set_shown(true)
	assert_bool(_shadow().visible).is_true()


func test_the_flashlight_has_shadows_if_the_quality_says_so() -> void:
	for id: StringName in GameConfig.QUALITIES:
		GameConfig.use_quality(id)
		var player: PlayerBase = auto_free(PLAYER.instantiate())
		add_child(player)
		var flashlight: SpotLight3D = player.get_node("Head/Flashlight")
		assert_bool(flashlight.shadow_enabled).is_equal(id != &"low")


func _shadow() -> RoundShadow:
	return _look.find_children("*", "Decal", true, false)[0]
