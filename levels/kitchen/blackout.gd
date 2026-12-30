class_name Blackout
extends Node
## Leaves the level without its light, and gives it back (GDD §7.8). The light of the level is
## calculated beforehand: it is taken off whole, with every lamp, and only a dim red one is left.

const GROUP: StringName = &"blackout"

@export var lightmap: LightmapGI
@export var world: WorldEnvironment
## With the light that is left.
@export var dark: Environment

## Null while there is light.
var _light: LightmapGIData
var _environment: Environment
var _lamps: Array[Light3D] = []


## Null if the level has none.
static func find(tree: SceneTree) -> Blackout:
	return tree.get_first_node_in_group(GROUP) as Blackout


func start() -> void:
	if _light != null:
		return
	_light = lightmap.light_data
	_environment = world.environment
	lightmap.light_data = null
	world.environment = dark
	for lamp: Light3D in owner.find_children("*", "Light3D"):
		if lamp.visible:
			lamp.hide()
			_lamps.append(lamp)


func stop() -> void:
	if _light == null:
		return
	lightmap.light_data = _light
	world.environment = _environment
	_light = null
	for lamp: Light3D in _lamps:
		if is_instance_valid(lamp):
			lamp.show()
	_lamps.clear()
