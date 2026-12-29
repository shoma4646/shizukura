shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// 常に画面を向くドット絵。面の向きの絵を使い、周りの灯りを体の丸みに沿って受ける。

const float PIXELS_PER_TILE = 24.0;

uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform sampler2D sheet_normal : filter_nearest, repeat_disable;
uniform sampler2D sheet_glow : source_color, filter_nearest, repeat_disable;
uniform float glow_energy = 0.95;
uniform float frames = 6.0;

// 絵の中の位置と1コマの大きさ（px）
instance uniform vec4 cell;
instance uniform float flip = 0.0;
instance uniform float phase = 0.0;
instance uniform float frame_rate = 6.0;

void vertex() {
	vec2 size = cell.zw / PIXELS_PER_TILE;
	// 拡大縮小しても足元が動かないよう、板の下の端を基準にする
	float half_height = 0.5 * length(MODEL_MATRIX[1].xyz);
	vec2 offset = vec2(VERTEX.x - MODEL_MATRIX[3].x, VERTEX.y - MODEL_MATRIX[3].y + half_height) * size;
	vec3 right = MAIN_CAM_INV_VIEW_MATRIX[0].xyz;
	vec3 up = MAIN_CAM_INV_VIEW_MATRIX[1].xyz;
	vec3 back = MAIN_CAM_INV_VIEW_MATRIX[2].xyz;
	VERTEX = MODEL_MATRIX[3].xyz + right * offset.x + up * offset.y;
	// 見下ろすと絵が奥の壁へ倒れ込むので、前後の判定だけ、まっすぐ立つ板として計算する
	vec4 flat_clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0);
	// 手前へ寄せすぎると、背の高い絵の頭がボケの範囲に入る
	float lean = min(offset.y * back.y / up.y, 2.2);
	vec4 upright = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX + back * lean, 1.0);
	POSITION = vec4(flat_clip.xy, upright.z / upright.w * flat_clip.w, flat_clip.w);
	NORMAL = back;
}

void fragment() {
	vec2 local = vec2(mix(UV.x, 1.0 - UV.x, flip), UV.y);
	float frame = mod(floor(TIME * frame_rate + phase), frames);
	vec2 texel = cell.xy + vec2(frame * cell.z, 0.0) + clamp(local * cell.zw, vec2(0.01), cell.zw - 0.01);
	vec2 at = texel / vec2(textureSize(sheet, 0));
	vec4 color = texture(sheet, at);
	if (color.a < 0.5) {
		discard;
	}
	vec3 bump = texture(sheet_normal, at).xyz * 2.0 - 1.0;
	bump.x *= 1.0 - 2.0 * flip;
	NORMAL = normalize(bump + vec3(0.0, 0.0, 0.35));
	vec3 glow = texture(sheet_glow, at).rgb;
	// 光る部分は周りの灯りを受けない。重ねると色が飛んで、草の種類が見分けられなくなる
	ALBEDO = color.rgb * (1.0 - smoothstep(0.0, 0.5, max(glow.r, max(glow.g, glow.b))));
	EMISSION = glow * glow_energy;
	ROUGHNESS = 0.97;
	SPECULAR = 0.0;
}

void light() {
	// 影の側も真っ黒にせず、暗い画面でも誰なのか分かるようにする
	float facing = 0.3 + 0.7 * max(dot(NORMAL, LIGHT), 0.0);
	DIFFUSE_LIGHT += facing * ATTENUATION * LIGHT_COLOR / PI;
}
