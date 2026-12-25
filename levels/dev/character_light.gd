extends Node3D
## A character under a light from six places, near a wall, to see its shadows: none of its own
## body on its face, a whole one on the floor and on the wall and, in the last view, the one of
## a pole on it. For `tools/capture.py`.

## Of the light, from the feet. The character looks to -Z.
const LIGHTS: Array[Vector3] = [
	Vector3(0.0, 2.6, -1.2),
	Vector3(0.0, 2.8, 0.0),
	Vector3(1.5, 2.2, -1.0),
	Vector3(0.0, 1.2, -2.5),
	Vector3(-2.0, 2.0, 0.3),
	Vector3(0.0, 2.6, -1.2),
]
const COLUMNS: int = 3
## Metres between two of them: the light of one does not reach the next.
const SPACE: float = 12.0
const LIGHT_RANGE: float = 6.0
const LIGHT_ENERGY: float = 2.5
const VIEW_SIZE: Vector2i = Vector2i(640, 540)
const EYE: Vector3 = Vector3(-0.8, 1.2, -2.3)
const LOOK_AT: Vector3 = Vector3(0.0, 0.45, 0.0)
const FIELD_OF_VIEW: float = 45.0

@export var character: StringName = &"mushroom"


func _ready() -> void:
	for index: int in LIGHTS.size():
		var place: Vector2i = Vector2i(index % COLUMNS, floori(index / float(COLUMNS)))
		var cell: Node3D = Node3D.new()
		cell.position = Vector3(place.x, 0.0, place.y) * SPACE
		add_child(cell)
		_add_box(cell, Vector3(0.0, -0.05, 0.0), Vector3(5.0, 0.1, 5.0))
		_add_box(cell, Vector3(0.0, 1.25, 1.0), Vector3(5.0, 2.5, 0.1))
		if index == LIGHTS.size() - 1:
			_add_box(cell, Vector3(0.0, 1.4, -0.8), Vector3(0.12, 1.4, 0.12))
		_add_character(cell)
		_add_light(cell, LIGHTS[index])
		_add_view(cell, place)


func _add_character(cell: Node3D) -> void:
	var look: CharacterLook = CharacterLook.new()
	cell.add_child(look)
	look.start(GameConfig.characters[character])
	look.set_process(false)
	look.play(CharacterLook.IDLE)


func _add_light(cell: Node3D, at: Vector3) -> void:
	var light: OmniLight3D = OmniLight3D.new()
	light.shadow_enabled = true
	light.light_energy = LIGHT_ENERGY
	light.omni_range = LIGHT_RANGE
	light.position = at
	cell.add_child(light)


func _add_view(cell: Node3D, place: Vector2i) -> void:
	var container: SubViewportContainer = SubViewportContainer.new()
	container.position = Vector2(place * VIEW_SIZE)
	add_child(container)
	var view: SubViewport = SubViewport.new()
	view.size = VIEW_SIZE
	container.add_child(view)
	var eye: Camera3D = Camera3D.new()
	eye.fov = FIELD_OF_VIEW
	view.add_child(eye)
	eye.look_at_from_position(cell.position + EYE, cell.position + LOOK_AT)


func _add_box(cell: Node3D, at: Vector3, size: Vector3) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var box: MeshInstance3D = MeshInstance3D.new()
	box.mesh = mesh
	box.position = at
	cell.add_child(box)
