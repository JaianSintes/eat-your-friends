class_name TestPlacedSound
extends GdUnitTestSuite
## A sound that comes from a place: how far it is heard, and what a wall does (TECH_SPEC §8.2).

var _sound: PlacedSound
var _listener: Camera3D
var _noise: AudioStream = Tone.create([440.0], 0.1, true)


func before_test() -> void:
	_sound = auto_free(PlacedSound.new())
	add_child(_sound)
	_listener = auto_free(Camera3D.new())
	add_child(_listener)
	_listener.make_current()


func test_without_a_sound_it_stays_silent() -> void:
	assert_object(PlacedSound.play_at(self, Vector3.ZERO, null, 10.0)).is_null()
	_sound.play(null, 10.0)
	assert_bool(_sound.is_sounding()).is_false()


func test_it_goes_down_from_the_start_to_its_radius() -> void:
	_listener.position.x = 5.0
	_sound.play(_noise, 10.0)
	await _wait(2)
	assert_float(_volume()).is_equal_approx(-15.0, 0.01)
	_listener.position.x = 10.5
	await _wait(2)
	assert_float(_volume()).is_equal(Attenuation.SILENCE_DB)


## What is on the floor is heard as far by who is tall. Another storey is far away.
func test_the_height_of_a_body_does_not_count() -> void:
	_sound.play(_noise, 2.0)
	for height: float in [0.0, 1.0, PlacedSound.BODY_HEIGHT, -PlacedSound.BODY_HEIGHT]:
		assert_float(_sound.volume_from(Vector3(1.0, height, 0.0))).is_equal_approx(-15.0, 0.01)
		var far: Vector3 = Vector3(2.1, height, 0.0)
		assert_float(_sound.volume_from(far)).is_equal(Attenuation.SILENCE_DB)
	var above: Vector3 = Vector3.UP * (PlacedSound.BODY_HEIGHT + 2.1)
	assert_float(_sound.volume_from(above)).is_equal(Attenuation.SILENCE_DB)


func test_a_wall_muffles_it_and_it_reaches_less() -> void:
	_add_wall()
	_listener.position.x = 3.0
	await _wait(2)
	_sound.play(_noise, 10.0)
	await _wait(2)
	var factor: float = GameConfig.balance.sfx_wall_radius_factor
	var expected: float = Attenuation.volume_db(3.0, 0.0, 10.0 * factor)
	assert_float(_volume()).is_equal_approx(expected, 0.01)
	assert_float(_cutoff()).is_equal_approx(Occlusion.MUFFLED_HZ, 1.0)
	_listener.position.x = 5.0
	await _wait(2)
	assert_float(_volume()).is_equal(Attenuation.SILENCE_DB)
	# Some reach what they say.
	_sound.play(_noise, 10.0, 8.0)
	await _wait(2)
	assert_float(_volume()).is_equal_approx(Attenuation.volume_db(5.0, 0.0, 8.0), 0.01)


## Each sound with a place has its own filter, and there are many.
func test_its_filter_goes_away_when_it_ends() -> void:
	var buses: int = AudioServer.bus_count
	_sound.play(_noise, 10.0)
	assert_int(AudioServer.bus_count).is_equal(buses + 1)
	_sound.play(_noise, 10.0)
	assert_int(AudioServer.bus_count).is_equal(buses + 1)
	_sound.stop()
	assert_int(AudioServer.bus_count).is_equal(buses)
	assert_bool(_sound.is_sounding()).is_false()
	_sound.play(Tone.create([440.0], 0.05), 10.0)
	await get_tree().create_timer(0.4).timeout
	assert_bool(_sound.is_sounding()).is_false()
	assert_int(AudioServer.bus_count).is_equal(buses)


func _add_wall() -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(0.2, 4.0, 4.0)
	var wall: StaticBody3D = auto_free(StaticBody3D.new())
	wall.collision_layer = CollisionLayers.WORLD_WALLS
	wall.position.x = 1.0
	wall.add_child(shape)
	add_child(wall)


func _wait(frames: int) -> void:
	for _frame: int in frames:
		await get_tree().physics_frame
		await get_tree().process_frame


func _player() -> AudioStreamPlayer3D:
	return _sound.get_child(0)


func _volume() -> float:
	return _player().volume_db


func _cutoff() -> float:
	var bus: int = AudioServer.get_bus_index(_player().bus)
	return (AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter).cutoff_hz
