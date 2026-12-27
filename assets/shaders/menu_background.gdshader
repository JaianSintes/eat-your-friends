shader_type canvas_item;
// A checked tablecloth that goes by slowly, behind the menus.

uniform vec3 colour : source_color = vec3(0.106, 0.145, 0.224);
uniform vec3 other_colour : source_color = vec3(0.129, 0.176, 0.267);
// In pixels of the design.
uniform float square = 120.0;
uniform float speed = 8.0;

varying vec2 place;

void vertex() {
	place = VERTEX + vec2(TIME * speed);
}

void fragment() {
	vec2 cell = floor(place / square);
	COLOR = vec4(mix(colour, other_colour, mod(cell.x + cell.y, 2.0)), 1.0);
}
