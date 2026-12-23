class_name TestBell
extends Node3D
## Development: an object to test the interaction in the kitchen until the tasks exist. Each
## use changes its colour in every machine. It is not in the releases.

## The one of its Interactable.
const KIND: StringName = &"test"
const SCENE: String = "res://levels/dev/test_bell.tscn"
const COLOURS: Array[Color] = [Color.CRIMSON, Color.LIME_GREEN]

var uses: int = 0

var _material: StandardMaterial3D = StandardMaterial3D.new()

@onready var _button: MeshInstance3D = $Button
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_button.material_override = _material
	_material.albedo_color = COLOURS[0]
	_interactable.used.connect(_on_used)


## Only in debug builds.
static func add_if_debug(level: Node) -> void:
	if OS.is_debug_build():
		var scene: PackedScene = load(SCENE)
		level.add_child(scene.instantiate())


func _on_used(player_id: int) -> void:
	uses += 1
	_material.albedo_color = COLOURS[uses % COLOURS.size()]
	print("[dev] bell used by %d" % player_id)
