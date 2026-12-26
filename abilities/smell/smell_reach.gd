class_name SmellReach
extends RefCounted
## How far the smell of the chef gets (GDD §5.3): through furniture and disguises, and not
## through walls until it is ravenous. The same for the trails that it finds and for who hears it.

## Metres over the floor of the smell that somebody leaves: almost at the head of an ingredient.
const SCENT_HEIGHT: float = 0.8


## Metres that it reveals towards that point.
static func reveal_radius(world: World3D, nose: Vector3, target: Vector3, phase: int) -> float:
	var balance: BalanceConfig = GameConfig.balance
	if Occlusion.is_behind_a_wall(world, nose, target):
		return balance.smell_wall_radius_by_phase[phase]
	return balance.smell_radius_by_phase[phase]


## Whether it finds what somebody left on that place of the floor.
static func reaches(world: World3D, nose: Vector3, place: Vector3, phase: int) -> bool:
	var scent: Vector3 = place + Vector3.UP * SCENT_HEIGHT
	var farthest: float = GameConfig.balance.smell_radius_by_phase[phase]
	# Most places are too far: they do not need to look for walls.
	if nose.distance_to(scent) >= farthest:
		return false
	return nose.distance_to(scent) < reveal_radius(world, nose, scent, phase)


## Metres that it is heard.
static func sound_radius(phase: int) -> float:
	return GameConfig.balance.smell_sound_radius_by_phase[phase]


## The same behind a wall: as far as it reveals or, if it does not, like any other sound.
static func wall_sound_radius(phase: int) -> float:
	var balance: BalanceConfig = GameConfig.balance
	var behind: float = balance.smell_wall_radius_by_phase[phase]
	return behind if behind > 0.0 else sound_radius(phase) * balance.sfx_wall_radius_factor
