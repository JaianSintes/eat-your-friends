class_name Attenuation
extends RefCounted
## Volume of a positional sound according to the distance (TECH_SPEC §8.2). The one of the
## engine is turned off: the radii are rules of the game.

const LOWEST_DB: float = -30.0
const SILENCE_DB: float = -80.0


## Full volume up to `clear_radius`, then down in a straight line, and silence from `max_radius`.
static func volume_db(distance: float, clear_radius: float, max_radius: float) -> float:
	if distance >= max_radius:
		return SILENCE_DB
	if distance <= clear_radius:
		return 0.0
	return remap(distance, clear_radius, max_radius, 0.0, LOWEST_DB)
