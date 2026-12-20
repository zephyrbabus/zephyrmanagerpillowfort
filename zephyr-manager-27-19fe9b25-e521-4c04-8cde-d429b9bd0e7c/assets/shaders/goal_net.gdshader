shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform vec4 net_color : source_color = vec4(0.85, 0.96, 1.0, 0.58);
uniform float ripple_strength : hint_range(0.0, 2.0) = 0.0;
uniform float ripple_time = 0.0;

void vertex() {
	if (ripple_strength > 0.001) {
		float wave = sin(VERTEX.y * 5.0 + ripple_time * 14.0) * cos(VERTEX.z * 2.5 - ripple_time * 10.0);
		VERTEX.x += wave * 0.28 * ripple_strength;
		VERTEX.z += sin(VERTEX.y * 3.5 + ripple_time * 12.0) * 0.14 * ripple_strength;
	}
}

void fragment() {
	float gx = abs(fract(UV.x * 16.0) - 0.5);
	float gy = abs(fract(UV.y * 10.0) - 0.5);
	float grid = (gx < 0.09 || gy < 0.09) ? 1.0 : 0.22;
	ALBEDO = net_color.rgb;
	ALPHA = net_color.a * grid;
}
