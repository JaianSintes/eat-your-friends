class_name Skewer
extends Node3D
## What is seen of a skewer, with the pieces that somebody has put on it (GDD §7.9). It is the look
## of its object: MissionLink says what it has.

const ID: StringName = &"skewer"
const ROUGHNESS: float = 0.8

## The objects that it has, from its point.
var pieces: Array[StringName] = []

@onready var _places: Array[Node] = $Pieces.get_children()


func _ready() -> void:
	clear()


## The one of that object, or null.
static func of(item: Item) -> Skewer:
	if item == null:
		return null
	var found: Array[Node] = item.find_children("*", "Skewer", true, false)
	return null if found.is_empty() else found[0]


static func clear_all(board: ItemBoard) -> void:
	for item: Item in board.items():
		if item.id == ID:
			of(item).clear()


func clear() -> void:
	pieces.clear()
	for place: MeshInstance3D in _places:
		place.hide()


## Of the colour of that object.
func pierce(piece: StringName) -> void:
	if pieces.size() >= _places.size():
		return
	var place: MeshInstance3D = _places[pieces.size()]
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = GameConfig.items[piece].colour
	material.roughness = ROUGHNESS
	place.set_surface_override_material(0, material)
	# In the own hand ItemLook gives it another one.
	var in_front: BaseMaterial3D = place.material_override as BaseMaterial3D
	if in_front != null:
		in_front.albedo_color = material.albedo_color
	place.show()
	pieces.append(piece)


## Which of those it still does not have.
func missing(asked: Array[StringName]) -> Array[StringName]:
	return asked.filter(func(piece: StringName) -> bool: return not pieces.has(piece))
