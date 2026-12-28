shader_type spatial;
// 1ドットごとに起こした地面。上面は絵の色、側面は土・石・木の層を貼る。

uniform sampler2D ground_color : source_color, filter_nearest, repeat_disable;
uniform sampler2D ground_shape : filter_nearest, repeat_disable;
uniform sampler2D ground_glow : source_color, filter_nearest, repeat_disable;
uniform sampler2D cliff : source_color, filter_nearest, repeat_enable;
// 草などの小さな灯りをマスの粗さでまとめたもの
uniform sampler2D plant_light : source_color, filter_linear, repeat_disable;
uniform float plant_energy = 1.7;
uniform float glow_energy = 1.8;
// 遊ぶ範囲の端までの距離（中央から、マス）
uniform vec2 play_half = vec2(8.0, 10.0);
uniform float soil_top = 0.6;

varying vec3 world_position;
varying float side;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = 1.0 - step(0.5, NORMAL.y);
}

void fragment() {
	vec3 top_color = texture(ground_color, UV).rgb;
	float material = floor(texture(ground_shape, UV).g * 255.0 / 100.0 + 0.5);
	vec2 strata = vec2(fract(UV2.x), (material + 1.0 - clamp(UV2.y, 0.01, 0.99)) / 3.0);
	vec3 side_color = texture(cliff, strata).rgb;
	// 丸い根は細かい段の集まりなので、段ごとに別の絵を貼るとちらつく
	side_color = mix(side_color, top_color * 0.8, step(1.5, material));
	vec2 beyond = max(abs(world_position.xz) - play_half, vec2(0.0));
	// 塀の外は暗く落とし、目が庭へ向くようにする
	ALBEDO = mix(top_color, side_color, side) * mix(1.0, 0.0, smoothstep(0.0, 10.0, length(beyond)));
	float high = smoothstep(0.1, soil_top, world_position.y);
	float pulse = 0.94 + 0.06 * sin(TIME * 1.7 + world_position.x * 0.8 + world_position.z * 0.6);
	vec3 bounce = texture(plant_light, UV).rgb * plant_energy * pulse;
	EMISSION = ALBEDO * bounce * mix(1.0, 0.42, high);
	EMISSION += texture(ground_glow, UV).rgb * glow_energy * (1.0 - side) * (0.8 + 0.2 * sin(TIME * 2.1 + UV.x * 90.0));
	ROUGHNESS = 0.97;
	SPECULAR = 0.1;
}
