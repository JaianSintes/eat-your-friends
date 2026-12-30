shader_type spatial;
// White edge around what highlight_mask has marked: the mesh again, a bit bigger.
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
stencil_mode read, compare_not_equal, 1;

uniform vec4 color : source_color = vec4(1.0);
// The same width on the screen at any distance: it has to be seen from far away.
uniform float width_per_metre : hint_range(0.0, 0.05) = 0.006;
// Box around the mesh, in its own space.
uniform vec3 middle = vec3(0.0);
uniform vec3 half_size = vec3(1.0);

void vertex() {
	// Away from the middle, and not along the normal: the faces of a box would come apart.
	vec3 away = mat3(MODELVIEW_MATRIX) * ((VERTEX - middle) / half_size);
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	VERTEX += away * length(VERTEX) * width_per_metre;
}

void fragment() {
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
