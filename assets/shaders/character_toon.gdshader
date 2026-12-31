shader_type spatial;
// Cel shading of the characters. The outline goes in the next pass of the material.
render_mode specular_disabled, skip_vertex_transform;

uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
// Angle to the light where the shadow starts, and how soft its edge is.
uniform float shadow_start : hint_range(-1.0, 1.0) = 0.15;
uniform float shadow_softness : hint_range(0.001, 0.5) = 0.03;
// Less than 1 for the hands in first person: they are as big as always, but no wall is in front.
uniform float z_clip_scale : hint_range(0.01, 1.0) = 1.0;

// Of its own colour, for who has to be guessed in the dark.
uniform float glow : hint_range(0.0, 1.0) = 0.0;

#include "res://assets/shaders/own_shadow.gdshaderinc"

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	Z_CLIP_SCALE = z_clip_scale;
	if (IN_SHADOW_PASS) {
		VERTEX = skip_own_shadow(VERTEX, PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX[3].y);
	}
}

void fragment() {
	// The vertex colour marks the parts that do not take the tint, such as the eyes.
	ALBEDO = texture(albedo_texture, UV).rgb * COLOR.rgb * tint.rgb;
	EMISSION = ALBEDO * glow;
	ROUGHNESS = 1.0;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float lit = smoothstep(shadow_start - shadow_softness, shadow_start + shadow_softness, facing);
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
}
