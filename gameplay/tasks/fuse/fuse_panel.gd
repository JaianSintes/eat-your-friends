class_name FusePanel
extends TaskObject
## The electrical panel of the kitchen (GDD §7.2): only who carries the fuse can put it in.

const LIT: Color = Color(0.3, 1.0, 0.35)

@onready var _interactable: Interactable = $Interactable
@onready var _installed: Node3D = $Installed
@onready var _light: MeshInstance3D = $Light


func _ready() -> void:
	_interactable.hold_time = GameConfig.balance.fuse_install_hold
	_interactable.can_use = _has_fuse
	_interactable.used.connect(func(player_id: int) -> void: _finish(PackedInt32Array([player_id])))


func complete() -> void:
	super()
	_installed.show()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = LIT
	material.emission_enabled = true
	material.emission = LIT
	_light.material_override = material


func _has_fuse(player_id: int) -> bool:
	for object: TaskObject in others:
		var fuse: Fuse = object as Fuse
		if fuse != null and fuse.carrier_id == player_id:
			return not is_completed
	return false
