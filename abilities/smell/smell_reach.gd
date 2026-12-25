class_name SmellReach
extends RefCounted
## How far the smell of the chef gets (GDD §5.3): through furniture and disguises, and not
## through walls until it is ravenous. The same for the trails that it finds and for who hears it.

## Metres over the floor of the smell that somebody leaves, more or less in the middle of a body.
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


## Metres that it is heard towards that point.
static func sound_radius(world: World3D, nose: Vector3, ear: Vector3, phase: int) -> float:
	var balance: BalanceConfig = GameConfig.balance
	var radius: float = balance.smell_sound_radius_by_phase[phase]
	if not Occlusion.is_behind_a_wall(world, nose, ear):
		return radius
	var behind: float = balance.smell_wall_radius_by_phase[phase]
	return behind if behind > 0.0 else radius * balance.sfx_wall_radius_factor
