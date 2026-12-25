shader_type spatial;
// A soft cloud of the Smell, that always faces the camera. It has no edge: it only gets weaker.
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

// Of all of them: it goes down when their time ends.
uniform float strength : hint_range(0.0, 1.0) = 1.0;
// Metres to the camera at which they start to vanish: from inside they would cover the screen.
uniform float nearest = 1.0;
uniform float near_full = 3.0;

varying float seed;
varying float near_factor;

void vertex() {
	vec4 middle = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	VERTEX = middle.xyz + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	seed = float(INSTANCE_ID);
	near_factor = smoothstep(nearest, near_full, length(middle.xyz));
}

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	// Each one has its own lumps, that turn slowly.
	float angle = atan(place.y, place.x) + seed * 2.4 + TIME * 0.4;
	float lumps = 1.0 + 0.12 * sin(angle * 3.0) + 0.08 * sin(angle * 5.0 + seed);
	float soft = 1.0 - smoothstep(0.0, 1.0, length(place) * lumps * 1.15);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * soft * soft * strength * near_factor;
}
