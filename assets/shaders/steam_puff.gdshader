shader_type spatial;
// A puff of the steam of the chef, that always faces the camera: white and round, as in a cartoon.
// The walls and the furniture hide it, and in the dark it does not shine.
render_mode diffuse_lambert_wrap, specular_disabled, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

// Metres to the camera at which they start to vanish: from inside they would cover the screen.
uniform float nearest = 0.6;
uniform float near_full = 1.6;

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
	float angle = atan(place.y, place.x) + seed * 2.4;
	float lumps = 1.0 + 0.05 * sin(angle * 2.0) + 0.03 * sin(angle * 3.0 + seed);
	float far = length(place) * lumps * 1.2;
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * (1.0 - smoothstep(0.5, 1.0, far)) * near_factor;
}
