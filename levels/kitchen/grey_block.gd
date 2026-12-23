@tool
class_name GreyBlock
extends StaticBody3D
## Box of the grey kitchen: what is seen and what stops the players have the same size.
## The final models replace it in M6.
##
## Its origin is in the centre of the base. `collision_layer` says whether it is a wall or a
## piece of furniture: walls also stop the grab, the smell and the voice (TECH_SPEC §10).

@export var size: Vector3 = Vector3.ONE:
	set(value):
		size = value
		_resize()
@export var material: Material:
	set(value):
		material = value
		_mesh.material = value

var _shape: BoxShape3D = BoxShape3D.new()
var _mesh: BoxMesh = BoxMesh.new()
var _collision: CollisionShape3D = CollisionShape3D.new()
var _visual: MeshInstance3D = MeshInstance3D.new()


func _init() -> void:
	_collision.shape = _shape
	_visual.mesh = _mesh
	# Internal: they are not saved in the scene.
	add_child(_collision, false, Node.INTERNAL_MODE_FRONT)
	add_child(_visual, false, Node.INTERNAL_MODE_FRONT)
	_resize()


func _resize() -> void:
	_shape.size = size
	_mesh.size = size
	_collision.position.y = size.y * 0.5
	_visual.position.y = size.y * 0.5
