class_name CollisionLayers
extends RefCounted
## Bits of the collision layers by their name (TECH_SPEC §10). Nobody writes the numbers.

const WORLD_WALLS: int = 1 << 0
const WORLD_PROPS: int = 1 << 1
const INGREDIENTS: int = 1 << 2
const CHEF: int = 1 << 3
const INTERACTABLES: int = 1 << 4
const TRIGGERS: int = 1 << 5
const WORLD: int = WORLD_WALLS | WORLD_PROPS
