class_name SmokeView
extends Node
## What the smoke of a fire does to who looks from here (GDD §7.7): the chef sees only a few metres
## and, with the alarm, hears nothing else. The ingredients hardly notice it. It is a fog in the
## camera of now, so it depends on where that one is.

const COLOUR: Color = Color(0.46, 0.44, 0.42)
const KITCHEN: StringName = &"main_kitchen"
const OUTSIDE: StringName = &"loading_bay"
## Seconds that it takes to cover everything, or to go away.
const FADE: float = 2.5
## Part of what is seen that is clear, in front of who looks.
const CLEAR: float = 0.12

var _fire: FireLink
## Gives the body through whose eyes this machine sees, or null.
var _find_viewer: Callable
var _zones: Array[LevelZone] = []
var _environment: Environment
var _camera: Camera3D
var _amount: float = 0.0
var _is_inside: bool = false


func _ready() -> void:
	set_process(false)


func _exit_tree() -> void:
	stop()


func _process(delta: float) -> void:
	var viewer: PlayerBase = _find_viewer.call()
	var camera: Camera3D = get_viewport().get_camera_3d()
	AudioManager.is_deaf = viewer is Chef and _fire.is_alarm_on()
	if camera == null or viewer == null:
		return
	_is_inside = _is_smoky(camera.global_position) and not _is_fireproof(viewer)
	_amount = move_toward(_amount, 1.0 if _is_inside else 0.0, delta / FADE)
	if camera != _camera or is_zero_approx(_amount):
		_clear()
	if _amount > 0.0:
		_cover(camera, viewer is Chef)


func watch(fire: FireLink, find_viewer: Callable) -> void:
	_fire = fire
	_find_viewer = find_viewer
	_zones.assign(get_tree().get_nodes_in_group(LevelZone.GROUP))
	_renew()
	EventBus.power_changed.connect(_renew.unbind(3))
	set_process(true)


## The light of the level can have changed.
func _renew() -> void:
	_clear()
	_environment = get_viewport().find_world_3d().environment.duplicate()
	_environment.fog_enabled = true
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_environment.fog_light_color = COLOUR
	_environment.fog_sun_scatter = 0.0


## The match is over.
func stop() -> void:
	set_process(false)
	AudioManager.is_deaf = false
	_clear()


## Its dish: the smoke does nothing to it, but the alarm does.
func _is_fireproof(viewer: PlayerBase) -> bool:
	return viewer is Chef and (viewer as Chef).perks.has(ChefPerks.FIREPROOF)


## Between two zones, as in a door, it is as it was.
func _is_smoky(place: Vector3) -> bool:
	var stage: StringName = _fire.stage()
	if stage != FireRules.SMOKE and stage != FireRules.ALARM:
		return false
	for zone: LevelZone in _zones:
		if zone.has_point(place):
			return zone.id == KITCHEN if stage == FireRules.SMOKE else zone.id != OUTSIDE
	return _is_inside


func _cover(camera: Camera3D, is_chef: bool) -> void:
	_camera = camera
	_camera.environment = _environment
	var balance: BalanceConfig = GameConfig.balance
	var distance: float = (
		balance.smoke_view_distance if is_chef else balance.smoke_view_distance_ingredients
	)
	_environment.fog_depth_begin = distance * CLEAR
	_environment.fog_depth_end = distance
	_environment.fog_density = _amount


func _clear() -> void:
	if is_instance_valid(_camera):
		_camera.environment = null
	_camera = null
