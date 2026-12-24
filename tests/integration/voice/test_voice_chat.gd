class_name TestVoiceChat
extends GdUnitTestSuite
## What reaches this machine sounds from the right place. The sound itself is for a person.

const SPEAKER: int = 7

var _chat: VoiceChat
var _changes: Array[bool] = []


func before_test() -> void:
	_changes.clear()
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
	NetSession.voice.received.emit(SPEAKER, _tone(0.05))
	await get_tree().process_frame
	await get_tree().process_frame
	var players: Array[Node] = _speakers(head)[0].find_children(
		"*", "AudioStreamPlayer3D", true, false
	)
	assert_float((players[0] as AudioStreamPlayer3D).volume_db).is_equal_approx(-15.0, 0.001)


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
	EventBus.player_speaking_changed.connect(_on_speaking_changed)
	assert_int(NetSession.voice.get("_sent")).is_greater(sent)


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


func _tone(seconds: float) -> PackedByteArray:
	var tone: ToneVoice = ToneVoice.new(SPEAKER)
	tone.start()
	return tone.read(seconds)


func _speakers(parent: Node) -> Array[Node]:
	return parent.find_children("*", "VoiceSpeaker", false, false)


func _on_speaking_changed(player_id: int, is_speaking: bool) -> void:
	assert_int(player_id).is_equal(SPEAKER)
	_changes.append(is_speaking)
