shader_type spatial;
// Cel shading of the characters. The outline goes in the next pass of the material.
render_mode specular_disabled;

uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
// Angle to the light where the shadow starts, and how soft its edge is.
uniform float shadow_start : hint_range(-1.0, 1.0) = 0.15;
uniform float shadow_softness : hint_range(0.001, 0.5) = 0.03;

void fragment() {
	// The vertex colour marks the parts that do not take the tint, such as the eyes.
	ALBEDO = texture(albedo_texture, UV).rgb * COLOR.rgb * tint.rgb;
	ROUGHNESS = 1.0;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float lit = smoothstep(shadow_start - shadow_softness, shadow_start + shadow_softness, facing);
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
}
