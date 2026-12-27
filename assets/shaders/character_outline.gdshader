shader_type spatial;
// Black outline with an inverted hull: the mesh again, a bit bigger and seen from inside.
render_mode unshaded, cull_front, shadows_disabled, skip_vertex_transform;

uniform vec4 outline_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
// Near the camera the width on the screen is constant; far away it is limited in metres, so
// that a distant character does not become a black spot.
uniform float width_per_metre : hint_range(0.0, 0.02) = 0.004;
uniform float max_width : hint_range(0.0, 0.1) = 0.025;
// Less than 1 for the hands in first person: they are as big as always, but no wall is in front.
uniform float z_clip_scale : hint_range(0.01, 1.0) = 1.0;

#include "res://assets/shaders/own_shadow.gdshaderinc"

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	// The alpha of the vertex colour is how much outline a part has: the eyes, less than the body.
	VERTEX += NORMAL * min(max_width, length(VERTEX) * width_per_metre) * COLOR.a;
	Z_CLIP_SCALE = z_clip_scale;
	if (IN_SHADOW_PASS) {
		VERTEX = skip_own_shadow(VERTEX, PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX[3].y);
	}
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
