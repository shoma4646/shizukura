shader_type particles;
// 掘った土や草のかけら。標準の粒の材質は、1粒ずつ渡した色を白で上書きするので使わない。

uniform float fall = 6.0;
uniform float size = 2.0;

void start() {
	CUSTOM.y = 0.0;
	TRANSFORM[0] = vec4(size, 0.0, 0.0, 0.0);
	TRANSFORM[1] = vec4(0.0, size, 0.0, 0.0);
	TRANSFORM[2] = vec4(0.0, 0.0, size, 0.0);
}

void process() {
	CUSTOM.y += DELTA / LIFETIME;
	// 自分で消さないと粒が席を占めたままになり、数十マスで何も出なくなる
	if (CUSTOM.y > 1.0) {
		ACTIVE = false;
	}
	VELOCITY.y -= fall * DELTA;
}
