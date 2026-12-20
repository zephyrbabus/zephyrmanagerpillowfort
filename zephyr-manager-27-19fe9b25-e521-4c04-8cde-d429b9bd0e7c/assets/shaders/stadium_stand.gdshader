shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform sampler2D crowd_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 uv_tile = vec2(6.0, 1.0);
uniform vec3 sky_fade_color : source_color = vec3(0.024, 0.055, 0.102);
uniform float brightness : hint_range(0.2, 1.4) = 0.82;
uniform float contrast : hint_range(0.2, 1.2) = 0.68;
uniform float vertical_fade_start : hint_range(0.0, 1.0) = 0.44;
uniform float vertical_fade_strength : hint_range(0.0, 1.0) = 0.86;
uniform float row_banding : hint_range(0.0, 0.25) = 0.08;
uniform float row_count : hint_range(4.0, 40.0) = 16.0;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 tiled_uv = vec2(UV.x * uv_tile.x, UV.y * uv_tile.y);
	vec3 tex_col = texture(crowd_tex, tiled_uv).rgb;

	// Reduce contrast and brightness (~45% dimmer than pitch) while keeping seats & blurred crowd softly readable
	vec3 muted = mix(vec3(0.09, 0.14, 0.22), tex_col, contrast) * brightness;

	// Very soft low-frequency tier/row shading (fades out at top so zero moire)
	float row_wave = sin(UV.y * row_count * 6.2831853) * 0.5 + 0.5;
	float row_fade = 1.0 - smoothstep(0.28, 0.92, UV.y);
	muted *= 1.0 - row_banding * row_fade * (1.0 - row_wave);

	// Smooth vertical fade into dark night stadium sky on upper rows
	float v_fade = smoothstep(vertical_fade_start, 1.0, UV.y) * vertical_fade_strength;
	vec3 final_col = mix(muted, sky_fade_color, v_fade);

	ALBEDO = final_col;
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
	SPECULAR = 0.08;
	ALPHA = fade_alpha;
}
