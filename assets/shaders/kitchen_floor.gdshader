// Floors, ceilings and ramps of the kitchen.
shader_type spatial;

#include "res://assets/shaders/kitchen_tiles.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0);
// Of every second tile.
uniform vec3 second_color : source_color = vec3(1.0);
uniform vec3 line_color : source_color = vec3(0.6);
// In metres.
uniform vec2 tile = vec2(1.0);
uniform float line_width : hint_range(0.0, 0.2) = 0.02;
uniform float row_shift : hint_range(0.0, 1.0) = 0.0;
// How different the tiles are from each other.
uniform float variety : hint_range(0.0, 0.5) = 0.03;

varying vec3 place;
varying vec3 side;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 metres = metres_at(place, side);
	vec2 along = in_tiles(metres, tile, row_shift);
	vec2 cell = floor(along);
	// Far away, the colour between both.
	vec2 soft = fwidth(metres) / tile;
	float blur = clamp(max(soft.x, soft.y) * 1.5 - 0.5, 0.0, 1.0);
	vec3 painted = mix(color, second_color, mix(mod(cell.x + cell.y, 2.0), 0.5, blur));
	painted *= 1.0 + (chance(cell) - 0.5) * 2.0 * variety;
	ALBEDO = mix(painted, line_color, line_between(along, metres, tile, line_width));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
