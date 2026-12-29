class_name TestItems
extends RefCounted
## Development: some objects around the test bell of the dining room, to carry and throw them until
## the match spreads its own ones (#260). They are not in the releases.

const PLACES: Dictionary[StringName, Vector3] = {
	&"tomato": Vector3(7.1, 0.0, 11.2),
	&"plate": Vector3(7.6, 0.0, 10.5),
	&"rubber_band": Vector3(8.5, 0.0, 10.2),
	&"salt": Vector3(9.4, 0.0, 10.5),
	&"knife": Vector3(9.9, 0.0, 11.2),
}


static func spots_if_debug() -> Array[ItemSpot]:
	var spots: Array[ItemSpot] = []
	if OS.is_debug_build():
		for item: StringName in PLACES:
			spots.append(ItemSpot.new(item, Transform3D(Basis.IDENTITY, PLACES[item])))
	return spots
