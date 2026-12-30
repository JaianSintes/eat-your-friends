class_name ItemData
extends Resource
## One of the objects that the players can carry (GDD, Annex A.6). Its identifier is the name of
## its file.

## Its look until it has a model of its own.
enum Form { BALL, BOX, BOTTLE, DISC }

const NAME_KEY: String = "ITEM_%s"
## Used on who is in a post, it dresses them.
const DRESS: StringName = &"dress"
## Used by the chef, it stays on the floor in front of it, ready.
const TRAP: StringName = &"trap"
## Used on a stove, it leaves it ready to burn.
const OIL: StringName = &"oil"
## Used on a stove with oil, it lights it.
const BURN: StringName = &"burn"
## Used by the chef, it puts out a fire or knocks somebody down.
const EXTINGUISH: StringName = &"extinguish"
## Used with one of its pieces in another slot, it puts the piece on it.
const PIERCE: StringName = &"pierce"
## Used near the chef, it stuns it.
const ATTACK: StringName = &"attack"
## The prizes of the veteran: it is invisible, it stands one more capture, somebody slips out of
## the hands of the chef, or the chef is stunned for longer.
const FILM: StringName = &"film"
const PRESERVE: StringName = &"preserve"
const BUTTER: StringName = &"butter"
const HAM: StringName = &"ham"
## Used up, they do not appear again on their own.
const ONLY_ONCE: Array[StringName] = [DRESS, FILM, PRESERVE, BUTTER]

@export var is_for_ingredients: bool = true
@export var is_for_chef: bool = true
## What its key does with it in the hand, or empty.
@export var use: StringName = &""
## Metal and crockery: it is heard from farther when it falls.
@export var is_loud: bool = false
## Thrown, it breaks against whatever it hits.
@export var does_break: bool = false
## Thrown at the chef, it stuns it.
@export var does_stun: bool = false
## Thrown at somebody, what it leaves on their screen. Without alpha, nothing.
@export var stain: Color = Color.TRANSPARENT
## The yolk or the seeds of each splash, so that it looks like food (B4-D13).
@export var stain_core: Color = Color.WHITE
@export var stain_cores: int = 1

@export_group("Draw")
## How many there are in each match. 0 if the match does not draw it.
@export var copies: int = 0
## Identifiers of the zones where it can appear.
@export var zones: Array[StringName] = []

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
	if copies < 0 or (copies > 0 and zones.is_empty()):
		problems.append("copies need zones")
	return problems


func is_for(is_the_chef: bool) -> bool:
	return is_for_chef if is_the_chef else is_for_ingredients


## Used up, it appears somewhere else after a while. The condiments come out of their boxes, and
## there is only one of each prize.
func comes_back() -> bool:
	return use not in ONLY_ONCE


func does_stain() -> bool:
	return stain.a > 0.0


static func name_key_of(id: StringName) -> String:
	return NAME_KEY % String(id).to_upper()
