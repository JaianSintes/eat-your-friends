class_name TestVoiceChat
extends GdUnitTestSuite
## What reaches this machine sounds from the right place. The sound itself is for a person.

const SPEAKER: int = 7

var _chat: VoiceChat
var _changes: Array[bool] = []


func before_test() -> void:
	_changes.clear()
	NetSession.voice.volumes = PlayerVolumes.new()
	_chat = auto_free(VoiceChat.new())
	add_child(_chat)
	EventBus.player_speaking_changed.connect(_on_speaking_changed)


func after_test() -> void:
	EventBus.player_speaking_changed.disconnect(_on_speaking_changed)


func test_a_voice_sounds_and_says_who_speaks() -> void:
	NetSession.voice.received.emit(SPEAKER, _tone(0.05))
	await get_tree().process_frame
	assert_array(_changes).is_equal([true])
	assert_int(_speakers(_chat).size()).is_equal(1)
	_chat.remove(SPEAKER)
	assert_array(_changes).is_equal([true, false])


func test_in_the_match_it_sounds_from_the_head_of_who_speaks() -> void:
	var head: Node3D = auto_free(Node3D.new())
	add_child(head)
	head.position = Vector3(10.0, 0.0, 0.0)
	_chat.place(SPEAKER, head)
	NetSession.voice.received.emit(SPEAKER, _tone(0.05))
	var speaker: VoiceSpeaker = _speakers(head)[0]
	assert_float(speaker.volume_from(Vector3(5.0, 0.0, 0.0))).is_equal(0.0)
	assert_float(speaker.volume_from(Vector3.ZERO)).is_equal_approx(-15.0, 0.001)
	assert_float(speaker.volume_from(Vector3(-5.0, 0.0, 0.0))).is_equal(Attenuation.SILENCE_DB)
	assert_dict(NetSession.voice.places.call()).is_equal({SPEAKER: head.global_position})


func test_who_is_silenced_does_not_sound() -> void:
	NetSession.voice.volumes.silence(SPEAKER, true)
	NetSession.voice.received.emit(SPEAKER, _tone(0.05))
	assert_int(_speakers(_chat).size()).is_equal(0)
	NetSession.voice.volumes.silence(SPEAKER, false)
	NetSession.voice.volumes.set_volume(SPEAKER, 0.5)
	NetSession.voice.received.emit(SPEAKER, _tone(0.05))
	var speaker: VoiceSpeaker = _speakers(_chat)[0]
	assert_float(speaker.gain_db).is_equal_approx(-6.02, 0.01)
	await get_tree().process_frame
	await get_tree().process_frame
	var flat: AudioStreamPlayer = speaker.get_child(0)
	assert_float(flat.volume_db).is_equal_approx(-6.02, 0.01)
	NetSession.voice.volumes.set_volume(SPEAKER, 1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(flat.volume_db).is_equal(0.0)


func test_the_key_silences_the_own_microphone() -> void:
	var icon: MicrophoneIcon = auto_free(MicrophoneIcon.new())
	icon.watch(_chat)
	add_child(icon)
	var event: InputEventAction = InputEventAction.new()
	event.action = VoiceChat.TOGGLE_MUTE
	event.pressed = true
	_chat._unhandled_input(event)
	assert_bool(_chat.is_silenced()).is_true()
	icon._process(0.0)
	assert_int(icon.look).is_equal(MicrophoneIcon.Look.SILENCED)
	_chat._unhandled_input(event)
	assert_bool(_chat.is_silenced()).is_false()
	icon._process(0.0)
	assert_int(icon.look).is_equal(MicrophoneIcon.Look.OPEN)


func test_in_the_match_who_has_no_place_does_not_sound() -> void:
	var head: Node3D = auto_free(Node3D.new())
	add_child(head)
	_chat.place(SPEAKER, head)
	NetSession.voice.received.emit(SPEAKER + 1, _tone(0.05))
	assert_int(_speakers(_chat).size() + _speakers(head).size()).is_equal(0)


func test_a_character_that_disappears_takes_its_voice_with_it() -> void:
	var head: Node3D = Node3D.new()
	add_child(head)
	_chat.place(SPEAKER, head)
	NetSession.voice.received.emit(SPEAKER, _tone(0.05))
	await get_tree().process_frame
	head.free()
	await get_tree().process_frame
	assert_array(_changes).is_equal([true, false])
	assert_dict(_chat.find_places()).is_empty()


func test_the_volume_follows_the_camera() -> void:
	var head: Node3D = auto_free(Node3D.new())
	add_child(head)
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	camera.make_current()
	camera.position = Vector3(10.0, 0.0, 0.0)
	_chat.place(SPEAKER, head)
	# The one that the local player has chosen is added to it.
	NetSession.voice.volumes.set_volume(SPEAKER, 0.5)
	NetSession.voice.received.emit(SPEAKER, _tone(0.05))
	await get_tree().process_frame
	await get_tree().process_frame
	var players: Array[Node] = _speakers(head)[0].find_children(
		"*", "AudioStreamPlayer3D", true, false
	)
	assert_float((players[0] as AudioStreamPlayer3D).volume_db).is_equal_approx(-21.02, 0.01)


func test_what_would_sound_too_late_is_discarded() -> void:
	for _packet: int in 20:
		NetSession.voice.received.emit(SPEAKER, _tone(0.05))
	var speaker: VoiceSpeaker = _speakers(_chat)[0]
	assert_float(speaker.waiting()).is_between(0.3, VoiceSpeaker.LONGEST_WAIT)


func test_the_key_sends_the_voice() -> void:
	var sent: int = NetSession.voice.get("_sent")
	EventBus.player_speaking_changed.disconnect(_on_speaking_changed)
	Input.action_press(VoiceChat.PUSH_TO_TALK)
	await get_tree().create_timer(VoiceCapture.READ_INTERVAL * 3.0).timeout
	Input.action_release(VoiceChat.PUSH_TO_TALK)
	assert_int(NetSession.voice.get("_sent")).is_greater(sent)
	# Silenced, the same key sends nothing.
	NetSession.voice.volumes.silence(multiplayer.get_unique_id(), true)
	sent = NetSession.voice.get("_sent")
	Input.action_press(VoiceChat.PUSH_TO_TALK)
	await get_tree().create_timer(VoiceCapture.READ_INTERVAL * 3.0).timeout
	Input.action_release(VoiceChat.PUSH_TO_TALK)
	EventBus.player_speaking_changed.connect(_on_speaking_changed)
	assert_int(NetSession.voice.get("_sent")).is_equal(sent)


## In the match, from outside of it: its body is not there any more.
func test_who_is_out_of_the_match_sounds_without_a_place() -> void:
	var heads: Array[Node3D] = [auto_free(Node3D.new()), auto_free(Node3D.new())]
	for index: int in 2:
		add_child(heads[index])
		_chat.place(SPEAKER + index, heads[index])
	_chat.add_spectator(SPEAKER)
	NetSession.voice.received.emit(SPEAKER, _tone(0.05))
	assert_int(_speakers(heads[0]).size()).is_equal(0)
	assert_int(_speakers(_chat).size()).is_equal(1)
	assert_dict(_chat.find_places()).contains_keys([SPEAKER + 1])
	assert_dict(_chat.find_places()).has_size(1)
	_chat.remove(SPEAKER)


## The results: the match no longer decides who hears whom.
func test_without_places_everybody_is_heard_as_in_the_lobby() -> void:
	var head: Node3D = auto_free(Node3D.new())
	add_child(head)
	_chat.place(SPEAKER, head)
	NetSession.voice.received.emit(SPEAKER, _tone(0.05))
	_chat.stop_placing()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(NetSession.voice.places.is_valid()).is_false()
	assert_int(_speakers(head).size()).is_equal(0)
	NetSession.voice.received.emit(SPEAKER, _tone(0.05))
	assert_int(_speakers(_chat).size()).is_equal(1)
	_chat.remove(SPEAKER)


func test_a_wrong_packet_creates_nothing() -> void:
	NetSession.voice.received.emit(SPEAKER, PackedByteArray([1, 2, 3]))
	assert_int(_speakers(_chat).size()).is_equal(0)


func test_after_leaving_the_match_the_places_are_forgotten() -> void:
	var head: Node3D = auto_free(Node3D.new())
	add_child(head)
	_chat.place(SPEAKER, head)
	_chat.free()
	assert_bool(NetSession.voice.places.is_valid()).is_false()


func test_the_voice_has_its_own_bus() -> void:
	for bus: StringName in [&"Music", &"SFX", VoiceSpeaker.BUS, &"UI"]:
		assert_int(AudioServer.get_bus_index(bus)).is_greater(0)


## Behind a wall, near and far. Furniture changes nothing.
func test_a_wall_muffles_it() -> void:
	# The layer, the distance, the volume and whether it is muffled.
	const CASES: Array[Vector4] = [
		Vector4(CollisionLayers.WORLD_WALLS, 1.5, 0.0, 1),
		Vector4(CollisionLayers.WORLD_WALLS, 4.0, -15.0, 1),
		Vector4(CollisionLayers.WORLD_WALLS, 7.0, Attenuation.SILENCE_DB, 1),
		Vector4(CollisionLayers.WORLD_PROPS, 4.0, 0.0, 0),
	]
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	camera.make_current()
	for case: Vector4 in CASES:
		var head: Node3D = auto_free(Node3D.new())
		add_child(head)
		head.position = Vector3(case.y, 0.0, 0.0)
		var wall: StaticBody3D = _add_wall(int(case.x))
		await get_tree().physics_frame
		await get_tree().physics_frame
		_chat.place(SPEAKER, head)
		NetSession.voice.received.emit(SPEAKER, _tone(0.05))
		await get_tree().process_frame
		await get_tree().process_frame
		var player: AudioStreamPlayer3D = _player_of(head)
		assert_float(player.volume_db).is_equal_approx(case.z, 0.01)
		assert_bool(_is_muffled(player.bus)).is_equal(case.w > 0.0)
		_chat.remove(SPEAKER)
		wall.free()


## It goes behind a wall while it speaks: soon, and not at once.
func test_the_change_is_fast_and_without_a_jump() -> void:
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	camera.make_current()
	var head: Node3D = auto_free(Node3D.new())
	add_child(head)
	head.position = Vector3(4.0, 0.0, 0.0)
	_chat.place(SPEAKER, head)
	NetSession.voice.received.emit(SPEAKER, _tone(0.05))
	await get_tree().process_frame
	await get_tree().process_frame
	var player: AudioStreamPlayer3D = _player_of(head)
	assert_float(player.volume_db).is_equal(0.0)
	_add_wall(CollisionLayers.WORLD_WALLS)
	var between: int = 0
	var start: int = Time.get_ticks_msec()
	while player.volume_db > -14.99 and Time.get_ticks_msec() < start + 1000:
		await get_tree().process_frame
		if player.volume_db < -0.1 and player.volume_db > -14.9:
			between += 1
	assert_int(Time.get_ticks_msec() - start).is_between(100, 350)
	assert_int(between).is_greater(2)


func test_the_bus_of_a_voice_goes_away_with_it() -> void:
	var count: int = AudioServer.bus_count
	var head: Node3D = Node3D.new()
	add_child(head)
	_chat.place(SPEAKER, head)
	NetSession.voice.received.emit(SPEAKER, _tone(0.05))
	assert_int(AudioServer.bus_count).is_equal(count + 1)
	var index: int = AudioServer.get_bus_index(_player_of(head).bus)
	assert_str(AudioServer.get_bus_send(index)).is_equal(VoiceSpeaker.BUS)
	head.free()
	await get_tree().process_frame
	assert_int(AudioServer.bus_count).is_equal(count)


## Between the origin and who speaks, 1 m away.
func _add_wall(layer: int) -> StaticBody3D:
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(0.2, 4.0, 4.0)
	var wall: StaticBody3D = auto_free(StaticBody3D.new())
	wall.collision_layer = layer
	wall.add_child(shape)
	wall.position = Vector3(1.0, 0.0, 0.0)
	add_child(wall)
	return wall


func _player_of(head: Node3D) -> AudioStreamPlayer3D:
	return _speakers(head)[0].find_children("*", "AudioStreamPlayer3D", true, false)[0]


func _is_muffled(bus: StringName) -> bool:
	var index: int = AudioServer.get_bus_index(bus)
	var filter: AudioEffectLowPassFilter = AudioServer.get_bus_effect(index, 0)
	var is_on: bool = AudioServer.is_bus_effect_enabled(index, 0)
	return is_on and is_equal_approx(filter.cutoff_hz, Occlusion.MUFFLED_HZ)


func _tone(seconds: float) -> PackedByteArray:
	var tone: ToneVoice = ToneVoice.new(SPEAKER)
	tone.start()
	return tone.read(seconds)


func _speakers(parent: Node) -> Array[Node]:
	return parent.find_children("*", "VoiceSpeaker", false, false)


func _on_speaking_changed(player_id: int, is_speaking: bool) -> void:
	assert_int(player_id).is_equal(SPEAKER)
	_changes.append(is_speaking)
