extends Node3D
## The ingredients, raw and after each rescue, standing, walking and sprinting, and the chef at
## their left, standing and walking: to see how they look and to approve them. The left and right
## arrows turn them.

const TURN_SPEED: float = 2.0
## Metres from one to the next, and from a character to the one below.
const SPACE: float = 1.05
const ROW: float = 1.25
## A bit to the side, as they are seen in the game.
const ANGLE: float = PI + 0.4
## Where the chef stands and walks. It is almost as high as two rows.
const CHEF_PLACES: Dictionary[StringName, Vector3] = {
	CharacterLook.IDLE: Vector3(-5.8, -1.25, 0.0),
	CharacterLook.WALK: Vector3(-5.8, -3.75, 0.0),
}
const MOVES: Array[StringName] = [CharacterLook.IDLE, CharacterLook.WALK, CharacterLook.SPRINT]

var _models: Array[Node3D] = []


func _ready() -> void:
	var row: int = 0
	for move: StringName in CHEF_PLACES:
		_add(GameConfig.characters[GameConfig.CHEF], CHEF_PLACES[move]).play(move)
	for id: StringName in GameConfig.CHARACTERS.slice(1):
		var data: CharacterData = GameConfig.characters[id]
		var rescues: int = 1 if data.half_cooked_model == null else 2
		for column: int in MOVES.size() * (rescues + 1):
			var place: Vector3 = Vector3((column - MOVES.size() - 1) * SPACE, -row * ROW, 0.0)
			var look: CharacterLook = _add(data, place)
			for _rescue: int in floori(float(column) / MOVES.size()):
				look.set_cooked()
			look.play(MOVES[column % MOVES.size()])
		row += 1


func _add(data: CharacterData, place: Vector3) -> CharacterLook:
	var look: CharacterLook = CharacterLook.new()
	add_child(look)
	look.start(data)
	look.set_process(false)
	look.position = place
	look.rotation.y = ANGLE
	_models.append(look)
	return look


func _process(delta: float) -> void:
	var turn: float = Input.get_axis(&"ui_left", &"ui_right") * TURN_SPEED * delta
	for model: Node3D in _models:
		model.rotate_y(turn)
