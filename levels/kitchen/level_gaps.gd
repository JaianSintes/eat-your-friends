class_name LevelGaps
extends RefCounted
## The ways that only the ingredients can use (GDD §8.1): holes at the foot of a wall, as high as
## the size of this match needs. The level is saved with the size by default.

## Groups of the piece of wall over each hole, and of the frame around it.
const TOPS: StringName = &"ingredient_gap"
const FRAMES: StringName = &"ingredient_gap_frame"
## Metres of the hole of the frame, in its model.
const FRAME_HEIGHT: float = 0.8


## The walls go down whole: nobody sees how far they go into the ceiling.
static func fit(tree: SceneTree, height: float) -> void:
	for top: Node3D in tree.get_nodes_in_group(TOPS):
		top.position.y = height
	for frame: Node3D in tree.get_nodes_in_group(FRAMES):
		frame.scale.y = height / FRAME_HEIGHT
