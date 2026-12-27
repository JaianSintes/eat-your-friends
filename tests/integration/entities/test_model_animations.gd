class_name TestModelAnimations
extends GdUnitTestSuite
## Every model brings the animations that the game asks for (GDD §10.2).

const LOOPS: Array[StringName] = [
	LookMoves.IDLE,
	LookMoves.WALK,
	LookMoves.SPRINT,
	LookMoves.CROUCH,
	LookMoves.CROUCH_WALK,
	LookMoves.FALL,
	LookMoves.USE,
	LookMoves.CARRIED,
	LookMoves.MARINATE,
	LookMoves.ROLL,
	LookMoves.DASH,
]
## The ones of the chef, that has its own skeleton.
const CHEF_LOOPS: Array[StringName] = [
	LookMoves.IDLE,
	LookMoves.WALK,
	LookMoves.CROUCH,
	LookMoves.CROUCH_WALK,
	LookMoves.FALL,
	LookMoves.CARRY,
	LookMoves.CARRY_WALK,
	LookMoves.SMELL,
]
const CHEF_ONCE: Array[StringName] = [LookMoves.GRAB, LookMoves.MISS, LookMoves.PLACE]
const ONCE: Array[StringName] = [
	LookMoves.JUMP,
	LookMoves.LAND,
	LookMoves.GRABBED,
	LookMoves.RESCUED,
	LookMoves.PLANT,
	LookMoves.LOOK_FAR,
]


## The names that the game plays, and which ones go on again and again.
func test_the_models_have_their_animations() -> void:
	for id: StringName in GameConfig.CHARACTERS:
		var data: CharacterData = GameConfig.characters[id]
		if id == GameConfig.CHEF:
			_assert_animations(data.model, CHEF_LOOPS, CHEF_ONCE)
			continue
		for scene: PackedScene in [data.model, data.half_cooked_model, data.cooked_model]:
			if scene != null:
				_assert_animations(scene, LOOPS, ONCE + LookMoves.REACTIONS)


func _assert_animations(
	scene: PackedScene, loops: Array[StringName], once: Array[StringName]
) -> void:
	var model: Node3D = auto_free(scene.instantiate())
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	for id: StringName in loops + once:
		assert_bool(player.has_animation(id)).override_failure_message(id).is_true()
		var repeats: bool = player.get_animation(id).loop_mode == Animation.LOOP_LINEAR
		assert_bool(repeats).override_failure_message(id).is_equal(loops.has(id))
