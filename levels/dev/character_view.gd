extends Node3D
## Every ingredient that has a model, raw and cooked, standing, walking and sprinting, and the chef
## at their left: to see how they look and to approve them. The left and right arrows turn them.

const TURN_SPEED: float = 2.0
## Metres from one to the next, and from a character to the one below.
const SPACE: float = 1.05
const ROW: float = 1.25
## A bit to the side, as they are seen in the game.
const ANGLE: float = PI + 0.4
## Where the chef stands, with its feet as low as the last row.
const CHEF_PLACE: Vector3 = Vector3(-4.1, -1.25, 0.0)
const MOVES: Array[StringName] = [LookMoves.IDLE, LookMoves.WALK, LookMoves.SPRINT]

var _models: Array[Node3D] = []


func _ready() -> void:
	var row: int = 0
	_add(GameConfig.characters[GameConfig.CHEF], CHEF_PLACE)
	for id: StringName in GameConfig.CHARACTERS.slice(1):
		var data: CharacterData = GameConfig.characters[id]
		if data.model == null:
			continue
		for column: int in MOVES.size() * 2:
			var is_cooked: bool = column >= MOVES.size()
			var place: Vector3 = Vector3((column - MOVES.size() + 0.5) * SPACE, -row * ROW, 0.0)
			var look: CharacterLook = _add(data, place)
			if is_cooked:
				look.set_cooked()
			look.play(MOVES[column % MOVES.size()])
		row += 1


func _add(data: CharacterData, place: Vector3) -> CharacterLook:
	var look: CharacterLook = CharacterLook.new()
	add_child(look)
	look.start(data)
	look.set_process(false)
	look.play(LookMoves.IDLE)
	look.position = place
	look.rotation.y = ANGLE
	_models.append(look)
	return look


func _process(delta: float) -> void:
	var turn: float = Input.get_axis(&"ui_left", &"ui_right") * TURN_SPEED * delta
	for model: Node3D in _models:
		model.rotate_y(turn)
