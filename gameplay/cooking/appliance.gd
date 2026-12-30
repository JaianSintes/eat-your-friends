class_name Appliance
extends Node3D
## One of the appliances where the chef cooks (GDD §6.6). What the key does on it changes with what
## it has inside: the chef takes it out or eats it, and an ingredient throws it away.

const GROUP: StringName = &"appliance"
const COOKS: Color = Color(1.0, 0.55, 0.12)
const READY: Color = Color(0.3, 1.0, 0.35)
const OFF: Color = Color(0.12, 0.12, 0.14)
const NAME_KEY: String = "APPLIANCE_%s"

## The one that the recipes ask for.
@export var kind: StringName

var cooking: Cooking

@onready var interactable: Interactable = $Interactable
@onready var _light: MeshInstance3D = $Light
@onready var _pieces: Array[Node] = $Pieces.get_children()


## In the order of the level, which is the same in every machine.
static func find_all(tree: SceneTree) -> Array[Appliance]:
	var found: Array[Appliance] = []
	found.assign(tree.get_nodes_in_group(GROUP))
	return found


func _ready() -> void:
	add_to_group(GROUP)
	interactable.id = StringName("appliance_%s" % kind)


func start(recipes: Dictionary[StringName, RecipeData]) -> void:
	cooking = Cooking.new(recipes, kind)
	show_state()


func reached_place() -> Vector3:
	return interactable.global_position


func name_key() -> String:
	return NAME_KEY % String(kind).to_upper()


func show_state() -> void:
	var balance: BalanceConfig = GameConfig.balance
	var shown: Array[StringName] = cooking.contents
	for index: int in _pieces.size():
		var piece: MeshInstance3D = _pieces[index]
		piece.visible = index < shown.size()
		if piece.visible:
			Lamp.light_up(piece, GameConfig.items[shown[index]].colour)
	match cooking.status:
		Cooking.Status.EMPTY:
			interactable.roles = 0
			Lamp.light_up(_light, OFF)
		Cooking.Status.FILLING:
			_offer(Interactable.CHEF, "INTERACT_TAKE_OUT", balance.dish_trash_hold)
			Lamp.light_up(_light, OFF)
		Cooking.Status.COOKING:
			_offer(Interactable.INGREDIENT, "INTERACT_TRASH_DISH", balance.dish_trash_hold)
			Lamp.light_up(_light, COOKS)
		Cooking.Status.READY:
			_offer(Interactable.CHEF, "INTERACT_EAT_DISH", 0.0)
			Lamp.light_up(_light, READY)


func _offer(roles: int, prompt: String, seconds: float) -> void:
	interactable.roles = roles
	interactable.prompt = prompt
	interactable.hold_time = seconds
