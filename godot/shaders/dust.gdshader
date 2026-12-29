shader_type particles;
// 掘った土や草のかけら。標準の粒の材質は、1粒ずつ渡した色を白で上書きするので使わない。

uniform float fall = 6.0;
uniform float size = 2.0;

void start() {
	TRANSFORM[0] = vec4(size, 0.0, 0.0, 0.0);
	TRANSFORM[1] = vec4(0.0, size, 0.0, 0.0);
	TRANSFORM[2] = vec4(0.0, 0.0, size, 0.0);
}

void process() {
	VELOCITY.y -= fall * DELTA;
}
