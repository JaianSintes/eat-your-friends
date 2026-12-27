extends Node3D
## Every character that has a model, raw and after each rescue, standing, walking and sprinting: to
## see how they look and to approve them. The left and right arrows turn them.

const TURN_SPEED: float = 2.0
## Metres from one to the next, and from a character to the one below.
const SPACE: float = 1.05
const ROW: float = 1.25
## A bit to the side, as they are seen in the game.
const ANGLE: float = PI + 0.4
const MOVES: Array[StringName] = [CharacterLook.IDLE, CharacterLook.WALK, CharacterLook.SPRINT]

var _models: Array[Node3D] = []


func _ready() -> void:
	var row: int = 0
	for id: StringName in GameConfig.CHARACTERS:
		var data: CharacterData = GameConfig.characters[id]
		if data.model == null:
			continue
		var rescues: int = 1 if data.half_cooked_model == null else 2
		for column: int in MOVES.size() * (rescues + 1):
			var look: CharacterLook = CharacterLook.new()
			add_child(look)
			look.start(data)
			for _rescue: int in floori(float(column) / MOVES.size()):
				look.set_cooked()
			look.set_process(false)
			look.play(MOVES[column % MOVES.size()])
			look.position = Vector3((column - MOVES.size() - 1) * SPACE, -row * ROW, 0.0)
			look.rotation.y = ANGLE
			_models.append(look)
		row += 1


func _process(delta: float) -> void:
	var turn: float = Input.get_axis(&"ui_left", &"ui_right") * TURN_SPEED * delta
	for model: Node3D in _models:
		model.rotate_y(turn)
