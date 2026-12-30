class_name VoiceChat
extends Node
## Voice of a scene: sends the one of the local player and plays the ones of the others.
##
## In the lobby everybody hears everybody. In the match, `place` says where each one is, and who
## is out of it has no place.

## Only one at a time can read the microphone.
const GROUP: StringName = &"voice_chat"
const PUSH_TO_TALK: StringName = &"push_to_talk"
const TOGGLE_MUTE: StringName = &"toggle_mute"

var _link: VoiceLink
var _device: VoiceDevice
var _capture: VoiceCapture
var _speakers: Dictionary[int, VoiceSpeaker] = {}
## Heads of the players. Empty in the lobby.
var _places: Dictionary[int, Node3D] = {}
var _speaking: Dictionary[int, bool] = {}
## Who sounds like another one, and like whom.
var _imitated: Dictionary[int, int] = {}
## Somebody has asked in this frame.
var _is_tested: bool = false


func _ready() -> void:
	var device: VoiceDevice = ToneVoice.new(multiplayer.get_unique_id())
	if SteamService.is_available:
		device = SteamVoice.new()
	start(NetSession.voice, device)


func start(link: VoiceLink, device: VoiceDevice) -> void:
	add_to_group(GROUP)
	_link = link
	_device = device
	_capture = VoiceCapture.new(device, GameConfig.settings.voice_threshold_db)
	_link.received.connect(_on_received)
	EventBus.player_left.connect(remove)
	EventBus.chef_disguised.connect(imitate)
	EventBus.chef_unmasked.connect(stop_imitating)


func _exit_tree() -> void:
	_capture.stop()
	_link.forget_places()


func _process(delta: float) -> void:
	_capture.threshold_db = GameConfig.settings.voice_threshold_db
	_capture.is_tested = _is_tested
	_is_tested = false
	var is_key_held: bool = Input.is_action_pressed(PUSH_TO_TALK)
	var packet: PackedByteArray = _capture.advance(
		delta, GameConfig.settings.is_push_to_talk, is_key_held, is_silenced()
	)
	if not packet.is_empty():
		_link.send(packet)
		var own: VoiceProfile = _link.profile_of(multiplayer.get_unique_id())
		if own.is_learning():
			_learn(multiplayer.get_unique_id(), _device.decode(packet))
	_set_speaking(multiplayer.get_unique_id(), _capture.is_speaking)
	for player_id: int in _speakers:
		_speakers[player_id].gain_db = _link.volumes.gain_db(player_id)
		_set_speaking(player_id, _speakers[player_id].is_sounding())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE_MUTE):
		_link.volumes.silence(multiplayer.get_unique_id(), not is_silenced())


## How loud the microphone hears now, in decibels. While somebody asks, it records all the time.
func test_microphone() -> float:
	_is_tested = true
	return _capture.take_level()


## The local player has silenced its own microphone.
func is_silenced() -> bool:
	return _link.volumes.is_silenced(multiplayer.get_unique_id())


## The local player is heard now.
func is_speaking() -> bool:
	return _capture.is_speaking


## From now on that player speaks from there, and hears from there.
func place(player_id: int, head: Node3D) -> void:
	_places[player_id] = head
	# The speaker is its child: it goes away with it.
	head.tree_exiting.connect(remove.bind(player_id), CONNECT_ONE_SHOT)
	_link.places = find_places


## From now on the voice of that player resembles the one of the other, for who hears it here.
func imitate(player_id: int, other_id: int) -> void:
	_imitated[player_id] = other_id
	if _speakers.has(player_id):
		_speakers[player_id].imitate(
			_link.profile_of(player_id), _link.profile_of(other_id), GameConfig.voice_filter
		)


func stop_imitating(player_id: int) -> void:
	_imitated.erase(player_id)
	if _speakers.has(player_id):
		_speakers[player_id].be_itself()


## That player is out of the match. Only the others that are out hear it, without a place.
func add_spectator(player_id: int) -> void:
	remove(player_id)
	_link.add_spectator(player_id)


## The local player is out of the match, and hears what that one hears.
func follow(player_id: int) -> void:
	_link.follow(player_id)


## From now on everybody hears everybody, as in the lobby.
func stop_placing() -> void:
	for player_id: int in _places.keys():
		remove(player_id)
	_imitated.clear()
	_link.forget_places()


func remove(player_id: int) -> void:
	if _speakers.has(player_id):
		_speakers[player_id].queue_free()
		_speakers.erase(player_id)
	_places.erase(player_id)
	_set_speaking(player_id, false)


func find_places() -> Dictionary[int, Vector3]:
	var places: Dictionary[int, Vector3] = {}
	for player_id: int in _places:
		places[player_id] = _places[player_id].global_position
	return places


func _on_received(player_id: int, packet: PackedByteArray) -> void:
	# In the match, a voice without a place does not sound: the player is not there yet.
	var has_place: bool = _places.is_empty() or _places.has(player_id)
	if not has_place and not _link.is_spectator(player_id):
		return
	if _link.volumes.is_silenced(player_id):
		return
	var sound: PackedByteArray = _device.decode(packet)
	if not sound.is_empty():
		_learn(player_id, sound)
		_find_speaker(player_id).play(sound)


## Who was already imitating it, or itself, can do it better from now on.
func _learn(player_id: int, sound: PackedByteArray) -> void:
	var profile: VoiceProfile = _link.profile_of(player_id)
	var was_known: bool = profile.is_known()
	profile.listen(sound)
	if was_known or not profile.is_known():
		return
	for imitator: int in _imitated:
		if player_id in [imitator, _imitated[imitator]]:
			imitate(imitator, _imitated[imitator])


func _find_speaker(player_id: int) -> VoiceSpeaker:
	if _speakers.has(player_id):
		return _speakers[player_id]
	var speaker: VoiceSpeaker
	if _places.has(player_id):
		speaker = VoiceSpeaker.create(GameConfig.balance)
		_places[player_id].add_child(speaker)
	else:
		speaker = VoiceSpeaker.create()
		add_child(speaker)
	speaker.gain_db = _link.volumes.gain_db(player_id)
	_speakers[player_id] = speaker
	if _imitated.has(player_id):
		imitate(player_id, _imitated[player_id])
	return speaker


func _set_speaking(player_id: int, value: bool) -> void:
	if _speaking.get(player_id, false) != value:
		_speaking[player_id] = value
		EventBus.player_speaking_changed.emit(player_id, value)
