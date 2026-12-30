class_name Stove
extends Marker3D
## One of the stoves where the ingredients can start a fire (GDD §7.7). The marker is on top of it.
## What is seen on it comes and goes with the match: the light of the level does not count it.

const GROUP: StringName = &"stove"
const FLAMES: PackedScene = preload("res://gameplay/fire/flames.tscn")
const OIL: Color = Color(0.85, 0.68, 0.16)
const OIL_RADIUS: float = 0.3
## Metres over its top where it is reached from.
const REACHED: float = 0.15
const SMOTHER: StringName = &"smother"
const PROMPT: String = "INTERACT_SMOTHER"
## Of the volume to put its fire out without the extinguisher: over whatever is on it.
const VOLUME: Vector3 = Vector3(0.95, 0.7, 0.95)

## The chef puts its fire out with its hands, if its dish lets it (GDD §6.6).
var smother: Interactable = Interactable.new()

var _oil: MeshInstance3D
var _flames: Flames


func _ready() -> void:
	smother.id = "smother_%s" % name
	smother.kind = SMOTHER
	smother.prompt = PROMPT
	smother.roles = Interactable.CHEF
	smother.hold_time = GameConfig.balance.fireproof_put_out_hold
	var volume: BoxShape3D = BoxShape3D.new()
	volume.size = VOLUME
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = volume
	shape.position.y = VOLUME.y * 0.5
	smother.add_child(shape)
	add_child(smother)
	let_smother(false)


## In the order of the level, which is the same in every machine.
static func find_all(tree: SceneTree) -> Array[Stove]:
	var stoves: Array[Stove] = []
	stoves.assign(tree.get_nodes_in_group(GROUP))
	return stoves


func reached_place() -> Vector3:
	return global_position + Vector3.UP * REACHED


## Without it, it is not in the way of what is on it.
func let_smother(can_be: bool) -> void:
	smother.collision_layer = CollisionLayers.INTERACTABLES if can_be else 0


func show_oil(has_oil: bool) -> void:
	if _oil == null and has_oil:
		_oil = _create_oil()
		add_child(_oil)
	if _oil != null:
		_oil.visible = has_oil


func show_fire(is_burning: bool) -> void:
	if is_burning and _flames == null:
		_flames = FLAMES.instantiate()
		add_child(_flames)
	elif not is_burning and _flames != null:
		_flames.queue_free()
		_flames = null


func _create_oil() -> MeshInstance3D:
	var puddle: CylinderMesh = CylinderMesh.new()
	puddle.top_radius = OIL_RADIUS
	puddle.bottom_radius = OIL_RADIUS
	puddle.height = 0.02
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = OIL
	material.roughness = 0.1
	puddle.material = material
	var shown: MeshInstance3D = MeshInstance3D.new()
	shown.mesh = puddle
	return shown
