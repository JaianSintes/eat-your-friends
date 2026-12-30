class_name Hatch
extends Node3D
## The trapdoor that the ingredients can escape through (GDD §7.3). It is only drawn on the floor:
## nobody falls, and who steps on it while it is open has escaped.

const PLACES: StringName = &"hatch_place"
const SCENE: String = "res://gameplay/exit/hatch.tscn"
## Radians of the open lid.
const OPEN: float = 1.9

var is_open: bool = false
## The Vision of the player of this machine shows it now.
var is_spotted: bool = false

var _highlight: Highlight = Highlight.new()
var _is_marked: bool = false

@onready var interactable: Interactable = $Interactable
@onready var _look: Node3D = $Look
@onready var _lid: Node3D = $Look/Lid
@onready var _crossing: Area3D = $Crossing


func _ready() -> void:
	_look.hide()


func open() -> void:
	is_open = true
	_lid.rotation.x = OPEN


func close() -> void:
	is_open = false
	_lid.rotation.x = 0.0


## Who has the map, or the Vision on it, also sees it through the walls.
func show_to_eyes(is_seen: bool, is_marked: bool) -> void:
	_look.visible = is_seen
	if is_marked == _is_marked:
		return
	_is_marked = is_marked
	if is_marked:
		_highlight.show_on(_look)
	else:
		_highlight.clear()


func find_crossing() -> Array[PlayerBase]:
	var found: Array[PlayerBase] = []
	for body: Node3D in _crossing.get_overlapping_bodies():
		if body is PlayerBase:
			found.append(body as PlayerBase)
	return found
