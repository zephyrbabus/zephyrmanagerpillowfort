shader_type canvas_item;

uniform vec2 uv_min = vec2(0.0, 0.0);
uniform vec2 uv_max = vec2(1.0, 1.0);
uniform float key_low : hint_range(0.0, 0.4) = 0.05;
uniform float key_high : hint_range(0.05, 0.6) = 0.17;
uniform float edge_fade_start : hint_range(0.2, 0.5) = 0.38;
uniform float edge_fade_end : hint_range(0.3, 0.75) = 0.52;
uniform float sheen_strength : hint_range(0.0, 0.6) = 0.22;
uniform float sheen_speed : hint_range(0.0, 2.0) = 0.35;

void fragment() {
	vec2 mapped_uv = mix(uv_min, uv_max, UV);
	vec4 tex = texture(TEXTURE, mapped_uv);

	// Auto-sample uniform solid backdrop from outer corner of source texture
	vec3 bg_col = texture(TEXTURE, vec2(0.02, 0.02)).rgb;

	// Compute color distance & luminance lift from solid backdrop
	vec3 diff = tex.rgb - bg_col;
	float dist = length(diff);
	float lum_lift = max(0.0, dot(diff, vec3(0.299, 0.587, 0.114)));
	float key_alpha = smoothstep(key_low, key_high, max(dist, lum_lift * 1.15));

	// Soft radial edge feather so no rectangular frame seam ever appears
	float radial_dist = length(UV - vec2(0.5));
	float radial_mask = 1.0 - smoothstep(edge_fade_start, edge_fade_end, radial_dist);

	float alpha = tex.a * key_alpha * radial_mask;

	// Subtle animated diagonal metallic/cyan light sheen across the emblem
	float t = fract(TIME * sheen_speed);
	float sweep_pos = t * 2.6 - 0.8;
	float diag = (UV.x * 0.75 + UV.y * 0.45);
	float band = smoothstep(0.18, 0.0, abs(diag - sweep_pos));
	vec3 out_rgb = tex.rgb + vec3(band * sheen_strength * key_alpha);

	COLOR = vec4(out_rgb, alpha) * COLOR;
}
