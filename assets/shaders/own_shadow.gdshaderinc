// So that a character gives no shadow to itself: in the shadow maps its body moves away from the
// light, behind all of it. The cap does not darken the face, but the floor still has its shadow.

// Metres: longer than any path of the light through a character.
uniform float own_shadow_skip : hint_range(0.0, 3.0) = 0.6;

// Metres over the origin, that is at the feet. The shadow does not sink into the floor, and
// nearer to it the bias of the shadows of Godot would erase it.
const float FLOOR_MARGIN = 0.2;

// Only for a shadow pass, where the camera is the light. In and out, in view space.
vec3 skip_own_shadow(vec3 vertex, mat4 projection, mat4 view_to_world, float feet) {
	// Only a directional light has no perspective.
	vec3 away = projection[3][3] == 1.0 ? vec3(0.0, 0.0, -1.0) : normalize(vertex);
	float fall = -(view_to_world * vec4(away, 0.0)).y;
	float height = (view_to_world * vec4(vertex, 1.0)).y - feet - FLOOR_MARGIN;
	float room = fall > 0.0 ? max(height, 0.0) / fall : own_shadow_skip;
	return vertex + away * min(own_shadow_skip, room);
}
