class_name CondimentBox
extends StaticBody3D
## A box of the storage, with as many bottles of a condiment as the chef needs (GDD §7.4). There is
## only one of each in the match: a new one makes the one before disappear.

const GROUP: StringName = &"condiment_box"

@export var item: StringName

@onready var interactable: Interactable = $Interactable
@onready var _label: MeshInstance3D = $Label


func _ready() -> void:
	interactable.id = "condiment_box_%s" % item
	interactable.prompt_detail = ItemData.name_key_of(item)
	# Its light does not depend on the lamps: the chef has no flashlight.
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = GameConfig.items[item].colour
	_label.material_override = material


static func find_all(level: Node) -> Array[CondimentBox]:
	var found: Array[CondimentBox] = []
	found.assign(level.get_tree().get_nodes_in_group(GROUP).filter(level.is_ancestor_of))
	return found
