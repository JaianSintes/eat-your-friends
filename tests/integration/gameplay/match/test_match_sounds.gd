class_name TestMatchSounds
extends GdUnitTestSuite
## What is heard of what happens in the match (GDD §11.2).

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")
const PLAYER: int = 7
const SOUNDS: SoundLibrary = preload(SoundLibrary.PATH)

var _sounds: MatchSounds
var _chef: Chef
var _ingredient: PlayerBase


## The engine needs a moment to let go of a sound, and these can be the last tests.
func after() -> void:
	AudioManager.stop_sounds()
	await get_tree().create_timer(0.1).timeout


func before_test() -> void:
	AudioManager.stop_sounds()
	_sounds = auto_free(MatchSounds.new())
	add_child(_sounds)
	_chef = auto_free(CHEF.instantiate())
	add_child(_chef)
	_ingredient = auto_free(INGREDIENT.instantiate())
	add_child(_ingredient)
	_ingredient.global_position = Vector3(4.0, 0.0, 2.0)
	_sounds.begin(_find_player, func() -> Chef: return _chef)


func after_test() -> void:
	AudioManager.stop_sounds()


func test_each_event_sounds_from_its_place() -> void:
	var far: float = GameConfig.balance.footstep_radius_sprint
	var near: float = GameConfig.balance.footstep_radius_walk
	EventBus.ingredient_grabbed.emit(PLAYER, 1)
	_check([[SoundLibrary.GRABBED, _ingredient, far], [SoundLibrary.CHEF_GRAB, _chef, far]])
	EventBus.grab_missed.emit()
	_check([[SoundLibrary.CHEF_MISS, _chef, far]])
	EventBus.marinating_started.emit(PLAYER, 0, 90.0)
	_check([[SoundLibrary.MARINATE, _ingredient, far], [SoundLibrary.CHEF_LAUGH, _chef, far]])
	EventBus.ingredient_rescued.emit(PLAYER, 8)
	_check([[SoundLibrary.RESCUED, _ingredient, far]])
	EventBus.ingredient_knocked_down.emit(PLAYER)
	_check([[SoundLibrary.SCARE, _ingredient, far]])
	EventBus.ability_activated.emit(PLAYER, &"dash")
	_check([[&"ability_dash", _ingredient, far]])
	EventBus.ability_activated.emit(PLAYER, MatchSounds.CAMOUFLAGE)
	_check([[&"ability_camouflage", _ingredient, near]])
	EventBus.ability_ended.emit(PLAYER, &"dash")
	_check([])
	EventBus.ability_ended.emit(PLAYER, MatchSounds.CAMOUFLAGE)
	_check([[SoundLibrary.CAMOUFLAGE_END, _ingredient, near]])


func test_who_is_not_there_makes_no_sound() -> void:
	_chef = null
	EventBus.ingredient_grabbed.emit(PLAYER + 1, 1)
	_check([])


func test_the_fuse_sounds_where_it_was() -> void:
	EventBus.task_item_picked_up.emit(TaskBoard.FUSE, PLAYER, Vector3(1.0, 2.0, 3.0))
	assert_vector(_placed()[0].global_position).is_equal(Vector3(1.0, 2.0, 3.0))


## The first phase is how the match starts.
func test_the_hunger_roars_in_the_whole_map() -> void:
	EventBus.hunger_phase_changed.emit(HungerRules.PHASES[0])
	assert_array(AudioManager.playing()).is_empty()
	for phase: StringName in HungerRules.PHASES.slice(1):
		EventBus.hunger_phase_changed.emit(phase)
		_check_everywhere(StringName(SoundLibrary.CHEF_ROAR % phase))


func test_the_end_is_different_for_who_wins() -> void:
	var me: int = multiplayer.get_unique_id()
	for outcome: StringName in MatchOutcome.ALL:
		var outcomes: Dictionary[int, StringName] = {me: outcome}
		EventBus.match_finished.emit(outcomes)
		var has_won: bool = outcome in MatchOutcome.VICTORIES
		_check_everywhere(SoundLibrary.VICTORY if has_won else SoundLibrary.DEFEAT)
	EventBus.exit_closed.emit()
	_check_everywhere(SoundLibrary.EXIT_CLOSED)


## Without one, the game would stop when it has to sound.
func test_all_the_names_have_a_sound() -> void:
	var names: Array[StringName] = []
	for value: Variant in (SoundLibrary as GDScript).get_script_constant_map().values():
		if value is StringName:
			names.append(value)
	for ability: StringName in GameConfig.ABILITIES.values():
		names.append(StringName(SoundLibrary.ABILITY % ability))
	for phase: StringName in HungerRules.PHASES.slice(1):
		names.append(StringName(SoundLibrary.CHEF_ROAR % phase))
	assert_int(names.size()).is_greater(30)
	for id: StringName in names:
		assert_float(SOUNDS.find(id).get_length()).override_failure_message(id).is_greater(0.0)
	for id: StringName in SOUNDS.streams:
		assert_array(names).contains([id])


func _find_player(player_id: int) -> PlayerBase:
	return _ingredient if player_id == PLAYER else null


## For each one, its name, who makes it and its metres. Then they go away.
func _check(expected: Array[Array]) -> void:
	var placed: Array[PlacedSound] = _placed()
	assert_array(placed).has_size(expected.size())
	for index: int in expected.size():
		var id: StringName = expected[index][0]
		var body: PlayerBase = expected[index][1]
		var sound: PlacedSound = placed[index]
		assert_object(sound.current()).override_failure_message(id).is_same(SOUNDS.find(id))
		assert_float(sound.radius).is_equal(expected[index][2])
		assert_float(sound.global_position.distance_to(body.global_position)).is_less(1.0)
		sound.free()


func _check_everywhere(id: StringName) -> void:
	var playing: Array[AudioStreamPlayer] = AudioManager.playing()
	assert_array(playing).has_size(1)
	assert_object(playing[0].stream).override_failure_message(id).is_same(SOUNDS.find(id))
	AudioManager.stop_sounds()


func _placed() -> Array[PlacedSound]:
	var found: Array[PlacedSound] = []
	for child: Node in _sounds.get_children():
		found.append(child as PlacedSound)
	return found
