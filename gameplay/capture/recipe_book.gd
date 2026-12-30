class_name RecipeBook
extends StaticBody3D
## The book next to the cooking station that says how each ingredient is dressed in this match
## (GDD §6.1). Anybody can read it, and only who reads it sees its pages.

const GROUP: StringName = &"recipe_book"

@onready var interactable: Interactable = $Interactable


## Null if the level has none.
static func find(tree: SceneTree) -> RecipeBook:
	return tree.get_first_node_in_group(GROUP) as RecipeBook
