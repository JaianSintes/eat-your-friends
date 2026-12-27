// Tiles, planks and bricks, drawn where each point of the level is, so that they go on from one
// piece to another whatever their size.

float chance(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

// Along and up for a wall, and seen from above for a floor.
vec2 metres_at(vec3 place, vec3 side) {
	vec3 facing = abs(side);
	if (facing.y > 0.7) {
		return place.xz;
	}
	return vec2(facing.x > facing.z ? place.z : place.x, place.y);
}

// In tiles. `row_shift` is how much each row moves from the one before.
vec2 in_tiles(vec2 metres, vec2 tile, float row_shift) {
	vec2 along = metres / tile;
	along.x += floor(along.y) * row_shift;
	return along;
}

// 1 on the line between two tiles. It fades far away, where it would flicker. `metres` do not
// jump from one row to the next, as the tiles do.
float line_between(vec2 along, vec2 metres, vec2 tile, float line_width) {
	vec2 width = vec2(line_width) / tile;
	vec2 soft = max(fwidth(metres) / tile, vec2(0.0001));
	vec2 edge = min(fract(along), 1.0 - fract(along));
	vec2 near = 1.0 - smoothstep(width * 0.5, width * 0.5 + soft, edge);
	near *= clamp(width / soft * 2.0, 0.0, 1.0);
	return max(near.x, near.y);
}
