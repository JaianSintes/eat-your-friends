class_name HideoutInside
extends Node3D
## What sees who hides in a closed piece of furniture: the dark, and the room through a slit. The
## furniture cannot be seen from inside, because its faces look outwards. It only exists in the
## machine of who sees it.

const COLOUR: Color = Color(0.035, 0.025, 0.02)
const THICKNESS: float = 0.02
## Metres of the slit under the eyes, and over them.
const UNDER: float = 0.05
const OVER: float = 0.04


## The origin is in the middle of the base of the front, as in the furniture, and `eyes`, the
## metres from there up to the eyes.
func _init(size: Vector3, eyes: float) -> void:
	var middle: Vector3 = Vector3(0.0, size.y, -size.z) * 0.5
	for way: float in [-0.5, 0.5]:
		_add_wall(Vector3(THICKNESS, size.y, size.z), middle + Vector3.RIGHT * way * size.x)
		_add_wall(Vector3(size.x, THICKNESS, size.z), middle + Vector3.UP * way * size.y)
	_add_wall(Vector3(size.x, size.y, THICKNESS), middle + Vector3.FORWARD * size.z * 0.5)
	var bottom: float = clampf(eyes - UNDER, 0.0, size.y)
	var top: float = clampf(eyes + OVER, 0.0, size.y)
	_add_wall(Vector3(size.x, bottom, THICKNESS), Vector3.UP * bottom * 0.5)
	_add_wall(Vector3(size.x, size.y - top, THICKNESS), Vector3.UP * (size.y + top) * 0.5)


func _add_wall(size: Vector3, place: Vector3) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = COLOUR
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	var wall: MeshInstance3D = MeshInstance3D.new()
	wall.mesh = mesh
	wall.position = place
	wall.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wall)
