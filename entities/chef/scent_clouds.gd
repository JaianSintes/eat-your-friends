class_name ScentClouds
extends MultiMeshInstance3D
## What the chef sees when it smells (GDD §5.3): a trail of soft clouds where the ingredients
## have been around it, also behind the furniture. The newest part is stronger. It does not
## follow them.

const SHADER: Shader = preload("res://assets/shaders/scent_cloud.gdshader")
const COLOR: Color = Color(1.0, 0.28, 0.08)
## Of the oldest cloud and of the newest one.
const WEAKEST: float = 0.08
const STRONGEST: float = 0.6
## Metres between two clouds, and size of the smallest and the biggest one.
const SPACING: float = 0.7
const SIZES: Vector2 = Vector2(1.4, 3.0)
## Metres that a cloud can be out of the trail: it is not a line.
const SCATTER: float = 0.5
## Metres over the floor.
const HEIGHT: float = 0.7
## Farther than this in one step, somebody has moved it: it has not walked there.
const LONGEST_STEP: float = 8.0
## Seconds that they take to vanish, at the end of their time.
const FADE: float = 0.8

## Of each cloud: without a screen, the MultiMesh does not keep them.
var places: PackedVector3Array = []
var strengths: PackedFloat64Array = []

var _material: ShaderMaterial = ShaderMaterial.new()
var _left: float = 0.0


func _ready() -> void:
	# The places are the ones of the level: they do not follow the chef.
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shader = SHADER
	var quad: QuadMesh = QuadMesh.new()
	quad.material = _material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	hide()
	set_process(false)


func _process(delta: float) -> void:
	_left -= delta
	_material.set_shader_parameter(&"strength", clampf(_left / FADE, 0.0, 1.0))
	if _left <= 0.0:
		hide()
		set_process(false)


## Each trail goes from its oldest place to its newest one.
func show_trails(trails: Array[PackedVector3Array], seconds: float) -> void:
	places.clear()
	strengths.clear()
	for trail: PackedVector3Array in trails:
		_add_clouds(trail)
	global_transform = Transform3D.IDENTITY
	multimesh.instance_count = places.size()
	for index: int in places.size():
		var size: float = lerpf(SIZES.x, SIZES.y, _chance(index))
		var shape: Basis = Basis.from_scale(Vector3.ONE * size)
		multimesh.set_instance_transform(index, Transform3D(shape, places[index]))
		multimesh.set_instance_color(index, Color(COLOR, strengths[index]))
	_left = seconds
	_material.set_shader_parameter(&"strength", 1.0)
	show()
	set_process(true)


## Along a smooth curve: between two places there is no corner.
func _add_clouds(trail: PackedVector3Array) -> void:
	for index: int in trail.size():
		if trail[index] == ScentTrail.GAP:
			continue
		var to: Vector3 = trail[index]
		var from: Vector3 = _place_at(trail, index - 1, to)
		var length: float = from.distance_to(to)
		var count: int = 1 if length > LONGEST_STEP else maxi(ceili(length / SPACING), 1)
		var before: Vector3 = _place_at(trail, index - 2, from)
		var after: Vector3 = _place_at(trail, index + 1, to)
		var share: float = _share_at(trail, index, length / count)
		for part: int in range(1, count + 1):
			var weight: float = float(part) / count
			var place: Vector3 = from.cubic_interpolate(to, before, after, weight)
			var turn: float = TAU * _chance(places.size() * 3)
			var away: Vector3 = Vector3(cos(turn), 0.4 * sin(turn * 2.0), sin(turn)) * SCATTER
			places.append(place + away + Vector3.UP * HEIGHT)
			var age: float = (index + weight) / trail.size()
			strengths.append(lerpf(WEAKEST, STRONGEST, minf(age, 1.0)) * share)


## Where it has stood still there are many clouds in the same place, and each one is weaker. The
## first place of a trail, or after a cut, comes from nowhere: what counts is where it goes on.
func _share_at(trail: PackedVector3Array, index: int, spacing: float) -> float:
	if _is_out(trail, index - 1):
		if _is_out(trail, index + 1):
			return 1.0
		spacing = trail[index].distance_to(trail[index + 1])
	return clampf(spacing / SPACING, 0.2, 1.0)


## The other one if the trail does not go on there.
func _place_at(trail: PackedVector3Array, index: int, other: Vector3) -> Vector3:
	return other if _is_out(trail, index) else trail[index]


func _is_out(trail: PackedVector3Array, index: int) -> bool:
	return index < 0 or index >= trail.size() or trail[index] == ScentTrail.GAP


## Always the same for each cloud: they do not change while they are seen.
func _chance(index: int) -> float:
	return fposmod(index * 0.618034, 1.0)
