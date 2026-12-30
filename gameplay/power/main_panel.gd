class_name MainPanel
extends Node3D
## The main electrical panel, in the storage (GDD §7.8). The ingredients cut the light in it, and
## the chef gives it back.

const GROUP: StringName = &"main_panel"
const CUT: String = "INTERACT_PANEL_CUT"
const RESTORE: String = "INTERACT_PANEL_RESTORE"
const LIT: Color = Color(0.3, 1.0, 0.35)
const UNLIT: Color = Color(1.0, 0.15, 0.1)

@onready var interactable: Interactable = $Interactable
@onready var _lamp: MeshInstance3D = $Lamp


## Null if the level has none.
static func find(tree: SceneTree) -> MainPanel:
	return tree.get_first_node_in_group(GROUP) as MainPanel


## What can be done in it now, and by whom.
func show_power(is_on: bool) -> void:
	var balance: BalanceConfig = GameConfig.balance
	interactable.prompt = CUT if is_on else RESTORE
	interactable.roles = Interactable.INGREDIENT if is_on else Interactable.CHEF
	interactable.hold_time = balance.power_cut_hold if is_on else balance.power_restore_hold
	Lamp.light_up(_lamp, LIT if is_on else UNLIT)
