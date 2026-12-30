class_name Dizziness
extends Node3D
## The chef has been attacked (GDD §6.5): for a while some stars go round its head, and its whole
## body sways. Everybody sees it, and the chef too, through its own eyes.

const STARS: int = 5
## Points of a star, and metres from its middle to them and to the corners between them.
const POINTS: int = 5
const OUTER: float = 0.085
const INNER: float = 0.036
const COLOUR: Color = Color(1.0, 0.82, 0.2)
## Metres from the stars to the middle of the head, and over its eyes.
const RADIUS: float = 0.5
const RISE: float = 0.24
## Times that they go round in a second.
const TURNS: float = 0.8
## Degrees that the body goes to each side, and times in a second.
const SWAY: float = 5.0
const SWAYS: float = 1.0
## Seconds that it all takes to stop.
const FADE: float = 0.35

var is_active: bool = false

var _body: Chef
var _left: float = 0.0


func _ready() -> void:
	var star: ArrayMesh = _create_star()
	for index: int in STARS:
		var shown: MeshInstance3D = MeshInstance3D.new()
		shown.mesh = star
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.position = Vector3.BACK.rotated(Vector3.UP, TAU * index / STARS) * RADIUS
		add_child(shown)
	hide()
	set_process(false)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_stop()
		return
	var strength: float = minf(_left / FADE, 1.0)
	position.y = _body.head().position.y + RISE
	rotation.y += TAU * TURNS * delta
	scale = Vector3.ONE * strength
	# Its own camera goes with its head: it stays still for who does not want it to turn.
	var does_sway: bool = GameConfig.settings.does_view_roll or not _body.view.is_active()
	var sway: float = deg_to_rad(SWAY) * strength if does_sway else 0.0
	_body.visual.rotation.z = sin(_left * TAU * SWAYS) * sway


## If it was already dizzy, it starts again, but it never ends before.
func start(body: Chef, duration: float) -> void:
	_body = body
	_left = maxf(_left, duration)
	is_active = true
	show()
	set_process(true)


func _stop() -> void:
	is_active = false
	_body.visual.rotation.z = 0.0
	hide()
	set_process(false)


## Flat, and always seen from the front.
static func _create_star() -> ArrayMesh:
	var corners: PackedVector3Array = []
	for index: int in POINTS * 2:
		var length: float = OUTER if index % 2 == 0 else INNER
		corners.append(Vector3.UP.rotated(Vector3.FORWARD, PI * index / POINTS) * length)
	var vertices: PackedVector3Array = []
	for index: int in corners.size():
		vertices.append_array([Vector3.ZERO, corners[index], corners[(index + 1) % corners.size()]])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = COLOUR
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh
