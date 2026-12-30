class_name VoiceBooth
extends Control
## Development: to hear how the voice of the disguised chef resembles the ones that it imitates.
## It reads the recordings of a folder: chef.wav and one of each ingredient, with any name. With
## --voice-save it plays each imitation by itself, writes it next to them and closes.
##
##     godot --path . res://levels/dev/voice_booth.tscn -- [--voices=<folder>] [--voice-save]

const FOLDER: String = "res://builds/voices"
const FOLDER_ARGUMENT: String = "--voices="
const SAVE_ARGUMENT: String = "--voice-save"
const CHEF: String = "chef"
const SUFFIX: String = "_imitated"
## Seconds of sound in each packet, as in a match.
const PACKET: float = 0.05
## Seconds after the end, for what is left in the effects.
const TAIL: float = 0.5

var _folder: String = ProjectSettings.globalize_path(FOLDER)
var _voices: Dictionary[String, PackedByteArray] = {}
var _profiles: Dictionary[String, VoiceProfile] = {}
## With a place, as in a match: only those can imitate.
var _speaker: VoiceSpeaker
## What is sounding, and the bytes of it already said.
var _sound: PackedByteArray = []
var _said: int = 0

@onready var _rows: VBoxContainer = %Rows
@onready var _note: Label = %Note


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(FOLDER_ARGUMENT):
			_folder = argument.trim_prefix(FOLDER_ARGUMENT)
	for file: String in DirAccess.get_files_at(_folder):
		if file.get_extension() == "wav" and not file.get_basename().ends_with(SUFFIX):
			_load(file.get_basename())
	add_child(Camera3D.new())
	# Not before: when the scene is created, the configuration is not loaded yet.
	_speaker = VoiceSpeaker.create(GameConfig.balance)
	add_child(_speaker)
	_note.visible = not _voices.has(CHEF) or _voices.size() < 2
	_note.text = tr("UI_BOOTH_EMPTY") % _folder
	if _note.visible:
		return
	for id: String in _voices:
		_add_row(id)
	if OS.get_cmdline_user_args().has(SAVE_ARGUMENT):
		await _save_all()
		get_tree().quit()


func _process(_delta: float) -> void:
	while _said < _sound.size() and _speaker.waiting() < VoiceSpeaker.DELAY + PACKET:
		var end: int = mini(_said + roundi(PACKET * VoiceDevice.SAMPLE_RATE) * 2, _sound.size())
		_speaker.play(_sound.slice(_said, end))
		_said = end


func _load(id: String) -> void:
	var stream: AudioStreamWAV = AudioStreamWAV.load_from_file(
		_folder.path_join(id + ".wav"), {"force/8_bit": false, "compress/mode": 0}
	)
	if stream == null or stream.format != AudioStreamWAV.FORMAT_16_BITS:
		return
	_voices[id] = _to_voice(stream)
	_profiles[id] = _describe(id, _voices[id])


func _add_row(id: String) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var title: Label = Label.new()
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title.custom_minimum_size.x = 400.0
	title.text = id
	row.add_child(title)
	row.add_child(_button("UI_BOOTH_LISTEN", _say.bind(id, "")))
	if id != CHEF:
		row.add_child(_button("UI_BOOTH_IMITATE", _say.bind(CHEF, id)))
	_rows.add_child(row)


func _button(text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.pressed.connect(action)
	return button


## As itself if there is nobody to imitate.
func _say(id: String, imitated: String) -> void:
	_speaker.be_itself()
	if not imitated.is_empty():
		_speaker.imitate(_profiles[id], _profiles[imitated], GameConfig.voice_filter)
	_sound = _voices[id]
	_said = 0


func _save_all() -> void:
	for id: String in _voices:
		if id == CHEF:
			continue
		_say(CHEF, id)
		var recorder: AudioEffectRecord = AudioEffectRecord.new()
		var bus: int = AudioServer.get_bus_index(_speaker.bus_name())
		AudioServer.add_bus_effect(bus, recorder)
		recorder.set_recording_active(true)
		while _said < _sound.size() or _speaker.is_sounding():
			await get_tree().process_frame
		await get_tree().create_timer(TAIL).timeout
		recorder.set_recording_active(false)
		var result: AudioStreamWAV = recorder.get_recording()
		AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
		var error: Error = result.save_to_wav(_folder.path_join(id + SUFFIX + ".wav"))
		if error != OK:
			push_error("[booth] %s cannot be written: %s" % [id, error_string(error)])
		_describe(id + SUFFIX, _to_voice(result))


func _describe(id: String, sound: PackedByteArray) -> VoiceProfile:
	var profile: VoiceProfile = VoiceProfile.new()
	profile.listen(sound)
	var bands: PackedFloat64Array = profile.bands()
	print(
		(
			"[booth] %s: %.0f Hz, bands %.1f %.1f %.1f dB"
			% [id, profile.pitch(), bands[0], bands[1], bands[2]]
		)
	)
	return profile


## One channel, at the rate of the voices of a match.
static func _to_voice(stream: AudioStreamWAV) -> PackedByteArray:
	var channels: int = 2 if stream.stereo else 1
	var data: PackedByteArray = stream.data
	var count: int = floori(data.size() / (2.0 * channels))
	var pace: float = float(stream.mix_rate) / VoiceDevice.SAMPLE_RATE
	var sound: PackedByteArray = []
	sound.resize(floori((count - 1) / pace) * 2)
	for index: int in sound.size() >> 1:
		var place: float = index * pace
		var first: int = floori(place)
		var before: int = data.decode_s16(first * 2 * channels)
		var after: int = data.decode_s16((first + 1) * 2 * channels)
		sound.encode_s16(index * 2, roundi(lerpf(before, after, place - first)))
	return sound
