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


func _tone(seconds: float) -> PackedByteArray:
	var tone: ToneVoice = ToneVoice.new(SPEAKER)
	tone.start()
	return tone.read(seconds)


func _speakers(parent: Node) -> Array[Node]:
	return parent.find_children("*", "VoiceSpeaker", false, false)


func _on_speaking_changed(player_id: int, is_speaking: bool) -> void:
	assert_int(player_id).is_equal(SPEAKER)
	_changes.append(is_speaking)
