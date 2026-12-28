shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// 天井の穴から差す月明かりの筋。

uniform vec3 tint : source_color = vec3(0.6, 0.76, 1.0);
uniform float strength = 0.2;

void fragment() {
	// UVの上端が天井側。下へ行くほど広がる
	float across = (UV.x - 0.5) / mix(0.24, 0.5, UV.y);
	float body = smoothstep(1.0, 0.35, abs(across));
	float streaks = 0.7 + 0.3 * sin(across * 9.0 + sin(TIME * 0.35) * 1.4) * sin(across * 4.0 - TIME * 0.22);
	float ends = smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.72, UV.y);
	ALBEDO = tint * strength;
	ALPHA = body * streaks * ends;
}
