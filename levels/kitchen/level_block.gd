@tool
class_name LevelBlock
extends StaticBody3D
## Piece of the kitchen: what is seen and what stops the players have the same size.
##
## Its origin is in the centre of the base. `collision_layer` says whether it is a wall or a
## piece of furniture: walls also stop the grab, the smell and the voice (TECH_SPEC §10).

@export var size: Vector3 = Vector3.ONE:
	set(value):
		size = value
		_resize()
## Of the box, if there are no models.
@export var material: Material:
	set(value):
		material = value
		_mesh.material = value
## Side by side along the box, from its left when somebody looks at its front, which is +Z. Each
## one fills a box of one metre with the origin in the centre of its base.
@export var models: Array[PackedScene] = []:
	set(value):
		models = value
		_place_models()
## Quarters of a turn of the front, to the left.
@export_range(0, 3) var quarters: int = 0:
	set(value):
		quarters = value
		_place_models()

var _shape: BoxShape3D = BoxShape3D.new()
var _mesh: BoxMesh = BoxMesh.new()
var _collision: CollisionShape3D = CollisionShape3D.new()
var _visual: MeshInstance3D = MeshInstance3D.new()
var _pieces: Node3D = Node3D.new()


func _init() -> void:
	_collision.shape = _shape
	_visual.mesh = _mesh
	# For the light, which is calculated beforehand and finds each mesh by its path.
	_mesh.add_uv2 = true
	_visual.name = "Box"
	_pieces.name = "Pieces"
	# Internal: they are not saved in the scene.
	for part: Node3D in [_collision, _visual, _pieces] as Array[Node3D]:
		add_child(part, false, Node.INTERNAL_MODE_FRONT)
	_resize()


func _resize() -> void:
	_shape.size = size
	_mesh.size = size
	_collision.position.y = size.y * 0.5
	_visual.position.y = size.y * 0.5
	_place_models()


func _place_models() -> void:
	for piece: Node in _pieces.get_children():
		piece.free()
	_visual.visible = models.is_empty()
	_pieces.rotation.y = quarters * PI * 0.5
	var room: Vector3 = size if quarters % 2 == 0 else Vector3(size.z, size.y, size.x)
	var width: float = room.x / maxi(models.size(), 1)
	for index: int in models.size():
		if models[index] == null:
			continue
		var piece: Node3D = models[index].instantiate()
		piece.name = "Piece%d" % index
		piece.scale = Vector3(width, room.y, room.z)
		piece.position.x = (index + 0.5) * width - room.x * 0.5
		_pieces.add_child(piece)
