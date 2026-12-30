class_name HatchLink
extends Node
## Service of the trapdoor (GDD §7.3): an ingredient opens it with its key, and it closes after a
## while. It is only seen by the chef, by who has the map in its hand and, while it is open, with
## the Vision. To open it is like using any other object, so it sends nothing: every machine does
## the same when it hears of the use.
##
## It lives with the session, like the other links.

const KEY: StringName = &"hatch_key"
const MAP: StringName = &"hatch_map"

var items: ItemLink
var uses: UseLink
var exit: ExitLink
## Null out of a match, or if the level has no place for it.
var hatch: Hatch

var _seed: int = 0
var _rules: ExitRules
## Gives the PlayerBase that this machine looks from.
var _find_eyes: Callable = func() -> PlayerBase: return null


func _ready() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_show()
	# Before it closes: who was on it in time has escaped.
	if multiplayer.is_server() and _rules.lets_out():
		exit.let_out(hatch.find_crossing())
	if _rules.advance(delta):
		hatch.close()


## A match starts to load: the host has drawn that number.
func prepare(random_seed: int) -> void:
	_seed = random_seed


## The objects are in the level, and InteractionLink has not begun.
func begin(level: Node, find_eyes: Callable) -> void:
	finish()
	hatch = DrawnPlace.put(Hatch.SCENE, Hatch.PLACES, level, _seed) as Hatch
	if hatch == null:
		return
	_find_eyes = find_eyes
	_rules = ExitRules.new(true)
	hatch.interactable.can_use = _can_open
	hatch.interactable.used.connect(_on_opened)
	set_physics_process(true)


func finish() -> void:
	hatch = null
	_rules = null
	set_physics_process(false)


func _show() -> void:
	var eyes: PlayerBase = _find_eyes.call()
	if eyes == null:
		return
	var is_marked: bool = hatch.is_spotted or _has_in_hand(eyes.player_id, MAP)
	hatch.show_to_eyes(is_marked or eyes is Chef, is_marked)


func _can_open(player_id: int) -> bool:
	return not hatch.is_open and _has_in_hand(player_id, KEY)


func _has_in_hand(player_id: int, id: StringName) -> bool:
	var pockets: Pockets = items.board.pockets_of(player_id)
	var item: Item = null if pockets == null else items.board.find(pockets.in_hand())
	return item != null and item.id == id


func _on_opened(player_id: int) -> void:
	_rules.open(GameConfig.balance.hatch_open_duration)
	hatch.open()
	if multiplayer.is_server():
		print("[exit] %d opens the trapdoor" % player_id)
		uses.spend(items.board.find_carried(player_id, KEY))
