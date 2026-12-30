class_name TaskDraw
extends RefCounted
## Where each task is in a match (GDD §3.1 and §7.1). The host draws a number and tells it:
## with the same number and the same level, every machine gets the same places.

const FUSE_ITEM: StringName = &"task_fuse_item"
const FUSE_PANEL: StringName = &"task_fuse_panel"
const GRATE: StringName = &"task_grate"
const LIFT_LEVER: StringName = &"task_lift_lever"
## There is only one.
const LIFT: StringName = &"task_lift"
const SWITCH: StringName = &"task_switch"
## How many places of each group are used. Any two switches of the level have to be far enough
## from each other: look at it when the level changes, because no test does.
const USED: Dictionary[StringName, int] = {
	FUSE_ITEM: 1, FUSE_PANEL: 1, GRATE: 1, LIFT_LEVER: 1, SWITCH: 2, LIFT: 1
}


## Indices of the chosen places of each group. `sizes` is how many each one has.
static func draw(
	random_seed: int, sizes: Dictionary[StringName, int]
) -> Dictionary[StringName, PackedInt32Array]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = random_seed
	var drawn: Dictionary[StringName, PackedInt32Array] = {}
	for group: StringName in USED:
		var free: Array = range(sizes.get(group, 0))
		var chosen: PackedInt32Array = []
		while chosen.size() < USED[group] and not free.is_empty():
			var index: int = free.pop_at(random.randi_range(0, free.size() - 1))
			chosen.append(index)
		drawn[group] = chosen
	return drawn
