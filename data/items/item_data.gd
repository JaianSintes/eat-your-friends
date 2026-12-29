class_name ItemData
extends Resource
## One of the objects that the players can carry (GDD, Annex A.6). Its identifier is the name of
## its file.

## Its look until it has a model of its own.
enum Form { BALL, BOX, BOTTLE, DISC }

const NAME_KEY: String = "ITEM_%s"

@export var is_for_ingredients: bool = true
@export var is_for_chef: bool = true
## Metal and crockery: it is heard from farther when it falls.
@export var is_loud: bool = false

@export_group("Look")
## Null while it only has a provisional look.
@export var model: PackedScene
@export var form: Form = Form.BOX
@export var size: Vector3 = Vector3.ONE * 0.2
@export var colour: Color = Color.WHITE


func find_problems() -> PackedStringArray:
	var problems: PackedStringArray = []
	if not is_for_ingredients and not is_for_chef:
		problems.append("nobody can carry it")
	if size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
		problems.append("size must be greater than 0")
	return problems


func is_for(is_the_chef: bool) -> bool:
	return is_for_chef if is_the_chef else is_for_ingredients


static func name_key_of(id: StringName) -> String:
	return NAME_KEY % String(id).to_upper()
