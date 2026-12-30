extends Node
## Plays the music, and the sounds that do not come from any place (TECH_SPEC §4). The ones that
## do are PlacedSound, and the voice has its own way.

## Layers of the music (GDD §11.1), that sound at the same time.
enum Layer { BASE, TENSION, HUNGER }

const MUSIC: StringName = &"Music"
const SOUNDS: StringName = &"SFX"
const INTERFACE: StringName = &"UI"
const LIBRARY: SoundLibrary = preload(SoundLibrary.PATH)
## Group of the buttons that go back or say no.
const CANCEL_BUTTONS: StringName = &"cancel_buttons"
## Low: the voices and the steps matter more.
const LAYER_DB: Dictionary[Layer, float] = {
	Layer.BASE: -14.0,
	Layer.TENSION: -8.0,
	Layer.HUNGER: -12.0,
}
## Seconds of a layer to come in or to go away.
const FADE_TIME: float = 1.0

## From 0 to 1: how loud the tension has to be, and the hunger.
var tension: float = 0.0
var hunger: float = 0.0
## Who listens here hears nothing that comes from a place, except itself: the chef, with the alarm
## of a fire (GDD §7.7).
var is_deaf: bool = false

var _layers: AudioStreamSynchronized
var _music: AudioStreamPlayer = AudioStreamPlayer.new()
## How much of each layer sounds now.
var _heard: Dictionary[Layer, float] = {}


func _ready() -> void:
	_music.bus = MUSIC
	add_child(_music)
	set_process(false)
	get_tree().node_added.connect(_on_node_added)
	EventBus.error_reported.connect(_on_error_reported.unbind(1))


func _process(delta: float) -> void:
	_follow(Layer.TENSION, tension, delta)
	_follow(Layer.HUNGER, hunger, delta)


func start_music() -> void:
	tension = 0.0
	hunger = 0.0
	if _layers == null:
		_layers = MusicSketch.create(LIBRARY.music)
		_music.stream = _layers
	_set_heard(Layer.BASE, 1.0)
	_set_heard(Layer.TENSION, 0.0)
	_set_heard(Layer.HUNGER, 0.0)
	_music.play()
	set_process(true)


func stop_music() -> void:
	_music.stop()
	set_process(false)


func is_music_on() -> bool:
	return _music.playing


## From 0 to 1.
func heard(layer: Layer) -> float:
	return _heard.get(layer, 0.0)


## Everybody hears it the same, wherever they are. With `seconds`, it ends then: for the ones that
## repeat. Who asks can stop it before. Null, and nothing sounds, if there is no sound for it.
func play(stream: AudioStream, seconds: float = 0.0, bus: StringName = SOUNDS) -> AudioStreamPlayer:
	if stream == null:
		return null
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	if seconds > 0.0:
		get_tree().create_timer(seconds).timeout.connect(player.queue_free)
	return player


## The sounds that have not ended.
func playing() -> Array[AudioStreamPlayer]:
	var found: Array[AudioStreamPlayer] = []
	for child: Node in get_children():
		if child != _music and not child.is_queued_for_deletion():
			found.append(child as AudioStreamPlayer)
	return found


func stop_sounds() -> void:
	for player: AudioStreamPlayer in playing():
		player.queue_free()


## All the buttons sound, without anybody having to remember it.
func _on_node_added(node: Node) -> void:
	var button: BaseButton = node as BaseButton
	if button == null or button.mouse_entered.is_connected(_on_hover.bind(button)):
		return
	button.mouse_entered.connect(_on_hover.bind(button))
	button.pressed.connect(_on_pressed.bind(button))


func _on_hover(button: BaseButton) -> void:
	if not button.disabled:
		play(LIBRARY.find(SoundLibrary.UI_HOVER), 0.0, INTERFACE)


func _on_pressed(button: BaseButton) -> void:
	var is_no: bool = button.is_in_group(CANCEL_BUTTONS)
	var id: StringName = SoundLibrary.UI_CANCEL if is_no else SoundLibrary.UI_ACCEPT
	play(LIBRARY.find(id), 0.0, INTERFACE)


func _on_error_reported() -> void:
	play(LIBRARY.find(SoundLibrary.UI_ERROR), 0.0, INTERFACE)


func _follow(layer: Layer, wanted: float, delta: float) -> void:
	if heard(layer) != wanted:
		_set_heard(layer, move_toward(heard(layer), wanted, delta / FADE_TIME))


func _set_heard(layer: Layer, amount: float) -> void:
	_heard[layer] = amount
	var db: float = Attenuation.SILENCE_DB
	if amount > 0.0:
		db = LAYER_DB[layer] + linear_to_db(amount)
	_layers.set_sync_stream_volume(layer, db)
