// Walls of the kitchen. Each side has the look of the zone where it is seen from, because most of
// the walls are between two zones.
shader_type spatial;

#include "res://assets/shaders/kitchen_tiles.gdshaderinc"

const int AREAS = 6;
const int LOOKS = 6;

// Of the zones in the level: smallest x and z, and biggest x and z.
uniform vec4 areas[AREAS];
// Which look has each one. What is out of all of them has the last one.
uniform int looks[AREAS];
uniform vec3 colors[LOOKS] : source_color;
uniform vec3 line_colors[LOOKS] : source_color;
// Over the strip, where there are no tiles.
uniform vec3 top_colors[LOOKS] : source_color;
uniform vec3 strip_colors[LOOKS] : source_color;
// Where the strip is, in metres. Very high, there is none.
uniform float strip_heights[LOOKS];
// Metres of a tile, along and up, width of the lines and shift of the rows, in tiles.
uniform vec4 tiles[LOOKS];
uniform float strip_width = 0.08;
// How different the tiles are from each other.
uniform float variety : hint_range(0.0, 0.5) = 0.05;

varying vec3 place;
varying vec3 side;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

int look_at_side() {
	// The walls are in the edge of the zones: this is in the air, in front of the wall.
	vec2 front = place.xz + side.xz * 0.05;
	for (int index = 0; index < AREAS; index++) {
		vec4 area = areas[index];
		if (all(greaterThan(front, area.xy)) && all(lessThan(front, area.zw))) {
			return looks[index];
		}
	}
	return LOOKS - 1;
}

void fragment() {
	int look = look_at_side();
	vec4 tile = tiles[look];
	vec2 metres = metres_at(place, side);
	vec2 along = in_tiles(metres, tile.xy, tile.w);
	vec3 painted = colors[look] * (1.0 + (chance(floor(along)) - 0.5) * 2.0 * variety);
	painted = mix(painted, line_colors[look], line_between(along, metres, tile.xy, tile.z));
	float over = metres.y - strip_heights[look];
	if (abs(side.y) < 0.7 && over > 0.0) {
		painted = over < strip_width ? strip_colors[look] : top_colors[look];
	}
	ALBEDO = painted;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
