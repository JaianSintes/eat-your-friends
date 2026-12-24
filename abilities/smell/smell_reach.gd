class_name SmellReach
extends RefCounted
## How far the smell of the chef gets (GDD §5.3): through furniture and disguises, and not
## through walls until it is ravenous. The same for who is revealed and for who hears it.


## Metres that it reveals towards that point.
static func reveal_radius(world: World3D, nose: Vector3, target: Vector3, phase: int) -> float:
	var balance: BalanceConfig = GameConfig.balance
	if is_behind_a_wall(world, nose, target):
		return balance.smell_wall_radius_by_phase[phase]
	return balance.smell_radius_by_phase[phase]


## Metres that it is heard towards that point.
static func sound_radius(world: World3D, nose: Vector3, ear: Vector3, phase: int) -> float:
	var balance: BalanceConfig = GameConfig.balance
	var radius: float = balance.smell_sound_radius_by_phase[phase]
	if not is_behind_a_wall(world, nose, ear):
		return radius
	var behind: float = balance.smell_wall_radius_by_phase[phase]
	return behind if behind > 0.0 else radius * balance.sfx_wall_radius_factor


static func is_behind_a_wall(world: World3D, nose: Vector3, target: Vector3) -> bool:
	var line: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		nose, target, CollisionLayers.WORLD_WALLS
	)
	return not world.direct_space_state.intersect_ray(line).is_empty()
