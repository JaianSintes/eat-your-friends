class_name TestMatchSounds
extends GdUnitTestSuite
## What is heard of what happens in the match (GDD §11.2).

const CHEF: PackedScene = preload("res://entities/chef/chef.tscn")
const INGREDIENT: PackedScene = preload("res://entities/player_base/player_base.tscn")
const PLAYER: int = 7

var _library: SoundLibrary = load(SoundLibrary.PATH)
## Some tests lend a sound to the ones that are silent.
var _chosen: Dictionary[StringName, AudioStream] = _library.streams.duplicate()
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
	_library.streams.assign(_chosen)


func test_each_event_sounds_from_its_place() -> void:
	var far: float = GameConfig.balance.footstep_radius_sprint
	var near: float = GameConfig.balance.footstep_radius_walk
	EventBus.ingredient_grabbed.emit(PLAYER, 1)
	_check([[SoundLibrary.GRABBED, _ingredient, far], [SoundLibrary.CHEF_GRAB, _chef, far]])
	EventBus.marinating_started.emit(PLAYER, 0, 90.0)
	_check([[SoundLibrary.MARINATE, _ingredient, far], [SoundLibrary.CHEF_LAUGH, _chef, far]])
	EventBus.ingredient_rescued.emit(PLAYER, 8)
	_check([])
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


## It sounds the same to open it and to close it.
func test_the_furniture_sounds_where_it_is() -> void:
	var place: Vector3 = Vector3(2.0, 0.5, -3.0)
	EventBus.hideout_moved.emit(true, place)
	# For now it is silent (B4-D43).
	assert_array(_placed()).is_empty()
	_library.streams[SoundLibrary.DRAWER] = _library.find(SoundLibrary.VICTORY)
	for is_open: bool in [true, false]:
		EventBus.hideout_moved.emit(is_open, place)
		var sounds: Array[PlacedSound] = _placed()
		assert_int(sounds.size()).is_equal(1)
		assert_vector(sounds[0].global_position).is_equal(place)
		assert_float(sounds[0].radius).is_equal(GameConfig.balance.footstep_radius_walk)
		sounds[0].free()


func test_who_is_not_there_makes_no_sound() -> void:
	_chef = null
	EventBus.ingredient_grabbed.emit(PLAYER + 1, 1)
	_check([])


func test_the_fuse_sounds_where_it_was() -> void:
	EventBus.item_picked_up.emit(TaskBoard.FUSE, PLAYER, Vector3(1.0, 2.0, 3.0))
	assert_vector(_placed()[0].global_position).is_equal(Vector3(1.0, 2.0, 3.0))


## The day that they have a sound: for now they are silent (B4-D43).
func test_the_objects_sound_when_they_reach_the_floor() -> void:
	var near: float = GameConfig.balance.item_noise_radius_small
	var far: float = GameConfig.balance.item_noise_radius_loud
	EventBus.item_landed.emit(&"knife", Vector3.ONE)
	EventBus.item_broken.emit(&"plate", PLAYER, Vector3.ONE)
	assert_array(_placed()).is_empty()
	for id: StringName in [
		SoundLibrary.ITEM_LAND_SMALL, SoundLibrary.ITEM_LAND_LOUD, SoundLibrary.PLATE_BREAK
	]:
		_library.streams[id] = _library.find(SoundLibrary.GRABBED).duplicate()
	EventBus.item_landed.emit(&"salt", Vector3.ONE)
	_check_there(SoundLibrary.ITEM_LAND_SMALL, near)
	EventBus.item_landed.emit(&"knife", Vector3.ONE)
	_check_there(SoundLibrary.ITEM_LAND_LOUD, far)
	EventBus.item_broken.emit(&"plate", PLAYER, Vector3.ONE)
	_check_there(SoundLibrary.PLATE_BREAK, far)
	EventBus.item_broken.emit(&"egg", PLAYER, Vector3.ONE)
	_check_there(SoundLibrary.ITEM_LAND_SMALL, near)


## The day that it has a sound: for now it is silent (B4-D37). The first phase is how the match
## starts.
func test_the_hunger_roars_in_the_whole_map() -> void:
	for phase: StringName in HungerRules.PHASES.slice(1):
		var id: StringName = StringName(SoundLibrary.CHEF_ROAR % phase)
		EventBus.hunger_phase_changed.emit(phase)
		assert_array(AudioManager.playing()).is_empty()
		_library.streams[id] = _library.find(SoundLibrary.VICTORY)
		EventBus.hunger_phase_changed.emit(HungerRules.PHASES[0])
		assert_array(AudioManager.playing()).is_empty()
		EventBus.hunger_phase_changed.emit(phase)
		_check_everywhere(id)


func test_the_end_is_different_for_who_wins() -> void:
	var me: int = multiplayer.get_unique_id()
	for outcome: StringName in MatchOutcome.ALL:
		var outcomes: Dictionary[int, StringName] = {me: outcome}
		EventBus.match_finished.emit(outcomes)
		var has_won: bool = outcome in MatchOutcome.VICTORIES
		_check_everywhere(SoundLibrary.VICTORY if has_won else SoundLibrary.DEFEAT)
	EventBus.exit_closed.emit()
	_check_everywhere(SoundLibrary.EXIT_CLOSED)


## Nobody is silent because it was forgotten.
func test_all_the_names_have_a_sound_or_are_silent_on_purpose() -> void:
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
		var is_silent: bool = _library.silent.has(id)
		assert_bool(_library.streams.has(id)).override_failure_message(id).is_not_equal(is_silent)
		if not is_silent:
			assert_float(_library.find(id).get_length()).override_failure_message(id).is_greater(
				0.0
			)
	for id: StringName in _library.streams.keys() + _library.silent:
		assert_array(names).contains([id])
	var saw: AudioStreamWAV = _library.find(SoundLibrary.SAW)
	assert_int(saw.loop_mode).is_equal(AudioStreamWAV.LOOP_FORWARD)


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
		assert_object(sound.current()).override_failure_message(id).is_same(_library.find(id))
		assert_float(sound.radius).is_equal(expected[index][2])
		assert_float(sound.global_position.distance_to(body.global_position)).is_less(1.0)
		sound.free()


## The only one, in the place of the object.
func _check_there(id: StringName, metres: float) -> void:
	var placed: Array[PlacedSound] = _placed()
	assert_array(placed).has_size(1)
	assert_object(placed[0].current()).override_failure_message(id).is_same(_library.find(id))
	assert_float(placed[0].radius).is_equal(metres)
	assert_vector(placed[0].global_position).is_equal(Vector3.ONE)
	placed[0].free()


func _check_everywhere(id: StringName) -> void:
	var playing: Array[AudioStreamPlayer] = AudioManager.playing()
	assert_array(playing).has_size(1)
	assert_object(playing[0].stream).override_failure_message(id).is_same(_library.find(id))
	AudioManager.stop_sounds()


func _placed() -> Array[PlacedSound]:
	var found: Array[PlacedSound] = []
	for child: Node in _sounds.get_children():
		found.append(child as PlacedSound)
	return found
