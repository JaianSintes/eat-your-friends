class_name Trap
extends Node3D
## What is seen of a trap (GDD §7.6), and what frees who is in it. It is the look of its object:
## to carry it and to leave it are the same as with any other one. TrapLink says how it is.

enum Status { CLOSED, ARMED, HOLDING }

const NOBODY: int = 0
const ID: String = "trap_%d"
## Degrees of its bar, over the bait or behind.
const SHUT: float = 0.0
const OPEN: float = 165.0
## Seconds that the bar takes to jump.
const SNAP: float = 0.07

var status: Status = Status.CLOSED
## Who is in it, or NOBODY.
var victim: int = NOBODY

## An ingredient holds its key on it.
@onready var help: Interactable = $Help
@onready var _bar: Node3D = $Bar


func _ready() -> void:
	help.hold_time = GameConfig.balance.trap_rescue_hold
	close()


## The one of that object, or null.
static func of(item: Item) -> Trap:
	var found: Array[Node] = item.find_children("*", "Trap", true, false)
	return null if found.is_empty() else found[0]


## Ready for somebody to step on it. The ingredients hardly see it.
func arm(is_faint: bool) -> void:
	_change_to(Status.ARMED, NOBODY)
	_bar.rotation_degrees.x = OPEN
	if is_faint:
		_fade(GameConfig.balance.trap_visibility)


## It goes off, with that player in it, or with nobody.
func snap(player_id: int) -> void:
	_change_to(Status.CLOSED if player_id == NOBODY else Status.HOLDING, player_id)
	create_tween().tween_property(_bar, ^"rotation_degrees:x", SHUT, SNAP)


## Somebody has taken it, or nobody is in it any more.
func close() -> void:
	_change_to(Status.CLOSED, NOBODY)
	_bar.rotation_degrees.x = SHUT


func _change_to(new_status: Status, player_id: int) -> void:
	status = new_status
	victim = player_id
	help.collision_layer = CollisionLayers.INTERACTABLES if status == Status.HOLDING else 0
	for mesh: MeshInstance3D in _meshes():
		# The other material is of ItemLook, that has it in the hand.
		mesh.set_surface_override_material(0, null)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _fade(alpha: float) -> void:
	for mesh: MeshInstance3D in _meshes():
		var usual: StandardMaterial3D = mesh.mesh.surface_get_material(0)
		var faint: StandardMaterial3D = usual.duplicate()
		faint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		faint.albedo_color.a = alpha
		mesh.set_surface_override_material(0, faint)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _meshes() -> Array[Node]:
	return find_children("*", "MeshInstance3D", true, false)
